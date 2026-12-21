@isTest
private class AttendanceSharingServiceTest {

    @testSetup
    static void setupTestData() {
        // 1. Setup User Hierarchy
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        // Create L2 Manager
        User l2Manager = new User(
            FirstName = 'Test',
            LastName = 'L2Manager',
            Email = 'l2manager@testorg.com',
            Username = 'l2manager' + DateTime.now().getTime() + '@testorg.com',
            Alias = 'l2mgr',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = p.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert l2Manager;

        // Create Manager
        User manager = new User(
            FirstName = 'Test',
            LastName = 'Manager',
            Email = 'manager@testorg.com',
            Username = 'manager' + DateTime.now().getTime() + '@testorg.com',
            Alias = 'mgr',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = p.Id,
            LanguageLocaleKey = 'en_US',
            ManagerId = l2Manager.Id // Set L2 Manager
        );
        insert manager;

        // Create Record Owner
        User recordOwner = new User(
            FirstName = 'Test',
            LastName = 'Owner',
            Email = 'owner@testorg.com',
            Username = 'owner' + DateTime.now().getTime() + '@testorg.com',
            Alias = 'owner',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = p.Id,
            LanguageLocaleKey = 'en_US',
            ManagerId = manager.Id,       // Set Manager
            L2_Manager__c = l2Manager.Id  // Set L2 Manager
        );
        insert recordOwner;

        // 2. Setup Data as the Record Owner to avoid mixed DML issues
        System.runAs(recordOwner) {
            Daily_Log__c log = new Daily_Log__c();
            // Populate any required fields for Daily_Log__c here
            insert log;

            CheckIn_CMV__Visit__c visit = new CheckIn_CMV__Visit__c(
                Daily_Log__c = log.Id
                // Populate any other required fields here
            );
            insert visit;
        }
    }

    @isTest
    static void testHandleDailyLogSharing() {
        // Fetch test data
        Daily_Log__c log = [SELECT Id, OwnerId FROM Daily_Log__c LIMIT 1];
        User owner = [SELECT Id, ManagerId, L2_Manager__c FROM User WHERE Id = :log.OwnerId LIMIT 1];

        Test.startTest();
        // Execute the method
        AttendanceSharingService.handleDailyLogSharing(new Set<Id>{log.Id});
        Test.stopTest();

        // Assert Daily Log Shares were created
        List<Daily_Log__Share> logShares = [
            SELECT Id, UserOrGroupId, AccessLevel, RowCause 
            FROM Daily_Log__Share 
            WHERE ParentId = :log.Id 
            AND RowCause = 'Manual'
        ];
        
        System.assertEquals(2, logShares.size(), 'There should be 2 manual shares created for the Daily Log.');
        
        Set<Id> sharedUserIds = new Set<Id>();
        for(Daily_Log__Share share : logShares) {
            sharedUserIds.add(share.UserOrGroupId);
            System.assertEquals('Edit', share.AccessLevel, 'Access level should be Edit.');
        }
        System.assert(sharedUserIds.contains(owner.ManagerId), 'Log should be shared with Manager.');
        System.assert(sharedUserIds.contains(owner.L2_Manager__c), 'Log should be shared with L2 Manager.');

        // Assert Visit Shares were created (Cascading sharing)
        CheckIn_CMV__Visit__c visit = [SELECT Id FROM CheckIn_CMV__Visit__c WHERE Daily_Log__c = :log.Id LIMIT 1];
        List<CheckIn_CMV__Visit__Share> visitShares = [
            SELECT Id, UserOrGroupId, AccessLevel, RowCause 
            FROM CheckIn_CMV__Visit__Share 
            WHERE ParentId = :visit.Id 
            AND RowCause = 'Manual'
        ];
        
        System.assertEquals(2, visitShares.size(), 'There should be 2 manual shares created for the Visit.');
    }

    @isTest
    static void testHandleVisitSharing() {
        // Fetch test data
        CheckIn_CMV__Visit__c visit = [SELECT Id, Daily_Log__r.OwnerId FROM CheckIn_CMV__Visit__c LIMIT 1];
        User owner = [SELECT Id, ManagerId, L2_Manager__c FROM User WHERE Id = :visit.Daily_Log__r.OwnerId LIMIT 1];

        Test.startTest();
        // Execute the method
        AttendanceSharingService.handleVisitSharing(new Set<Id>{visit.Id});
        Test.stopTest();

        // Assert Visit Shares were created independently
        List<CheckIn_CMV__Visit__Share> visitShares = [
            SELECT Id, UserOrGroupId, AccessLevel, RowCause 
            FROM CheckIn_CMV__Visit__Share 
            WHERE ParentId = :visit.Id 
            AND RowCause = 'Manual'
        ];
        
        System.assertEquals(2, visitShares.size(), 'There should be 2 manual shares created for the Visit.');
        
        Set<Id> sharedUserIds = new Set<Id>();
        for(CheckIn_CMV__Visit__Share share : visitShares) {
            sharedUserIds.add(share.UserOrGroupId);
            System.assertEquals('Edit', share.AccessLevel, 'Access level should be Edit.');
        }
        System.assert(sharedUserIds.contains(owner.ManagerId), 'Visit should be shared with Manager.');
        System.assert(sharedUserIds.contains(owner.L2_Manager__c), 'Visit should be shared with L2 Manager.');
    }

    @isTest
    static void testShareRevocation() {
        // Fetch test data
        Daily_Log__c log = [SELECT Id, OwnerId FROM Daily_Log__c LIMIT 1];
        User owner = [SELECT Id, ManagerId, L2_Manager__c FROM User WHERE Id = :log.OwnerId LIMIT 1];
        
        // Initial Sharing
        AttendanceSharingService.handleDailyLogSharing(new Set<Id>{log.Id});
        
        // Remove L2 Manager to test the 'SharesToDelete' logic
        owner.L2_Manager__c = null;
        update owner;

        Test.startTest();
        // Re-run sharing logic
        AttendanceSharingService.handleDailyLogSharing(new Set<Id>{log.Id});
        Test.stopTest();

        // Assert one share was deleted
        List<Daily_Log__Share> logShares = [
            SELECT Id, UserOrGroupId 
            FROM Daily_Log__Share 
            WHERE ParentId = :log.Id 
            AND RowCause = 'Manual'
        ];
        
        System.assertEquals(1, logShares.size(), 'There should only be 1 manual share remaining.');
        System.assertEquals(owner.ManagerId, logShares[0].UserOrGroupId, 'The remaining share should belong to the Manager.');
    }

    @isTest
    static void testNullAndEmptyInputs() {
        Test.startTest();
        // These should simply return without throwing NullPointerExceptions
        AttendanceSharingService.handleDailyLogSharing(null);
        AttendanceSharingService.handleDailyLogSharing(new Set<Id>());
        
        AttendanceSharingService.handleVisitSharing(null);
        AttendanceSharingService.handleVisitSharing(new Set<Id>());
        Test.stopTest();
        
        // If it reaches here without exceptions, the test passes.
        System.assert(true, 'Methods successfully handled null and empty sets safely.');
    }
}