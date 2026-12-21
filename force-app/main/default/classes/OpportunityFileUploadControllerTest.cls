@IsTest
private class OpportunityFileUploadControllerTest {

    @TestSetup
    static void setupData() {

        Account acc = new Account(
            Name = 'Test Account'
        );
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
            AccountId = acc.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert opp;
    }

    @IsTest
    static void testCreateInvoiceAndLinkFiles() {

        Opportunity opp = [
            SELECT Id
            FROM Opportunity
            LIMIT 1
        ];

        // Create test file
        ContentVersion cv = new ContentVersion(
            Title = 'InvoiceFile',
            PathOnClient = 'InvoiceFile.pdf',
            VersionData = Blob.valueOf('Test File Content')
        );
        insert cv;

        cv = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
        ];

        Test.startTest();

        Id invoiceId =
            OpportunityFileUploadController.createInvoiceAndLinkFiles(
                opp.Id,
                new List<Id>{ cv.ContentDocumentId }
            );

        Test.stopTest();

        // Verify Invoice created
        Invoice__c inv = [
            SELECT Id, Opportunity__c
            FROM Invoice__c
            WHERE Id = :invoiceId
        ];

        System.assertNotEquals(null, inv);
        System.assertEquals(
            opp.Id,
            inv.Opportunity__c
        );

        // Verify file linked to invoice
        List<ContentDocumentLink> links = [
            SELECT Id,
                   ContentDocumentId,
                   LinkedEntityId
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :invoiceId
        ];

        System.assertEquals(
            1,
            links.size()
        );

        System.assertEquals(
            cv.ContentDocumentId,
            links[0].ContentDocumentId
        );
    }

    @IsTest
    static void testCreateInvoiceWithoutFiles() {

        Opportunity opp = [
            SELECT Id
            FROM Opportunity
            LIMIT 1
        ];

        Test.startTest();

        Id invoiceId =
            OpportunityFileUploadController.createInvoiceAndLinkFiles(
                opp.Id,
                new List<Id>()
            );

        Test.stopTest();

        Invoice__c inv = [
            SELECT Id
            FROM Invoice__c
            WHERE Id = :invoiceId
        ];

        System.assertNotEquals(
            null,
            inv.Id
        );

        Integer linkCount = [
            SELECT COUNT()
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :invoiceId
        ];

        System.assertEquals(
            0,
            linkCount
        );
    }
}