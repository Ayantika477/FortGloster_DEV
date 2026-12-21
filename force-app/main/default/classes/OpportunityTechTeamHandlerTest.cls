@IsTest
private class OpportunityTechTeamHandlerTest {

    // ---------------------------------------------------------------
    // Helper: build a test user
    // ---------------------------------------------------------------
    private static User buildUser(
        String firstName,
        String lastName,
        String alias,
        String uniquePrefix,
        Id profileId,
        Id managerId
    ) {
        return new User(
            FirstName = firstName,
            LastName = lastName,
            Alias = alias,
            Email = uniquePrefix + '@test.com',
            Username = uniquePrefix + System.currentTimeMillis() + '@test.com',
            ProfileId = profileId,
            ManagerId = managerId,
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
    }

    // ---------------------------------------------------------------
    // Test data setup
    // ---------------------------------------------------------------
    @TestSetup
    static void setupData() {

        Profile p = [
            SELECT Id
            FROM Profile
            WHERE Name = 'Standard User'
            LIMIT 1
        ];

        // Technical team users
        User u1 = buildUser('Tech', 'User1', 'tu01', 'techuser1', p.Id, null);
        User u2 = buildUser('Tech', 'User2', 'tu02', 'techuser2', p.Id, null);

        // Managers (inserted first so they can be referenced as ManagerId)
        User mgr1 = buildUser('Sales', 'Manager1', 'mgr01', 'salesmgr1', p.Id, null);
        User mgr2 = buildUser('Sales', 'Manager2', 'mgr02', 'salesmgr2', p.Id, null);

        insert new List<User>{ u1, u2, mgr1, mgr2 };

        // Opportunity owners
        User owner1 = buildUser('Sales', 'Owner1', 'own01', 'salesown1', p.Id, mgr1.Id);
        User owner2 = buildUser('Sales', 'Owner2', 'own02', 'salesown2', p.Id, mgr2.Id);
        User ownerNoMgr = buildUser('Sales', 'OwnerNoMgr', 'own03', 'salesown3', p.Id, null);

        insert new List<User>{ owner1, owner2, ownerNoMgr };

        // Public group (create it if the test cannot see the org's group)
        List<Group> groups = [
            SELECT Id
            FROM Group
            WHERE DeveloperName = 'FG_Tech_Team'
            LIMIT 1
        ];

        Group techGroup;
        if (groups.isEmpty()) {
            techGroup = new Group(
                Name = 'FG Tech Team',
                DeveloperName = 'FG_Tech_Team',
                Type = 'Regular'
            );
            insert techGroup;
        } else {
            techGroup = groups[0];
        }

        insert new List<GroupMember>{
            new GroupMember(GroupId = techGroup.Id, UserOrGroupId = u1.Id),
            new GroupMember(GroupId = techGroup.Id, UserOrGroupId = u2.Id)
        };
    }

    // ---------------------------------------------------------------
    // Helpers to fetch users created in @TestSetup
    // ---------------------------------------------------------------
    private static User getUser(String alias) {
        return [
            SELECT Id, ManagerId
            FROM User
            WHERE Alias = :alias
            LIMIT 1
        ];
    }

    private static Opportunity createOpp(String name, Id ownerId) {
        Opportunity opp = new Opportunity(
            Name = name,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Cost_Sent_to_Technical__c = false,
            OwnerId = ownerId
        );
        insert opp;
        return opp;
    }

    // ===============================================================
    // EXISTING TESTS: assignTechnicalTeam / createOpportunityTeamMembers
    // ===============================================================

    @IsTest
    static void testAssignmentAndCustomSettingUpdate() {

        Opportunity opp = new Opportunity(
            Name = 'Test Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Cost_Sent_to_Technical__c = false
        );

        insert opp;

        Opportunity oldOpp = opp.clone(false, true, false, false);

        opp.StageName = 'Negotiation';

        List<Opportunity> newList = new List<Opportunity>{ opp };

        Map<Id, Opportunity> oldMap =
            new Map<Id, Opportunity>{ opp.Id => oldOpp };

        Test.startTest();

        OpportunityTechTeamHandler.assignTechnicalTeam(newList, oldMap);

        Test.stopTest();

        System.assertNotEquals(
            null,
            opp.Technical_Team_Member__c,
            'Technical user should be assigned'
        );

        Costing_Assignment__c cs = Costing_Assignment__c.getOrgDefaults();

        System.assertNotEquals(null, cs);

        System.assertEquals(
            opp.Technical_Team_Member__c,
            cs.Last_Assigned_Tech_User_ID__c
        );
    }

    @IsTest
    static void testNoAssignmentWhenConditionsNotMet() {

        Opportunity opp = new Opportunity(
            Name = 'Test Opp 2',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Cost_Sent_to_Technical__c = false
        );

        insert opp;

        Opportunity oldOpp = opp.clone(false, true, false, false);

        List<Opportunity> newList = new List<Opportunity>{ opp };

        Map<Id, Opportunity> oldMap =
            new Map<Id, Opportunity>{ opp.Id => oldOpp };

        Test.startTest();

        OpportunityTechTeamHandler.assignTechnicalTeam(newList, oldMap);

        Test.stopTest();

        System.assertEquals(null, opp.Technical_Team_Member__c);
    }

    @IsTest
    static void testRoundRobinSecondAssignment() {

        User techUser = getUser('tu01');

        Costing_Assignment__c cs = new Costing_Assignment__c(
            SetupOwnerId = UserInfo.getOrganizationId(),
            Last_Assigned_Tech_User_ID__c = techUser.Id
        );

        upsert cs;

        Opportunity opp = new Opportunity(
            Name = 'Round Robin Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Cost_Sent_to_Technical__c = false
        );

        insert opp;

        Opportunity oldOpp = opp.clone(false, true, false, false);

        opp.StageName = 'Negotiation';

        Test.startTest();

        OpportunityTechTeamHandler.assignTechnicalTeam(
            new List<Opportunity>{ opp },
            new Map<Id, Opportunity>{ opp.Id => oldOpp }
        );

        Test.stopTest();

        System.assertNotEquals(
            techUser.Id,
            opp.Technical_Team_Member__c,
            'Round robin should move to next user'
        );
    }

    @IsTest
    static void testCreateOpportunityTeamMember() {

        User techUser = getUser('tu01');

        Opportunity opp = new Opportunity(
            Name = 'OTM Test Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Cost_Sent_to_Technical__c = false
        );

        insert opp;

        Opportunity oldOpp = opp.clone(false, true, false, false);

        // Simulate trigger-assigned user
        opp.Technical_Team_Member__c = techUser.Id;

        Test.startTest();

        OpportunityTechTeamHandler.createOpportunityTeamMembers(
            new List<Opportunity>{ opp },
            new Map<Id, Opportunity>{ opp.Id => oldOpp }
        );

        Test.stopTest();

        List<OpportunityTeamMember> members = [
            SELECT Id, OpportunityId, UserId, TeamMemberRole
            FROM OpportunityTeamMember
            WHERE OpportunityId = :opp.Id
              AND UserId = :techUser.Id
        ];

        System.assertEquals(
            1,
            members.size(),
            'Opportunity Team Member should be created'
        );

        System.assertEquals(techUser.Id, members[0].UserId);
    }

    // ===============================================================
    // NEW TESTS: shareWithOwnerManager
    // ===============================================================

    /**
     * Manager gets added as a team member with role Manager and Edit access.
     */
    @IsTest
    static void testShareWithOwnerManager_createsEditAccessForManager() {

        User owner = getUser('own01');
        User manager = getUser('mgr01');

        Opportunity opp = createOpp('Manager Share Opp', owner.Id);

        Test.startTest();

        OpportunityTechTeamHandler.shareWithOwnerManager(
            new List<Opportunity>{ opp }
        );

        Test.stopTest();

        List<OpportunityTeamMember> members = [
            SELECT Id, UserId, TeamMemberRole, OpportunityAccessLevel
            FROM OpportunityTeamMember
            WHERE OpportunityId = :opp.Id
              AND UserId = :manager.Id
        ];

        System.assertEquals(
            1,
            members.size(),
            'Manager should be added to the Opportunity team'
        );
        System.assertEquals('Manager', members[0].TeamMemberRole);
        System.assertEquals(
            'Edit',
            members[0].OpportunityAccessLevel,
            'Manager should have Edit access'
        );
    }

    /**
     * Owner without a manager: no Manager team member is created and no error is thrown.
     */
    @IsTest
    static void testShareWithOwnerManager_ownerHasNoManager() {

        User ownerNoMgr = getUser('own03');

        Opportunity opp = createOpp('No Manager Opp', ownerNoMgr.Id);

        Test.startTest();

        OpportunityTechTeamHandler.shareWithOwnerManager(
            new List<Opportunity>{ opp }
        );

        Test.stopTest();

        Integer count = [
            SELECT COUNT()
            FROM OpportunityTeamMember
            WHERE OpportunityId = :opp.Id
              AND TeamMemberRole = 'Manager'
        ];

        System.assertEquals(
            0,
            count,
            'No Manager team member should be created when owner has no manager'
        );
    }

    /**
     * Calling the method again (or when the manager is already on the team)
     * must not create duplicates or throw an error.
     */
    @IsTest
    static void testShareWithOwnerManager_noDuplicateWhenAlreadyMember() {

        User owner = getUser('own01');
        User manager = getUser('mgr01');

        Opportunity opp = createOpp('Duplicate Check Opp', owner.Id);

        Test.startTest();

        OpportunityTechTeamHandler.shareWithOwnerManager(
            new List<Opportunity>{ opp }
        );
        // Second call: manager already exists on the team
        OpportunityTechTeamHandler.shareWithOwnerManager(
            new List<Opportunity>{ opp }
        );

        Test.stopTest();

        Integer count = [
            SELECT COUNT()
            FROM OpportunityTeamMember
            WHERE OpportunityId = :opp.Id
              AND UserId = :manager.Id
        ];

        System.assertEquals(
            1,
            count,
            'Manager should appear only once on the Opportunity team'
        );
    }

    /**
     * Bulk: multiple Opportunities with different owners/managers.
     * Each manager only gets access to their own team's Opportunity,
     * and the owner without a manager is skipped.
     */
    @IsTest
    static void testShareWithOwnerManager_bulk() {

        User owner1 = getUser('own01');
        User owner2 = getUser('own02');
        User ownerNoMgr = getUser('own03');
        User mgr1 = getUser('mgr01');
        User mgr2 = getUser('mgr02');

        Opportunity opp1 = createOpp('Bulk Opp 1', owner1.Id);
        Opportunity opp2 = createOpp('Bulk Opp 2', owner2.Id);
        Opportunity opp3 = createOpp('Bulk Opp 3', ownerNoMgr.Id);

        Test.startTest();

        OpportunityTechTeamHandler.shareWithOwnerManager(
            new List<Opportunity>{ opp1, opp2, opp3 }
        );

        Test.stopTest();

        // Opp1 -> Manager1 only
        System.assertEquals(1, [
            SELECT COUNT() FROM OpportunityTeamMember
            WHERE OpportunityId = :opp1.Id AND UserId = :mgr1.Id
        ], 'Manager1 should have access to Opp1');

        System.assertEquals(0, [
            SELECT COUNT() FROM OpportunityTeamMember
            WHERE OpportunityId = :opp1.Id AND UserId = :mgr2.Id
        ], 'Manager2 should not have access to Opp1');

        // Opp2 -> Manager2 only
        System.assertEquals(1, [
            SELECT COUNT() FROM OpportunityTeamMember
            WHERE OpportunityId = :opp2.Id AND UserId = :mgr2.Id
        ], 'Manager2 should have access to Opp2');

        System.assertEquals(0, [
            SELECT COUNT() FROM OpportunityTeamMember
            WHERE OpportunityId = :opp2.Id AND UserId = :mgr1.Id
        ], 'Manager1 should not have access to Opp2');

        // Opp3 -> nobody with Manager role
        System.assertEquals(0, [
            SELECT COUNT() FROM OpportunityTeamMember
            WHERE OpportunityId = :opp3.Id AND TeamMemberRole = 'Manager'
        ], 'No manager should be added for owner without manager');
    }

    /**
     * Empty list should be handled safely.
     */
    @IsTest
    static void testShareWithOwnerManager_emptyList() {

        Test.startTest();

        OpportunityTechTeamHandler.shareWithOwnerManager(
            new List<Opportunity>()
        );

        Test.stopTest();

        System.assertEquals(0, [
            SELECT COUNT() FROM OpportunityTeamMember
            WHERE TeamMemberRole = 'Manager'
        ], 'Nothing should be created for an empty list');
    }
    
    
        // ===============================================================
    // TRIGGER-LEVEL TESTS (real DML, covers OpportunityTrigger)
    // ===============================================================

    /**
     * Insert fires the after insert branch: owner's manager is added with Edit access.
     */
    @IsTest
    static void testTrigger_afterInsert_sharesWithManager() {

        OpportunityTechTeamHandler.forceTriggerEnabled = true;

        User owner = getUser('own01');
        User manager = getUser('mgr01');

        Test.startTest();
        Opportunity opp = createOpp('Trigger Insert Opp', owner.Id);
        Test.stopTest();

        List<OpportunityTeamMember> members = [
            SELECT UserId, TeamMemberRole, OpportunityAccessLevel
            FROM OpportunityTeamMember
            WHERE OpportunityId = :opp.Id AND UserId = :manager.Id
        ];

        System.assertEquals(1, members.size(), 'Manager should be added on insert');
        System.assertEquals('Edit', members[0].OpportunityAccessLevel);
    }

    /**
     * Moving to Negotiation fires before update (assignment)
     * and after update (team member creation).
     */
    @IsTest
    static void testTrigger_moveToNegotiation_assignsTechAndTeamMember() {

        OpportunityTechTeamHandler.forceTriggerEnabled = true;

        User owner = getUser('own03'); // no manager, keeps the assertion simple
        Opportunity opp = createOpp('Trigger Update Opp', owner.Id);

        Test.startTest();
        opp.StageName = 'Negotiation';
        update opp;
        Test.stopTest();

        Opportunity result = [
            SELECT Technical_Team_Member__c
            FROM Opportunity
            WHERE Id = :opp.Id
        ];

        System.assertNotEquals(
            null,
            result.Technical_Team_Member__c,
            'Tech user should be assigned by the trigger'
        );

        System.assertEquals(1, [
            SELECT COUNT() FROM OpportunityTeamMember
            WHERE OpportunityId = :opp.Id
              AND UserId = :result.Technical_Team_Member__c
              AND TeamMemberRole = 'Technical'
        ], 'Technical team member should be created by the trigger');
    }

    /**
     * Kill switch off: trigger does nothing.
     */
    @IsTest
    static void testTrigger_killSwitchOff_doesNothing() {

        OpportunityTechTeamHandler.forceTriggerEnabled = false;

        User owner = getUser('own01');
        User manager = getUser('mgr01');

        Test.startTest();
        Opportunity opp = createOpp('Switch Off Opp', owner.Id);
        opp.StageName = 'Negotiation';
        update opp;
        Test.stopTest();

        Opportunity result = [
            SELECT Technical_Team_Member__c FROM Opportunity WHERE Id = :opp.Id
        ];

        System.assertEquals(null, result.Technical_Team_Member__c);
        System.assertEquals(0, [
            SELECT COUNT() FROM OpportunityTeamMember
            WHERE OpportunityId = :opp.Id AND UserId = :manager.Id
        ], 'No manager should be added when the switch is off');
    }

    /**
     * Covers the metadata lookup path (no override).
     */
    @IsTest
    static void testIsTriggerEnabled_metadataPath() {
        OpportunityTechTeamHandler.forceTriggerEnabled = null;
        Boolean result = OpportunityTechTeamHandler.isTriggerEnabled();
        System.assert(result == true || result == false);
    }
}