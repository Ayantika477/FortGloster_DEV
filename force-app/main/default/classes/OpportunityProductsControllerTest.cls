@isTest
private class OpportunityProductsControllerTest {

    @TestSetup
    static void setup() {
        Product2 p = new Product2(Name = 'Test Product', ProductCode = 'TP-001', IsActive = true);
        insert p;

        Id stdPbId = Test.getStandardPricebookId();
        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = stdPbId, Product2Id = p.Id,
            UnitPrice = 100, IsActive = true);
        insert pbe;

        Opportunity opp = new Opportunity(
            Name = 'Test Opp', StageName = 'Prospecting',
            CloseDate = Date.today().addDays(10), Pricebook2Id = stdPbId);
        insert opp;

        insert new OpportunityLineItem(
            OpportunityId = opp.Id, PricebookEntryId = pbe.Id,
            Quantity = 24, UnitPrice = 100,
            Description = 'Test', ServiceDate = Date.today());

        insert new Quote(Name = 'Test Quote', OpportunityId = opp.Id, Pricebook2Id = stdPbId);
    }

    @isTest
    static void testGetLineItems() {
        Opportunity opp = [SELECT Id FROM Opportunity LIMIT 1];

        Test.startTest();
        List<OpportunityProductsController.LineItemWrapper> rows =
            OpportunityProductsController.getLineItems(opp.Id);
        Test.stopTest();

        System.assertEquals(1, rows.size());
        System.assertEquals('Test Product', rows[0].productName);
        System.assertEquals('Test Opp', rows[0].opportunityName);
        System.assertEquals('TP-001', rows[0].productCode);
        System.assertEquals(100, rows[0].salesPrice);
    }

    @isTest
    static void testGetQuoteLineItems() {
        Quote q = [SELECT Id FROM Quote LIMIT 1];
        PricebookEntry pbe = [SELECT Id FROM PricebookEntry LIMIT 1];

        // Before sync: no QuoteLineItem exists, so nothing should show
        System.assertEquals(0, OpportunityProductsController.getQuoteLineItems(q.Id).size());

        // After sync: a QuoteLineItem exists
        insert new QuoteLineItem(
            QuoteId = q.Id, PricebookEntryId = pbe.Id,
            Quantity = 2, UnitPrice = 100);

        Test.startTest();
        List<OpportunityProductsController.LineItemWrapper> rows =
            OpportunityProductsController.getQuoteLineItems(q.Id);
        Test.stopTest();

        System.assertEquals(1, rows.size());
        System.assertEquals('Test Quote', rows[0].quoteName);
        System.assertEquals('Test Product', rows[0].productName);
        System.assertEquals(200, rows[0].totalPrice);
    }

    @isTest
    static void testQuoteWithoutLineItems() {
        Opportunity opp = [SELECT Id, Pricebook2Id FROM Opportunity LIMIT 1];
        Quote emptyQuote = new Quote(
            Name = 'Empty Quote', OpportunityId = opp.Id, Pricebook2Id = opp.Pricebook2Id);
        insert emptyQuote;

        List<OpportunityProductsController.LineItemWrapper> rows =
            OpportunityProductsController.getQuoteLineItems(emptyQuote.Id);

        System.assertEquals(0, rows.size());
    }

    @isTest
    static void testOpportunityWithoutLineItems() {
        Opportunity opp2 = new Opportunity(
            Name = 'Empty Opp', StageName = 'Prospecting',
            CloseDate = Date.today().addDays(10));
        insert opp2;

        List<OpportunityProductsController.LineItemWrapper> rows =
            OpportunityProductsController.getLineItems(opp2.Id);

        System.assertEquals(0, rows.size());
    }
}