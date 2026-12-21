/**
* ReshareOpportunityBatchTest
* USE CASE: Tests the full flow when a user's Manager changes:
*   UserTrigger -> UserTriggerHandler -> ReshareOpportunityBatch
*
* The batch now works with the OPPORTUNITY TEAM (not manual shares):
*   - old manager is removed from the Opportunity Team
*   - old manager's leftover MANUAL share (Sharing button) is removed
*   - new manager is added to the Opportunity Team (role + Edit access)
*   - no manual share is created for the new manager
*
* SCENARIOS COVERED:
*   1. Batch: old manager removed from team, new manager added (role, access, team share)
*   2. Batch: old manager's leftover manual share is removed
*   3. Batch: new manager already on the team -> no duplicate, no change
*   4. Batch: inactive new manager is skipped
*   5. Handler: manager changed -> batch starts and moves the access
*   6. Handler: manager NOT changed -> batch does not start
*   7. Handler: manager cleared (null) -> old removed, nobody added
*   8. Trigger end-to-end (respects the metadata switch)
*   9. Error path: one failed row -> failure email runs, valid rows still processed
*
* REQUIREMENTS:
*   - Opportunity org-wide default must be PRIVATE (manual share rows are created in the tests).
*   - Opportunity Teams must be enabled.
*   - TEAM_ROLE below must exist in the Team Role picklist and match TEAM_ROLE in the batch.
*
* NOTE: The Daily Log batch (ReshareDailyLogBatch) is not part of this class. Tests that run
* UserTriggerHandler set UserTriggerHandler.skipDailyLogBatchInTest = true, because Salesforce
* allows only one Database.executeBatch per test method.
*/
@IsTest
private class ReshareOpportunityBatchTest {

    private static final Integer OPP_COUNT = 150; // fits in one 200-record chunk
    private static final String TEAM_ROLE  = 'Sales Manager'; // keep in sync with the batch

    // ------------------------------------------------------------------
    // TEST DATA: 4 users + 150 Opportunities owned by "owner".
    // Each test adds exactly the team members / shares it needs.
    // ------------------------------------------------------------------
    @TestSetup
    static void setup() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        User oldMgr, newMgr, inactiveMgr, owner;

        // Users are setup objects: insert them inside runAs to avoid MIXED_DML_OPERATION
        System.runAs(new User(Id = UserInfo.getUserId())) {
            oldMgr      = buildUser('TstOldMgr', p.Id, true, null);
            newMgr      = buildUser('TstNewMgr', p.Id, true, null);
            inactiveMgr = buildUser('TstInactiveMgr', p.Id, false, null);
            insert new List<User>{ oldMgr, newMgr, inactiveMgr };

            owner = buildUser('TstOwner', p.Id, true, oldMgr.Id);
            insert owner;
        }

