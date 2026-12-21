@IsTest
public class opportunityPOandMTOcontrollerTest {

    @TestSetup
    static void setupData() {

        Account acc = new Account(
            Name = 'Test Account'
        );
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(10),
            AccountId = acc.Id
        );
        insert opp;

        // PO Record (kept to verify it is correctly excluded)
        Po_and_MTO_files__c poRecord =
            new Po_and_MTO_files__c(
                Opportunity__c = opp.Id,
                Uploaded_from__c = 'PO Upload'
            );
        insert poRecord;

        // MTO Record
        Po_and_MTO_files__c mtoRecord =
            new Po_and_MTO_files__c(
                Opportunity__c = opp.Id,
                Uploaded_from__c =
                    'MTO Upload - Description & Weight'
            );
        insert mtoRecord;

        /*
         * PO File
         */
        ContentVersion poVersion =
            new ContentVersion(
                Title = 'PO_File',
                PathOnClient = 'PO_File.pdf',
                VersionData =
                    Blob.valueOf('PO Test File')
            );
        insert poVersion;

        poVersion = [
            SELECT Id,
                   ContentDocumentId
            FROM ContentVersion
            WHERE Id = :poVersion.Id
            LIMIT 1
        ];

        ContentDocumentLink poLink =
            new ContentDocumentLink(
                ContentDocumentId =
                    poVersion.ContentDocumentId,
                LinkedEntityId = poRecord.Id,
                ShareType = 'V',
                Visibility = 'AllUsers'
            );
        insert poLink;

        /*
         * MTO File
         */
        ContentVersion mtoVersion =
            new ContentVersion(
                Title = 'MTO_File',
                PathOnClient = 'MTO_File.pdf',
                VersionData =
                    Blob.valueOf('MTO Test File')
            );
        insert mtoVersion;

        mtoVersion = [
            SELECT Id,
                   ContentDocumentId
            FROM ContentVersion
            WHERE Id = :mtoVersion.Id
            LIMIT 1
        ];

        ContentDocumentLink mtoLink =
            new ContentDocumentLink(
                ContentDocumentId =
                    mtoVersion.ContentDocumentId,
                LinkedEntityId = mtoRecord.Id,
                ShareType = 'V',
                Visibility = 'AllUsers'
            );
        insert mtoLink;
    }

    /*
     * Success Test
     */
    @IsTest
    static void testGetOpportunityFiles() {

        Opportunity opp = [
            SELECT Id
            FROM Opportunity
            LIMIT 1
        ];

        Test.startTest();

        OpportunityPOandMTOFileViewerController.FileResponseWrapper response =
            OpportunityPOandMTOFileViewerController.getOpportunityFiles(
                opp.Id
            );

        Test.stopTest();

        System.assertNotEquals(
            null,
            response
        );

        // MTO Assertions - only MTO file should be returned
        System.assertEquals(
            1,
            response.mtoFiles.size()
        );

        System.assertEquals(
            'MTO_File',
            response.mtoFiles[0].fileName
        );

        System.assertNotEquals(
            null,
            response.mtoFiles[0].contentDocumentId
        );
    }

    /*
     * Null Opportunity Id
     */
    @IsTest
    static void testGetOpportunityFiles_NullId() {

        Test.startTest();

        OpportunityPOandMTOFileViewerController.FileResponseWrapper response =
            OpportunityPOandMTOFileViewerController.getOpportunityFiles(
                null
            );

        Test.stopTest();

        System.assertEquals(
            0,
            response.mtoFiles.size()
        );
    }

    /*
     * No Records Test
     */
    @IsTest
    static void testGetOpportunityFiles_NoRecords() {

        Account acc = new Account(
            Name = 'New Account'
        );
        insert acc;

        Opportunity opp =
            new Opportunity(
                Name = 'No File Opportunity',
                StageName = 'Prospecting',
                CloseDate =
                    Date.today().addDays(5),
                AccountId = acc.Id
            );
        insert opp;

        Test.startTest();

        OpportunityPOandMTOFileViewerController.FileResponseWrapper response =
            OpportunityPOandMTOFileViewerController.getOpportunityFiles(
                opp.Id
            );

        Test.stopTest();

        System.assertEquals(
            0,
            response.mtoFiles.size()
        );
    }
}