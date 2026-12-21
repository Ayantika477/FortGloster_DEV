@IsTest
private class TechTeamAssignmentServiceTest {

    // Generate mock User IDs to optimize test performance
    private static final Id USER_1 = '005000000000001AAA';
    private static final Id USER_2 = '005000000000002AAA';
    private static final Id USER_3 = '005000000000003AAA';

    @IsTest
    static void testInitialAssignment() {
        // Test scenario where no Custom Setting exists yet (First Assignment)
        TechTeamAssignmentService.Request req = new TechTeamAssignmentService.Request();
        req.activeUserIds = new List<Id>{ USER_1, USER_2, USER_3 };

        Test.startTest();
        List<TechTeamAssignmentService.Response> responses = TechTeamAssignmentService.assignTechUser(new List<TechTeamAssignmentService.Request>{ req });
        Test.stopTest();

        // Assertions
        System.assertEquals(1, responses.size(), 'Should return one response');
        System.assertEquals(true, responses[0].isSuccess, 'Assignment should be successful');
        System.assertEquals(USER_1, responses[0].assignedUserId, 'Should assign the first user in the list');
        
        // Verify Custom Setting was updated
        Costing_Assignment__c cs = Costing_Assignment__c.getOrgDefaults();
        System.assertEquals(USER_1, cs.Last_Assigned_Tech_User_ID__c, 'Custom Setting should track the last assigned user');
    }

    @IsTest
    static void testRoundRobinNextAssignment() {
        // Test scenario where the first user was previously assigned
        Costing_Assignment__c cs = new Costing_Assignment__c(Last_Assigned_Tech_User_ID__c = USER_1);
        insert cs;

        TechTeamAssignmentService.Request req = new TechTeamAssignmentService.Request();
        req.activeUserIds = new List<Id>{ USER_1, USER_2, USER_3 };

        Test.startTest();
        List<TechTeamAssignmentService.Response> responses = TechTeamAssignmentService.assignTechUser(new List<TechTeamAssignmentService.Request>{ req });
        Test.stopTest();

        // Assertions
        System.assertEquals(USER_2, responses[0].assignedUserId, 'Should assign the next user in the list (USER_2)');
    }

    @IsTest
    static void testRoundRobinWrapAround() {
        // Test scenario where the last user in the list was previously assigned
        Costing_Assignment__c cs = new Costing_Assignment__c(Last_Assigned_Tech_User_ID__c = USER_3);
        insert cs;

        TechTeamAssignmentService.Request req = new TechTeamAssignmentService.Request();
        req.activeUserIds = new List<Id>{ USER_1, USER_2, USER_3 };

        Test.startTest();
        List<TechTeamAssignmentService.Response> responses = TechTeamAssignmentService.assignTechUser(new List<TechTeamAssignmentService.Request>{ req });
        Test.stopTest();

        // Assertions
        System.assertEquals(USER_1, responses[0].assignedUserId, 'Should wrap around and assign the first user (USER_1)');
    }

    @IsTest
    static void testUserNotInList() {
        // Test scenario where the last assigned user is no longer in the provided list
        Id deactivatedUser = '005000000000004AAA';
        Costing_Assignment__c cs = new Costing_Assignment__c(Last_Assigned_Tech_User_ID__c = deactivatedUser);
        insert cs;

        TechTeamAssignmentService.Request req = new TechTeamAssignmentService.Request();
        req.activeUserIds = new List<Id>{ USER_1, USER_2, USER_3 };

        Test.startTest();
        List<TechTeamAssignmentService.Response> responses = TechTeamAssignmentService.assignTechUser(new List<TechTeamAssignmentService.Request>{ req });
        Test.stopTest();

        // Assertions
        System.assertEquals(USER_1, responses[0].assignedUserId, 'Should default to the first user if the last assigned user is not found');
    }

    @IsTest
    static void testEmptyUserList() {
        // Test scenario where Flow passes an empty or null list
        TechTeamAssignmentService.Request req = new TechTeamAssignmentService.Request();
        req.activeUserIds = new List<Id>(); // Empty list

        Test.startTest();
        List<TechTeamAssignmentService.Response> responses = TechTeamAssignmentService.assignTechUser(new List<TechTeamAssignmentService.Request>{ req });
        Test.stopTest();

        // Assertions
        System.assertEquals(false, responses[0].isSuccess, 'Success flag should be false');
        System.assertEquals('No users received from Flow', responses[0].message, 'Should return appropriate error message');
    }

    @IsTest
    static void testExceptionHandling() {
        // Test scenario to intentionally hit the catch block in assignTechUser
        // Passing a null request object will cause a NullPointerException when req.activeUserIds is accessed
        
        Test.startTest();
        // Inject a null Request into the list
        List<TechTeamAssignmentService.Response> responses = TechTeamAssignmentService.assignTechUser(new List<TechTeamAssignmentService.Request>{ null });
        Test.stopTest();

        // Assertions
        System.assertEquals(1, responses.size(), 'Should still return a response for the failed request');
        System.assertEquals(false, responses[0].isSuccess, 'Success flag should be false due to exception');
        System.assert(responses[0].message.startsWith('Error:'), 'Message should contain the exception text');
    }
}