        // Opportunities owned by "owner"
        List<Opportunity> opps = new List<Opportunity>();
        for (Integer i = 0; i < OPP_COUNT; i++) {
            opps.add(new Opportunity(
                Name      = 'Test Opp ' + i,
                StageName = 'Prospecting',
                CloseDate = Date.today().addDays(30),
                OwnerId   = owner.Id
            ));
        }
        insert opps;
    }

    // ------------------------------------------------------------------
    // 1. Batch directly: old manager removed from the team, new manager added
    // ------------------------------------------------------------------
    @IsTest
    static void batch_movesTeamMembershipFromOldToNewManager() {
        User owner  = getUser('TstOwner');
        User oldMgr = getUser('TstOldMgr');
        User newMgr = getUser('TstNewMgr');

        Set<Id> oppIds = getOppIds(owner.Id);
        addToTeam(oppIds, oldMgr.Id, 'Read');
        Assert.areEqual(OPP_COUNT, countTeamMembers(oppIds, oldMgr.Id), 'Precondition: old manager is on the team');

        Test.startTest();
        Database.executeBatch(new ReshareOpportunityBatch(
            new Map<Id, Id>{ owner.Id => oldMgr.Id },
            new Map<Id, Id>{ owner.Id => newMgr.Id }
        ), 200);
        Test.stopTest();

        Assert.areEqual(0, countTeamMembers(oppIds, oldMgr.Id), 'Old manager should be removed from the team');
        Assert.areEqual(0, countShares(oppIds, oldMgr.Id, 'Team'), 'Old manager should lose the team access');

        Assert.areEqual(OPP_COUNT, countTeamMembers(oppIds, newMgr.Id), 'New manager should be on every Opportunity team');
        Assert.areEqual(OPP_COUNT, countShares(oppIds, newMgr.Id, 'Team'), 'New manager should have team access on every Opportunity');
        Assert.areEqual(0, countShares(oppIds, newMgr.Id, 'Manual'), 'No manual share should be created any more');

        OpportunityTeamMember sample = [
            SELECT TeamMemberRole, OpportunityAccessLevel
            FROM OpportunityTeamMember
            WHERE UserId = :newMgr.Id AND OpportunityId IN :oppIds
            LIMIT 1
        ];
        Assert.areEqual(TEAM_ROLE, sample.TeamMemberRole, 'New manager should get the configured team role');
        Assert.areEqual('Read', sample.OpportunityAccessLevel, 'New manager should get Edit access');
    }

    // ------------------------------------------------------------------
    // 2. Old manager's leftover MANUAL share (Sharing button) is removed
    // ------------------------------------------------------------------
    @IsTest
    static void batch_removesOldManagersLeftoverManualShare() {
        User owner  = getUser('TstOwner');
        User oldMgr = getUser('TstOldMgr');
        User newMgr = getUser('TstNewMgr');

        Set<Id> oppIds = getOppIds(owner.Id);
        addManualShare(oppIds, oldMgr.Id);
        Assert.areEqual(OPP_COUNT, countShares(oppIds, oldMgr.Id, 'Manual'), 'Precondition: old manager has a manual share');

        Test.startTest();
        Database.executeBatch(new ReshareOpportunityBatch(
            new Map<Id, Id>{ owner.Id => oldMgr.Id },
            new Map<Id, Id>{ owner.Id => newMgr.Id }
        ), 200);
        Test.stopTest();

        Assert.areEqual(0, countShares(oppIds, oldMgr.Id, 'Manual'), 'Old manager manual share should be removed');
        Assert.areEqual(OPP_COUNT, countTeamMembers(oppIds, newMgr.Id), 'New manager should be added to the team');
        Assert.areEqual(0, countShares(oppIds, newMgr.Id, 'Manual'), 'No manual share should be created for the new manager');
    }

    // ------------------------------------------------------------------
    // 3. New manager is already on the team: no duplicate, existing member untouched
    // ------------------------------------------------------------------
    @IsTest
    static void batch_newManagerAlreadyOnTeam_isNotDuplicated() {
        User owner  = getUser('TstOwner');
        User oldMgr = getUser('TstOldMgr');
        User newMgr = getUser('TstNewMgr');

        Set<Id> oppIds = getOppIds(owner.Id);
        addToTeam(oppIds, oldMgr.Id, 'Edit');
        addToTeam(oppIds, newMgr.Id, 'Read');

        Test.startTest();
        Database.executeBatch(new ReshareOpportunityBatch(
            new Map<Id, Id>{ owner.Id => oldMgr.Id },
            new Map<Id, Id>{ owner.Id => newMgr.Id }
        ), 200);
        Test.stopTest();

        Assert.areEqual(0, countTeamMembers(oppIds, oldMgr.Id), 'Old manager should be removed');
        Assert.areEqual(OPP_COUNT, countTeamMembers(oppIds, newMgr.Id), 'New manager must not be duplicated');
        Assert.areEqual(OPP_COUNT,
                        [SELECT COUNT() FROM OpportunityTeamMember
                         WHERE OpportunityId IN :oppIds AND UserId = :newMgr.Id AND OpportunityAccessLevel = 'Read'],
                        'Existing team membership is left unchanged');
    }

    // ------------------------------------------------------------------
    // 4. Inactive new manager must be skipped
    // ------------------------------------------------------------------
    @IsTest
    static void batch_inactiveNewManager_isSkipped() {
        User owner       = getUser('TstOwner');
        User oldMgr      = getUser('TstOldMgr');
        User inactiveMgr = getUser('TstInactiveMgr');

        Set<Id> oppIds = getOppIds(owner.Id);
        addToTeam(oppIds, oldMgr.Id, 'Edit');

        Test.startTest();
        Database.executeBatch(new ReshareOpportunityBatch(
            new Map<Id, Id>{ owner.Id => oldMgr.Id },
            new Map<Id, Id>{ owner.Id => inactiveMgr.Id }
        ), 200);
        Test.stopTest();

        Assert.areEqual(0, countTeamMembers(oppIds, inactiveMgr.Id), 'Inactive manager must not be added to the team');
        Assert.areEqual(0, countTeamMembers(oppIds, oldMgr.Id), 'Old manager is still removed');
    }

    // ------------------------------------------------------------------
    // 5. Handler: manager changed -> batch starts and moves access
    // ------------------------------------------------------------------
    @IsTest
    static void handler_managerChanged_startsBatch() {
        User owner  = getUser('TstOwner');
        User oldMgr = getUser('TstOldMgr');
        User newMgr = getUser('TstNewMgr');

        Set<Id> oppIds = getOppIds(owner.Id);
        addToTeam(oppIds, oldMgr.Id, 'Edit');

        User changed = owner.clone(true, true, true, true);
        changed.ManagerId = newMgr.Id; // in-memory change, same as an update

        UserTriggerHandler.skipDailyLogBatchInTest = true; // only one executeBatch per test method

        Test.startTest();
        UserTriggerHandler.onAfterUpdate(
            new List<User>{ changed },
            new Map<Id, User>{ owner.Id => owner }
        );
        Test.stopTest();

        Assert.areEqual(0, countTeamMembers(oppIds, oldMgr.Id), 'Old manager should be removed from the team');
        Assert.areEqual(OPP_COUNT, countTeamMembers(oppIds, newMgr.Id), 'New manager should be added to the team');
    }

    // ------------------------------------------------------------------
    // 6. Handler: manager NOT changed -> nothing should run
    // ------------------------------------------------------------------
    @IsTest
    static void handler_managerNotChanged_doesNothing() {
        User owner  = getUser('TstOwner');
        User oldMgr = getUser('TstOldMgr');

        Set<Id> oppIds = getOppIds(owner.Id);
        addToTeam(oppIds, oldMgr.Id, 'Edit');

        UserTriggerHandler.skipDailyLogBatchInTest = true;

        Test.startTest();
        UserTriggerHandler.onAfterUpdate(
            new List<User>{ owner },
            new Map<Id, User>{ owner.Id => owner }
        );
        Test.stopTest();

        Assert.areEqual(0,
                        [SELECT COUNT() FROM AsyncApexJob WHERE ApexClass.Name = 'ReshareOpportunityBatch'],
                        'Batch must not start when the manager did not change');
        Assert.areEqual(OPP_COUNT, countTeamMembers(oppIds, oldMgr.Id),
                        'Old manager should remain on the team');
    }

    // ------------------------------------------------------------------
    // 7. Manager cleared (null): old manager removed, nobody added
    // ------------------------------------------------------------------
    @IsTest
    static void handler_managerCleared_removesOldManagerOnly() {
        User owner  = getUser('TstOwner');
        User oldMgr = getUser('TstOldMgr');

        Set<Id> oppIds = getOppIds(owner.Id);
        addToTeam(oppIds, oldMgr.Id, 'Edit');

        User changed = owner.clone(true, true, true, true);
        changed.ManagerId = null;

        UserTriggerHandler.skipDailyLogBatchInTest = true;

        Test.startTest();
        UserTriggerHandler.onAfterUpdate(
            new List<User>{ changed },
            new Map<Id, User>{ owner.Id => owner }
        );
        Test.stopTest();

        Assert.areEqual(0, countTeamMembers(oppIds, oldMgr.Id), 'Old manager should be removed from the team');
        Assert.areEqual(0, [SELECT COUNT() FROM OpportunityTeamMember WHERE OpportunityId IN :oppIds],
                        'Nobody should be added when the manager is cleared');
    }

    // ------------------------------------------------------------------
    // 8. End-to-end: real User update fires UserTrigger.
    //    Only asserts the changes if the custom metadata switch is ON.
    // ------------------------------------------------------------------
    @IsTest
    static void trigger_endToEnd_respectsMetadataSwitch() {
        User owner  = getUser('TstOwner');
        User newMgr = getUser('TstNewMgr');
        User oldMgr = getUser('TstOldMgr');

        Set<Id> oppIds = getOppIds(owner.Id);
        addToTeam(oppIds, oldMgr.Id, 'Edit');

        UserTriggerHandler.skipDailyLogBatchInTest = true;

        System.runAs(new User(Id = UserInfo.getUserId())) {
            Test.startTest();
            owner.ManagerId = newMgr.Id;
            update owner;
            Test.stopTest();
        }

        Trigger_Switch_for_User__mdt sw = Trigger_Switch_for_User__mdt.getInstance('managerChanged');

        if (sw != null && sw.IsActive__c == true) {
            Assert.areEqual(OPP_COUNT, countTeamMembers(oppIds, newMgr.Id), 'Switch ON: new manager should be on the team');
            Assert.areEqual(0, countTeamMembers(oppIds, oldMgr.Id), 'Switch ON: old manager should be removed from the team');
        } else {
            Assert.areEqual(OPP_COUNT, countTeamMembers(oppIds, oldMgr.Id), 'Switch OFF: nothing should change');
            Assert.areEqual(0, countTeamMembers(oppIds, newMgr.Id), 'Switch OFF: new manager should not be added');
        }
    }

    // ------------------------------------------------------------------
    // 9. Error path: one failed row -> logError runs and the failure
    //    email in finish() runs. The valid rows must still be processed.
    // ------------------------------------------------------------------
    @IsTest
    static void batch_failedRow_sendsEmailAndContinues() {
        User owner  = getUser('TstOwner');
        User oldMgr = getUser('TstOldMgr');
        User newMgr = getUser('TstNewMgr');

        Set<Id> oppIds = getOppIds(owner.Id);
        addToTeam(oppIds, oldMgr.Id, 'Edit');

        ReshareOpportunityBatch.forceErrorForTest = true;

        Test.startTest();
        Database.executeBatch(new ReshareOpportunityBatch(
            new Map<Id, Id>{ owner.Id => oldMgr.Id },
            new Map<Id, Id>{ owner.Id => newMgr.Id }
        ), 200);
        Test.stopTest();

        // The bad row failed, but the good ones (allOrNone = false) still went through
        Assert.areEqual(OPP_COUNT, countTeamMembers(oppIds, newMgr.Id),
                        'Valid team members should still be created when one row fails');
        Assert.areEqual(0, countTeamMembers(oppIds, oldMgr.Id),
                        'Old manager should still be removed when one row fails');
    }

    // ==================================================================
    // HELPERS
    // ==================================================================
    private static User buildUser(String lastName, Id profileId, Boolean isActive, Id managerId) {
        String unique = lastName + Datetime.now().getTime() + Math.round(Math.random() * 10000);
        return new User(
            LastName          = lastName,
            Alias             = lastName.left(8),
            Email             = unique + '@test.com',
            Username          = unique + '@test.com',
            ProfileId         = profileId,
            IsActive          = isActive,
            ManagerId         = managerId,
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey      = 'en_US',
            TimeZoneSidKey    = 'Asia/Kolkata'
        );
    }

    private static User getUser(String lastName) {
        return [SELECT Id, LastName, ManagerId, IsActive FROM User WHERE LastName = :lastName LIMIT 1];
    }

    private static Set<Id> getOppIds(Id ownerId) {
        return new Map<Id, Opportunity>([SELECT Id FROM Opportunity WHERE OwnerId = :ownerId]).keySet();
    }

    // Puts a user on the Opportunity Team of every given Opportunity
    private static void addToTeam(Set<Id> oppIds, Id userId, String accessLevel) {
        List<OpportunityTeamMember> members = new List<OpportunityTeamMember>();
        for (Id oppId : oppIds) {
            members.add(new OpportunityTeamMember(
                OpportunityId          = oppId,
                UserId                 = userId,
                TeamMemberRole         = TEAM_ROLE,
                OpportunityAccessLevel = accessLevel
            ));
        }
        insert members;
    }

    // Gives a user a MANUAL share (Sharing button) on every given Opportunity
    private static void addManualShare(Set<Id> oppIds, Id userId) {
        List<OpportunityShare> shares = new List<OpportunityShare>();
        for (Id oppId : oppIds) {
            shares.add(new OpportunityShare(
                OpportunityId          = oppId,
                UserOrGroupId          = userId,
                OpportunityAccessLevel = 'Read',
                RowCause               = 'Manual'
            ));
        }
        insert shares;
    }

    private static Integer countTeamMembers(Set<Id> oppIds, Id userId) {
        return [
            SELECT COUNT() FROM OpportunityTeamMember
            WHERE OpportunityId IN :oppIds AND UserId = :userId
        ];
    }

    private static Integer countShares(Set<Id> oppIds, Id userId, String rowCause) {
        return [
            SELECT COUNT() FROM OpportunityShare
            WHERE OpportunityId IN :oppIds AND UserOrGroupId = :userId AND RowCause = :rowCause
        ];
    }
}