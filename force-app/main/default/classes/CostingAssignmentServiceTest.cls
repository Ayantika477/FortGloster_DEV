@IsTest
private class CostingAssignmentServiceTest {

    @TestSetup
    static void setupTestData() {
        // 1. Fetch standard profile for test users
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        // 2. Create Test Users with unique usernames to prevent duplicates
        String uniqueHash = String.valueOf(DateTime.now().getTime());
        User user1 = new User(
            Alias = 'usr1', Email = 'user1_' + uniqueHash + '@test.com',
            EmailEncodingKey = 'UTF-8', LastName = 'Testing1', LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US', ProfileId = standardProfile.Id,
            TimeZoneSidKey = 'America/Los_Angeles', UserName = 'user1_' + uniqueHash + '@test.com', 
            IsActive = true
        );
        User user2 = new User(
            Alias = 'usr2', Email = 'user2_' + uniqueHash + '@test.com',
            EmailEncodingKey = 'UTF-8', LastName = 'Testing2', LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US', ProfileId = standardProfile.Id,
            TimeZoneSidKey = 'America/Los_Angeles', UserName = 'user2_' + uniqueHash + '@test.com', 
            IsActive = true
        );
        insert new List<User>{ user1, user2 };

       
       // 3. Create Group and Group Members 
        System.runAs(new User(Id = UserInfo.getUserId())) {
            
            // Check if the group already exists in the org
            List<Group> existingGroups = [SELECT Id FROM Group WHERE DeveloperName = 'FG_Costing_Team' LIMIT 1];
            Group fgGroup;
            
            if (!existingGroups.isEmpty()) {
                fgGroup = existingGroups[0];
                // Safely clear out real members in the test context so our assertions remain predictable
                delete [SELECT Id FROM GroupMember WHERE GroupId = :fgGroup.Id]; 
            } else {
                fgGroup = new Group(Name = 'FG Costing Team', DeveloperName = 'FG_Costing_Team');
                insert fgGroup;
            }

            // Insert our mock test users into the group
            GroupMember gm1 = new GroupMember(GroupId = fgGroup.Id, UserOrGroupId = user1.Id);
            GroupMember gm2 = new GroupMember(GroupId = fgGroup.Id, UserOrGroupId = user2.Id);
            insert new List<GroupMember>{ gm1, gm2 };
        }

        // 4. Create a Test Opportunity
        Opportunity opp = new Opportunity(
            Name = 'Test Costing Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert opp;
    }

    @IsTest
    static void testInitialAssignment_Success() {
        // Test scenario: No Custom Setting exists yet (First Run)
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        List<User> users = [SELECT Id FROM User WHERE Alias IN ('usr1', 'usr2') ORDER BY Id ASC];

        CostingAssignmentService.Request req = new CostingAssignmentService.Request();
        req.opportunityId = opp.Id;

        Test.startTest();
        List<CostingAssignmentService.Response> responses = CostingAssignmentService.assignFromFlow(new List<CostingAssignmentService.Request>{ req });
        Test.stopTest();

        // Assertions
        System.assertEquals(1, responses.size(), 'Should return exactly 1 response');
        System.assertEquals(true, responses[0].isSuccess, 'Assignment should be successful');
        System.assertEquals(users[0].Id, responses[0].assignedUserId, 'Should assign the first user in the group');
        
        Costing_Assignment__c cs = Costing_Assignment__c.getOrgDefaults();
        System.assertEquals(users[0].Id, cs.Last_Assigned_User__c, 'Custom Setting should track the assigned user');
    }

    @IsTest
    static void testRoundRobin_NextAssignment() {
        // Test scenario: A previous user was tracked in the Custom Setting
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        List<User> users = [SELECT Id FROM User WHERE Alias IN ('usr1', 'usr2') ORDER BY Id ASC];

        // Seed Custom Setting with the first user
        Costing_Assignment__c cs = new Costing_Assignment__c(Last_Assigned_User__c = users[0].Id);
        insert cs;

        CostingAssignmentService.Request req = new CostingAssignmentService.Request();
        req.opportunityId = opp.Id;

        Test.startTest();
        List<CostingAssignmentService.Response> responses = CostingAssignmentService.assignFromFlow(new List<CostingAssignmentService.Request>{ req });
        Test.stopTest();

        // Assertions
        System.assertEquals(true, responses[0].isSuccess, 'Assignment should be successful');
        System.assertEquals(users[1].Id, responses[0].assignedUserId, 'Should round-robin to the second user');
    }

    @IsTest
    static void testNullOpportunityId() {
        // Test scenario: The Opportunity ID is missing from Flow input
        CostingAssignmentService.Request req = new CostingAssignmentService.Request();
        req.opportunityId = null;

        Test.startTest();
        List<CostingAssignmentService.Response> responses = CostingAssignmentService.assignFromFlow(new List<CostingAssignmentService.Request>{ req });
        Test.stopTest();

        // Assertions
        System.assertEquals(false, responses[0].isSuccess, 'Should fail gracefully');
        System.assertEquals('Opportunity Id is NULL', responses[0].message, 'Should return appropriate error message');
    }

    @IsTest
    static void testNoActiveUsersInGroup() {
        // Test scenario: The group exists but has no active members
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];
        
        // Delete GroupMembers to simulate an empty group
        List<GroupMember> members = [SELECT Id FROM GroupMember WHERE Group.DeveloperName = 'FG_Costing_Team'];
        System.runAs(new User(Id = UserInfo.getUserId())) {
            delete members;
        }

        CostingAssignmentService.Request req = new CostingAssignmentService.Request();
        req.opportunityId = opp.Id;

        Test.startTest();
        List<CostingAssignmentService.Response> responses = CostingAssignmentService.assignFromFlow(new List<CostingAssignmentService.Request>{ req });
        Test.stopTest();

        // Assertions
        System.assertEquals(false, responses[0].isSuccess, 'Should fail gracefully because no users exist');
        System.assertEquals('No users found in FG_Costing_Team group', responses[0].message, 'Should match empty group error message');
    }

    @IsTest
    static void testExceptionHandling() {
        // Test scenario: Forcing an unexpected exception to hit the catch block
        Test.startTest();
        // Passing a literal null request into the list triggers a NullPointerException
        List<CostingAssignmentService.Response> responses = CostingAssignmentService.assignFromFlow(new List<CostingAssignmentService.Request>{ null });
        Test.stopTest();

        // Assertions
        System.assertEquals(1, responses.size(), 'Should still return a response element for the failure');
        System.assertEquals(false, responses[0].isSuccess, 'Should catch the exception and flag success as false');
        System.assert(responses[0].message.startsWith('Error:'), 'Message should start with Error text from the catch block');
    }
}