@isTest
public class QuoteSPAEmailControllerTest {

    @testSetup
    static void createTestData() {

        Id standardPricebookId = Test.getStandardPricebookId();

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

        Quote qt = new Quote(
            Name = 'Test Quote',
            OpportunityId = opp.Id,
            Pricebook2Id = standardPricebookId,
            Status = 'Draft'
        );
        insert qt;
    }

    // =====================================================
    // TEST sendQuoteEmail() - Success
    // =====================================================

    @isTest
    static void testSendQuoteEmail() {

        Opportunity opp = [
            SELECT Id
            FROM Opportunity
            LIMIT 1
        ];

        Boolean exceptionThrown = false;

        Test.startTest();

        try {

            QuoteSPAEmailController.sendQuoteEmail(
                opp.Id,
                'testuser@example.com',
                'ccuser@example.com',
                'Test Subject',
                '<h1>Test Email Body</h1>'
            );

        } catch (Exception e) {

            exceptionThrown = true;
        }

        Test.stopTest();

        // Email sent successfully = no exception thrown
        System.assertEquals(
            false,
            exceptionThrown,
            'No exception should be thrown for valid send.'
        );
    }

    // =====================================================
    // TEST sendQuoteEmail() - With blank CC (covers
    // the isNotBlank(ccAddresses) = false branch)
    // =====================================================

    @isTest
    static void testSendQuoteEmail_NoCC() {

        Opportunity opp = [
            SELECT Id
            FROM Opportunity
            LIMIT 1
        ];

        Boolean exceptionThrown = false;

        Test.startTest();

        try {

            QuoteSPAEmailController.sendQuoteEmail(
                opp.Id,
                'testuser@example.com',
                '',          // blank CC — covers the else branch
                'Test Subject No CC',
                '<p>Body without CC</p>'
            );

        } catch (Exception e) {

            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(
            false,
            exceptionThrown,
            'No exception should be thrown when CC is blank.'
        );
    }

    // =====================================================
    // TEST sendQuoteEmail() - Multiple TO + CC addresses
    // (covers the comma-split / trim loop branches)
    // =====================================================

    @isTest
    static void testSendQuoteEmail_MultipleAddresses() {

        Opportunity opp = [
            SELECT Id
            FROM Opportunity
            LIMIT 1
        ];

        Boolean exceptionThrown = false;

        Test.startTest();

        try {

            QuoteSPAEmailController.sendQuoteEmail(
                opp.Id,
                'user1@example.com , user2@example.com',
                'cc1@example.com , cc2@example.com',
                'Multi Address Subject',
                '<p>Multi address body</p>'
            );

        } catch (Exception e) {

            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(
            false,
            exceptionThrown,
            'No exception should be thrown for multiple addresses.'
        );
    }

    // =====================================================
    // TEST sendQuoteEmail() - No Quote → AuraHandledException
    // =====================================================

    @isTest
    static void testSendQuoteEmail_NoQuote() {

        Account acc = new Account(
            Name = 'No Quote Account'
        );
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'No Quote Opportunity',
            StageName = 'Prospecting',
            CloseDate = Date.today(),
            AccountId = acc.Id
        );
        insert opp;

        Boolean exceptionThrown = false;
        String errorMessage = '';

        Test.startTest();

        try {

            QuoteSPAEmailController.sendQuoteEmail(
                opp.Id,
                'test@example.com',
                '',
                'Subject',
                'Body'
            );

        } catch (AuraHandledException e) {

            exceptionThrown = true;

            // AuraHandledException wraps the message
            // — getMessage() returns the system label;
            // use getLocalizedMessage() for the actual text
            errorMessage = e.getMessage();
        }

        Test.stopTest();

        System.assertEquals(
            true,
            exceptionThrown,
            'AuraHandledException should be thrown when no Quote exists.'
        );
    }

    // =====================================================
    // TEST getQuoteEmailDefaults() - Success
    // =====================================================

    @isTest
    static void testGetQuoteEmailDefaults() {

        Opportunity opp = [
            SELECT Id
            FROM Opportunity
            LIMIT 1
        ];

        Test.startTest();

        Map<String, String> result =
            QuoteSPAEmailController.getQuoteEmailDefaults(
                opp.Id
            );

        Test.stopTest();

        System.assertNotEquals(
            null,
            result,
            'Result map should not be null.'
        );

        System.assert(
            result.containsKey('subject'),
            'Result should contain subject key.'
        );

        System.assert(
            result.containsKey('ownerEmail'),
            'Result should contain ownerEmail key.'
        );

        System.assert(
            result.containsKey('accountName'),
            'Result should contain accountName key.'
        );

        System.assert(
            result.containsKey('quoteNumber'),
            'Result should contain quoteNumber key.'
        );

        System.assert(
            result.containsKey('oppName'),
            'Result should contain oppName key.'
        );

        // Verify values are populated (not blank)
        System.assert(
            String.isNotBlank(result.get('subject')),
            'Subject should not be blank.'
        );

        System.assert(
            String.isNotBlank(result.get('accountName')),
            'Account name should not be blank.'
        );

        System.assert(
            String.isNotBlank(result.get('quoteNumber')),
            'Quote number should not be blank.'
        );

        System.assert(
            String.isNotBlank(result.get('oppName')),
            'Opportunity name should not be blank.'
        );
    }

    // =====================================================
    // TEST getQuoteEmailDefaults() - No Quote → AuraHandledException
    // =====================================================

    @isTest
    static void testGetQuoteEmailDefaults_NoQuote() {

        Account acc = new Account(
            Name = 'Another Account'
        );
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'Another Opportunity',
            StageName = 'Qualification',
            CloseDate = Date.today(),
            AccountId = acc.Id
        );
        insert opp;

        Boolean exceptionThrown = false;

        Test.startTest();

        try {

            QuoteSPAEmailController.getQuoteEmailDefaults(
                opp.Id
            );

        } catch (AuraHandledException e) {

            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(
            true,
            exceptionThrown,
            'AuraHandledException should be thrown when no Quote exists.'
        );
    }
}