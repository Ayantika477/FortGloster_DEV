@isTest
public class BOMLeadConverterTest {

    private static Lead createTestLead() {
        Lead ld = new Lead(
            LastName = 'Test Lead',
            Project_Name__c = 'Test Project',
            Company = 'Test Company',
            Status = 'New',
            Lead_Path__c = 'Enquiry'
        );

        insert ld;
        return ld;
    }

    private static Id createTestDocument() {
        ContentVersion cv = new ContentVersion(
            Title = 'Test File',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('Dummy file content'),
            IsMajorVersion = true
        );
        insert cv;

        return [
            SELECT ContentDocumentId
            FROM ContentVersion
            WHERE Id = :cv.Id
            LIMIT 1
        ].ContentDocumentId;
    }

    @isTest
    static void testUpdateLeadAndLinkFiles_Success() {
        Lead testLead = createTestLead();
        Id docId = createTestDocument();

        Test.startTest();
        BOMLeadConverter.updateLeadAndLinkFiles(
            testLead.Id,
            new List<Id>{ docId }
        );
        Test.stopTest();

        Lead updatedLead = [
            SELECT Id, Lead_Path__c
            FROM Lead
            WHERE Id = :testLead.Id
        ];

        System.assertEquals(
            'Converted',
            updatedLead.Lead_Path__c,
            'Lead path should be updated to Converted'
        );

        List<ContentDocumentLink> links = [
            SELECT Id, ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :testLead.Id
        ];

        System.assertEquals(
            1,
            links.size(),
            'One file should be linked'
        );

        System.assertEquals(docId, links[0].ContentDocumentId);
        System.assertEquals(testLead.Id, links[0].LinkedEntityId);
    }

    @isTest
    static void testUpdateLeadWithoutFiles() {
        Lead testLead = createTestLead();

        Test.startTest();
        BOMLeadConverter.updateLeadAndLinkFiles(
            testLead.Id,
            new List<Id>()
        );
        Test.stopTest();

        Lead updatedLead = [
            SELECT Lead_Path__c
            FROM Lead
            WHERE Id = :testLead.Id
        ];

        System.assertEquals(
            'Converted',
            updatedLead.Lead_Path__c,
            'Lead path should update even without files'
        );

        List<ContentDocumentLink> links = [
            SELECT Id
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :testLead.Id
        ];

        System.assertEquals(
            0,
            links.size(),
            'No files should be linked'
        );
    }

    @isTest
    static void testUpdateLeadWithNullFiles() {
        Lead testLead = createTestLead();

        Test.startTest();
        BOMLeadConverter.updateLeadAndLinkFiles(
            testLead.Id,
            null
        );
        Test.stopTest();

        Lead updatedLead = [
            SELECT Lead_Path__c
            FROM Lead
            WHERE Id = :testLead.Id
        ];

        System.assertEquals(
            'Converted',
            updatedLead.Lead_Path__c,
            'Lead path should update when files are null'
        );
    }

    @isTest
    static void testExceptionScenario_InvalidLeadId() {
        Test.startTest();

        try {
            BOMLeadConverter.updateLeadAndLinkFiles(null, null);
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assertNotEquals(
                null,
                e.getMessage(),
                'Exception message should exist'
            );
        }

        Test.stopTest();
    }
}