@IsTest
private class OpportunityPOUploadControllerTest {

    @TestSetup
    static void setupData() {

        Profile p = [
            SELECT Id
            FROM Profile
            WHERE Name = 'Standard User'
            LIMIT 1
        ];

        User costingUser = new User(
            Alias = 'costusr',
            Email = 'costing@test.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Costing',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            UserName = 'costing' + System.currentTimeMillis() + '@test.com'
        );
        insert costingUser;

        Account acc = new Account(
            Name = 'Test Account'
        );
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
            AccountId = acc.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            Costing_Member__c = costingUser.Id
        );
        insert opp;
    }

    @IsTest
    static void testUpdateOpportunityAfterUpload_Success() {

        Opportunity opp = [
            SELECT Id
            FROM Opportunity
            LIMIT 1
        ];

        Test.startTest();

        String result =OpportunityPOUploadController.updateOpportunityAfterUpload(
                    opp.Id
                );

        Test.stopTest();

        System.assertEquals(
            'Success',
            result
        );

        Opportunity updatedOpp = [
            SELECT StageName,
                   Win_Percentage__c,
                   Negotiation_Sub_Stage__c
            FROM Opportunity
            WHERE Id = :opp.Id
        ];

        System.assertEquals(
            'Order Request',
            updatedOpp.StageName
        );

        System.assertEquals(
            99,
            updatedOpp.Win_Percentage__c
        );

        System.assertEquals(
            'PO upload',
            updatedOpp.Negotiation_Sub_Stage__c
        );
    }



    @IsTest
    static void testDeleteUploadedFile() {

        ContentVersion cv = new ContentVersion(
            Title = 'PO File',
            PathOnClient = 'POFile.pdf',
            VersionData = Blob.valueOf('Test Data')
        );
        insert cv;

        cv = [
            SELECT Id,
                   ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
        ];

        Test.startTest();

        OpportunityPOUploadController.deleteUploadedFile(
                cv.ContentDocumentId
            );

        Test.stopTest();

        Integer countDoc = [
            SELECT COUNT()
            FROM ContentDocument
            WHERE Id = :cv.ContentDocumentId
        ];

        System.assertEquals(
            0,
            countDoc
        );
    }

    @IsTest
    static void testDeleteUploadedFile_Null() {

        Test.startTest();

        OpportunityPOUploadController.deleteUploadedFile(
                null
            );

        Test.stopTest();

        System.assert(true);
    }

    @IsTest
    static void testUpdateOpportunityAfterUpload_NoCostingMember() {

        Account acc = new Account(
            Name = 'Account Without Costing'
        );
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'Opp Without Costing',
            AccountId = acc.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert opp;

        Test.startTest();

        String result =
            OpportunityPOUploadController.updateOpportunityAfterUpload(
                    opp.Id
                );

        Test.stopTest();

        System.assertEquals(
            'Success',
            result
        );
    }
}