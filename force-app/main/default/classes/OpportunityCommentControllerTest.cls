@IsTest
private class OpportunityCommentControllerTest {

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
    static void testSaveComment_FirstComment() {

        Opportunity opp = [
            SELECT Id, Comments__c
            FROM Opportunity
            LIMIT 1
        ];

        Test.startTest();

        OpportunityCommentController.saveComment(
            opp.Id,
            'First Test Comment'
        );

        Test.stopTest();

        Opportunity updatedOpp = [
            SELECT Comments__c
            FROM Opportunity
            WHERE Id = :opp.Id
        ];

        System.assertNotEquals(
            null,
            updatedOpp.Comments__c
        );

        System.assert(
            updatedOpp.Comments__c.contains('First Test Comment'),
            'Comment should be added'
        );
    }

    @IsTest
    static void testSaveComment_AppendComment() {

        Opportunity opp = [
            SELECT Id
            FROM Opportunity
            LIMIT 1
        ];

        opp.Comments__c = 'Existing Comment';
        update opp;

        Test.startTest();

        OpportunityCommentController.saveComment(
            opp.Id,
            'Second Comment'
        );

        Test.stopTest();

        Opportunity updatedOpp = [
            SELECT Comments__c
            FROM Opportunity
            WHERE Id = :opp.Id
        ];

        System.assert(
            updatedOpp.Comments__c.contains('Existing Comment'),
            'Original comment should remain'
        );

        System.assert(
            updatedOpp.Comments__c.contains('Second Comment'),
            'New comment should be appended'
        );

        System.assert(
            updatedOpp.Comments__c.contains('\n'),
            'Comments should be separated by a newline'
        );
    }
}