@IsTest
private class opportunityBoqTechDocumentControllerTest {

    @IsTest
    static void testUpdateDocumentType() {

        ContentVersion cv = new ContentVersion(
            Title = 'Test Document',
            PathOnClient = 'TestDocument.pdf',
            VersionData = Blob.valueOf('Test Content')
        );
        insert cv;

        cv = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
        ];

        Test.startTest();

        opportunityBoqTechDocumentController.updateDocumentType(
            cv.Id,
            'BOQ'
        );

        Test.stopTest();

        ContentVersion updatedCv = [
            SELECT Id, Document_Type__c
            FROM ContentVersion
            WHERE Id = :cv.Id
        ];

        System.assertEquals(
            'BOQ',
            updatedCv.Document_Type__c
        );
    }

    @IsTest
    static void testDeleteFiles() {

        ContentVersion cv = new ContentVersion(
            Title = 'Delete Test Document',
            PathOnClient = 'DeleteTest.pdf',
            VersionData = Blob.valueOf('Delete Content')
        );
        insert cv;

        cv = [
            SELECT Id, ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
        ];

        Test.startTest();

        opportunityBoqTechDocumentController.deleteFiles(
            new List<Id>{ cv.ContentDocumentId }
        );

        Test.stopTest();

        Integer countDocs = [
            SELECT COUNT()
            FROM ContentDocument
            WHERE Id = :cv.ContentDocumentId
        ];

        System.assertEquals(0, countDocs);
    }
    
    @IsTest
static void testUpdateOpportunityFlag() {

    Opportunity opp = new Opportunity(
        Name = 'Test Opportunity',
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(30)
    );
    insert opp;

    Test.startTest();

    opportunityBoqTechDocumentController.updateOpportunityFlag(
        opp.Id
    );

    Test.stopTest();

    Opportunity updatedOpp = [
        SELECT Checking_of_BOQ_Tech_Specification__c
        FROM Opportunity
        WHERE Id = :opp.Id
    ];

    System.assertEquals(
        true,
        updatedOpp.Checking_of_BOQ_Tech_Specification__c
    );
}
}