@isTest
public class SendToManagerServiceTest {

    @testSetup
    static void setupData() {
        // 1. Get a standard profile to assign to our test users
        Profile p = [SELECT Id FROM Profile WHERE Name='Standard User' LIMIT 1];
        
        // 2. Create a Manager User
        User managerUser = new User(
            Alias = 'mgruser',
            Email = 'manager@testorg.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'ManagerTest',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'manageruser' + DateTime.now().getTime() + '@testorg.com'
        );
        insert managerUser;
        
        // 3. Create a Current User and assign the Manager
        User currentUser = new User(
            Alias = 'stduser',
            Email = 'standarduser@testorg.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'standarduser' + DateTime.now().getTime() + '@testorg.com',
            ManagerId = managerUser.Id
        );
        insert currentUser;
        
        // 4. Create an Opportunity and an attached file as the Current User
        System.runAs(currentUser) {
            Opportunity opp = new Opportunity(
                Name = 'Test Opp with File',
                StageName = 'Prospecting',
                CloseDate = Date.today().addDays(30)
            );
            insert opp;
            
            // Create a File (ContentVersion)
            ContentVersion cv = new ContentVersion(
                Title = 'Test BOM File',
                PathOnClient = 'Test_BOM.pdf',
                VersionData = Blob.valueOf('Test Content Data'),
                IsMajorVersion = true
            );
            insert cv;
            
            // Link the File to the Opportunity (ContentDocumentLink)
            Id conDocId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id].ContentDocumentId;
            ContentDocumentLink cdl = new ContentDocumentLink(
                LinkedEntityId = opp.Id,
                ContentDocumentId = conDocId,
                ShareType = 'V'
            );
            insert cdl;
        }
    }

    @isTest
    static void testSendToManager_Success() {
        // Fetch test data
        User currentUser = [SELECT Id FROM User WHERE Alias = 'stduser' LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Test Opp with File' LIMIT 1];
        
        System.runAs(currentUser) {
            Test.startTest();
            // Execute Main Method
            SendToManagerService.sendToManager(opp.Id);
            
            // Capture email limits to verify sending
            Integer emailInvocations = Limits.getEmailInvocations();
            Test.stopTest();
            
            // Assertions for Opportunity Updates
            Opportunity updatedOpp = [SELECT Sent_To_Manager__c, Sent_By__c, Manager__c, BOM_Owner__c, Status__c FROM Opportunity WHERE Id = :opp.Id];
            System.assertEquals(true, updatedOpp.Sent_To_Manager__c, 'Sent_To_Manager__c should be true.');
            System.assertEquals('Pending', updatedOpp.Status__c, 'Status__c should be set to Pending.');
            System.assertEquals(null, updatedOpp.BOM_Owner__c, 'BOM_Owner__c should be null.');
            System.assertEquals(currentUser.Id, updatedOpp.Sent_By__c, 'Sent_By__c should track the current user.');
            
            // Verify Email was Sent
            System.assertEquals(1, emailInvocations, 'One email should have been dispatched.');
        }
    }

    @isTest
    static void testSendToManager_MissingOppId() {
        User currentUser = [SELECT Id FROM User WHERE Alias = 'stduser' LIMIT 1];
        
        System.runAs(currentUser) {
            Test.startTest();
            try {
                SendToManagerService.sendToManager(null);
                System.assert(false, 'Expected an exception to be thrown due to null Opportunity Id.');
            } catch (AuraHandledException e) {
                // In test contexts, custom AuraHandledException messages are often masked as "Script-thrown exception"
                System.assert(e.getMessage().contains('Script-thrown exception'), 'Expected an AuraHandledException.');
            }
            Test.stopTest();
        }
    }

    @isTest
    static void testSendToManager_NoManager() {
        // Run as the Manager user, because this user has no ManagerId assigned to them
        User managerUser = [SELECT Id FROM User WHERE Alias = 'mgruser' LIMIT 1];
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Test Opp with File' LIMIT 1];
        
        System.runAs(managerUser) {
            Test.startTest();
            try {
                SendToManagerService.sendToManager(opp.Id);
                System.assert(false, 'Expected an exception because the executing user has no Manager.');
            } catch (AuraHandledException e) {
                System.assert(e.getMessage().contains('Script-thrown exception'), 'Expected an AuraHandledException.');
            }
            Test.stopTest();
        }
    }

    @isTest
    static void testSendToManager_NoFileAttached() {
        User currentUser = [SELECT Id FROM User WHERE Alias = 'stduser' LIMIT 1];
        
        System.runAs(currentUser) {
            // Create a new Opportunity without a file attached to test the fallback logic
            Opportunity oppNoFile = new Opportunity(
                Name = 'Test Opp No File',
                StageName = 'Prospecting',
                CloseDate = Date.today().addDays(30)
            );
            insert oppNoFile;
            
            Test.startTest();
            // Execute method. It should successfully bypass the file logic and send the email with "No File Available"
            SendToManagerService.sendToManager(oppNoFile.Id);
            Test.stopTest();
            
            // Verify the code completed without crashing by checking if the Opp updated
            Opportunity updatedOpp = [SELECT Sent_To_Manager__c FROM Opportunity WHERE Id = :oppNoFile.Id];
            System.assertEquals(true, updatedOpp.Sent_To_Manager__c, 'The Opportunity should still update successfully even if no file is attached.');
        }
    }
}