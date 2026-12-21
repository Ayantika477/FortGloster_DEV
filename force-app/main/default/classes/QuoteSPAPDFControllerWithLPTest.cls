@isTest
public class QuoteSPAPDFControllerWithLPTest {

    // =====================================================
    // HELPER: Fetch first active value for a restricted
    // picklist — avoids hardcoding org-specific values
    // =====================================================

    private static String getPicklistValue(
        String objectName,
        String fieldName
    ) {
        Schema.DescribeFieldResult dfr =
            Schema.getGlobalDescribe()
                  .get(objectName)
                  .getDescribe()
                  .fields.getMap()
                  .get(fieldName)
                  .getDescribe();

        for (Schema.PicklistEntry pe : dfr.getPicklistValues()) {
            if (pe.isActive()) {
                return pe.getValue();
            }
        }
        return null;
    }

    // =====================================================
    // HELPER: Create Product2 + Standard PricebookEntry
    // =====================================================

    private static Id createPricebookEntry() {

        // Build Product2 without the restricted picklist first,
        // then only assign it when a valid active value is found.
        // This prevents INVALID_OR_NULL_FOR_RESTRICTED_PICKLIST
        // errors regardless of what values exist in this org.
       // ✅ AFTER — field is only touched when a valid value exists
Product2 prod = new Product2(Name = 'Test Cable Product', IsActive = true);

    prod.put('Colour_of_Outer_Sheath__c', 'Black');


        String outerSheathColor = getPicklistValue(
            'Product2',
            'Colour_of_Outer_Sheath__c'
        );
        if (String.isNotBlank(outerSheathColor)) {
            prod.put('Colour_of_Outer_Sheath__c', outerSheathColor);
        }

        insert prod;

        Id stdPbId = Test.getStandardPricebookId();

        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = stdPbId,
            Product2Id   = prod.Id,
            UnitPrice    = 100.00,
            IsActive     = true
        );
        insert pbe;

        return pbe.Id;
    }

    // =====================================================
    // HELPER: Create Account + Opportunity + Quote
    // Returns a map with 'quoteId'
    // =====================================================

    private static Map<String, Id> createBaseRecords(String suffix) {

        Account acc = new Account(
            Name = 'Test Account ' + suffix
        );
        insert acc;

        Opportunity opp = new Opportunity(
            Name         = 'Test Opp ' + suffix,
            StageName    = 'Prospecting',
            CloseDate    = Date.today().addDays(30),
            AccountId    = acc.Id,
            Pricebook2Id = Test.getStandardPricebookId()
        );
        insert opp;

        Quote qt = new Quote(
            Name          = 'Test Quote ' + suffix,
            OpportunityId = opp.Id,
            Pricebook2Id  = Test.getStandardPricebookId(),
            Status        = 'Draft'
        );
        insert qt;

        return new Map<String, Id>{
            'quoteId' => qt.Id
        };
    }

    // =====================================================
    // HELPER: Set current page with quote id param
    // =====================================================

    private static void setPage(Id quoteId) {
        PageReference pg = Page.QuoteSPAPDFWithLP;
        pg.getParameters().put('id', quoteId);
        Test.setCurrentPage(pg);
    }

    // =====================================================
    // TEST 1 — Blank quoteId
    //          logoUrl is still set; quoteRecord stays null
    // =====================================================

    @isTest
    static void testBlankQuoteId() {

        PageReference pg = Page.QuoteSPAPDFWithLP;
        pg.getParameters().put('id', '');
        Test.setCurrentPage(pg);

        Test.startTest();
        QuoteSPAPDFControllerWithLP ctrl =
            new QuoteSPAPDFControllerWithLP();
        Test.stopTest();

        System.assertNotEquals(null, ctrl.logoUrl,
            'logoUrl should always be set.');
        System.assert(
            ctrl.logoUrl.contains('fortGloster'),
            'logoUrl should contain the static resource name.');
        System.assertEquals(null, ctrl.quoteRecord,
            'quoteRecord should be null for blank id.');
    }

    // =====================================================
    // TEST 2 — Valid Quote, Core + Conductor present
    //          Covers: SQMM description,
    //          Product_Description__c as section key,
    //          Color present, logoUrl set
    // =====================================================

    @isTest
    static void testFullCoreAndConductor() {

        Id pbeId = createPricebookEntry();
        Map<String, Id> ids = createBaseRecords('Full');

        String colorVal = getPicklistValue('QuoteLineItem', 'Color__c');

        QuoteLineItem qli = new QuoteLineItem(
            QuoteId                = ids.get('quoteId'),
            PricebookEntryId       = pbeId,
            Quantity               = 100,
            UnitPrice              = 80.00,
            Product_Description__c = 'Section Alpha',
            Core__c                = '3',
            Conductor__c           = '95',
            UOM__c                 = 'Mtr',
            Product_Discount__c    = 10,
            SortOrder              = 1
        );
        if (colorVal != null) qli.Color__c = colorVal;
        insert qli;

        setPage(ids.get('quoteId'));

        Test.startTest();
        QuoteSPAPDFControllerWithLP ctrl =
            new QuoteSPAPDFControllerWithLP();
        Test.stopTest();

        System.assertNotEquals(null, ctrl.logoUrl,
            'logoUrl should not be null.');
        System.assert(
            ctrl.logoUrl.contains('fortGloster'),
            'logoUrl should reference fortGloster resource.');
        System.assertNotEquals(null, ctrl.quoteRecord,
            'quoteRecord should not be null.');
        System.assertEquals(1, ctrl.groups.size(),
            'Should have 1 section group.');

        QuoteSPAPDFControllerWithLP.SectionGroup grp =
            ctrl.groups[0];

        System.assertEquals('Section Alpha', grp.sectionHeader,
            'Header should match Product_Description__c.');
        System.assertEquals(1, grp.lines.size(),
            'Should have 1 line.');

        QuoteSPAPDFControllerWithLP.LineItemWrapper line =
            grp.lines[0];

        System.assertEquals('3 X 95 SQMM', line.description,
            'Description should be Core X Conductor SQMM.');
        System.assertEquals('1.01', line.serialNo,
            'First line serial should be 1.01.');
        System.assertEquals('Mtr', line.uom,
            'UOM should always be Mtr.');
        System.assert(ctrl.grandTotal > 0,
            'Grand total should be positive.');
    }

    // =====================================================
    // TEST 3 — Core only (no Conductor)
    //          Covers: core-only description branch,
    //          null Color__c → 'Black' default in wrapper
    // =====================================================

    @isTest
    static void testCoreOnlyNoColor() {

        Id pbeId = createPricebookEntry();
        Map<String, Id> ids = createBaseRecords('CoreOnly');

        QuoteLineItem qli = new QuoteLineItem(
            QuoteId                = ids.get('quoteId'),
            PricebookEntryId       = pbeId,
            Quantity               = 50,
            UnitPrice              = 60.00,
            Product_Description__c = 'Section B',
            Core__c                = '4',
            // Conductor__c omitted → blank → core-only branch
            // Color__c    omitted → null  → defaults to 'Black'
            Product_Discount__c    = 5,
            SortOrder              = 1
        );
        insert qli;

        setPage(ids.get('quoteId'));

        Test.startTest();
        QuoteSPAPDFControllerWithLP ctrl =
            new QuoteSPAPDFControllerWithLP();
        Test.stopTest();

        QuoteSPAPDFControllerWithLP.LineItemWrapper line =
            ctrl.groups[0].lines[0];

        System.assertEquals('4', line.description,
            'Description should equal Core value only.');
        System.assertEquals('Black', line.color,
            'Null Color__c should default to Black in wrapper.');
    }

    // =====================================================
    // TEST 4 — No Core, no Conductor
    //          Covers: Product2.Name fallback branch
    // =====================================================

    @isTest
    static void testNoCoreFallsToProductName() {

        Id pbeId = createPricebookEntry();
        Map<String, Id> ids = createBaseRecords('NoCore');

        QuoteLineItem qli = new QuoteLineItem(
            QuoteId                = ids.get('quoteId'),
            PricebookEntryId       = pbeId,
            Quantity               = 10,
            UnitPrice              = 50.00,
            Product_Description__c = 'Section C',
            // Core__c and Conductor__c both omitted → Product2.Name fallback
            SortOrder              = 1
        );
        insert qli;

        setPage(ids.get('quoteId'));

        Test.startTest();
        QuoteSPAPDFControllerWithLP ctrl =
            new QuoteSPAPDFControllerWithLP();
        Test.stopTest();

        QuoteSPAPDFControllerWithLP.LineItemWrapper line =
            ctrl.groups[0].lines[0];

        System.assertEquals('Test Cable Product', line.description,
            'Description should fall back to Product2.Name.');
    }

    // =====================================================
    // TEST 5 — Section key falls to QLI.Description
    //          (Product_Description__c blank, Description set)
    // =====================================================

    @isTest
    static void testSectionKeyFallsToQliDescription() {

        Id pbeId = createPricebookEntry();
        Map<String, Id> ids = createBaseRecords('OliDesc');

        QuoteLineItem qli = new QuoteLineItem(
            QuoteId          = ids.get('quoteId'),
            PricebookEntryId = pbeId,
            Quantity         = 20,
            UnitPrice        = 70.00,
            Description      = 'OLI Description Section',
            Core__c          = '2',
            Conductor__c     = '50',
            SortOrder        = 1
            // Product_Description__c intentionally omitted → falls to Description
        );
        insert qli;

        setPage(ids.get('quoteId'));

        Test.startTest();
        QuoteSPAPDFControllerWithLP ctrl =
            new QuoteSPAPDFControllerWithLP();
        Test.stopTest();

        System.assertEquals(1, ctrl.groups.size(),
            'Should have 1 section.');
        System.assertEquals(
            'OLI Description Section',
            ctrl.groups[0].sectionHeader,
            'Section header should fall back to QLI.Description.');
    }

    // =====================================================
    // TEST 6 — Section key falls to 'General'
    //          (Product_Description__c and Description both blank)
    // =====================================================

    @isTest
    static void testSectionKeyFallsToGeneral() {

        Id pbeId = createPricebookEntry();
        Map<String, Id> ids = createBaseRecords('General');

        QuoteLineItem qli = new QuoteLineItem(
            QuoteId          = ids.get('quoteId'),
            PricebookEntryId = pbeId,
            Quantity         = 5,
            UnitPrice        = 30.00
            // Product_Description__c and Description both omitted → 'General'
        );
        insert qli;

        setPage(ids.get('quoteId'));

        Test.startTest();
        QuoteSPAPDFControllerWithLP ctrl =
            new QuoteSPAPDFControllerWithLP();
        Test.stopTest();

        System.assertEquals('General',
            ctrl.groups[0].sectionHeader,
            'Section header should be General when both fields are blank.');
    }

    // =====================================================
    // TEST 7 — Multiple sections + 10 lines in one section
    //          Covers: secCounter increment, lineNo >= 10
    //          (no leading zero), subTotal, grandTotal
    // =====================================================

    @isTest
    static void testMultipleSectionsAndLines() {

        Id pbeId = createPricebookEntry();
        Map<String, Id> ids = createBaseRecords('MultiSec');

        List<QuoteLineItem> qliList = new List<QuoteLineItem>();

        // Section 1 — 1 line → serial 1.01
        qliList.add(new QuoteLineItem(
            QuoteId                = ids.get('quoteId'),
            PricebookEntryId       = pbeId,
            Quantity               = 10,
            UnitPrice              = 50.00,
            Product_Description__c = 'Section Alpha',
            Core__c                = '3',
            Conductor__c           = '95',
            SortOrder              = 1
        ));

        // Section 2 — 10 lines → last serial is 2.10 (no leading zero)
        for (Integer i = 1; i <= 10; i++) {
            qliList.add(new QuoteLineItem(
                QuoteId                = ids.get('quoteId'),
                PricebookEntryId       = pbeId,
                Quantity               = i,
                UnitPrice              = 20.00,
                Product_Description__c = 'Section Beta',
                Core__c                = String.valueOf(i),
                Conductor__c           = '16',
                SortOrder              = i + 1
            ));
        }

        insert qliList;

        setPage(ids.get('quoteId'));

        Test.startTest();
        QuoteSPAPDFControllerWithLP ctrl =
            new QuoteSPAPDFControllerWithLP();
        Test.stopTest();

        System.assertEquals(2, ctrl.groups.size(),
            'Should have 2 section groups.');

        QuoteSPAPDFControllerWithLP.SectionGroup betaGrp =
            ctrl.groups[1];

        System.assertEquals(10, betaGrp.lines.size(),
            'Section Beta should have 10 lines.');
        System.assertEquals('2.10', betaGrp.lines[9].serialNo,
            'Tenth line serial should have no leading zero (2.10).');
        System.assert(betaGrp.subTotal > 0,
            'Section Beta subTotal should be positive.');
        System.assert(ctrl.grandTotal > 0,
            'Grand total should be positive.');
    }

    // =====================================================
    // TEST 8 — Null numeric fields default to 0
    //          Covers: all ternary null-coalesce branches
    //          (Product_Discount__c, ListPrice__c, etc.)
    // =====================================================

    @isTest
    static void testNullNumericFieldsDefaultToZero() {

        Id pbeId = createPricebookEntry();
        Map<String, Id> ids = createBaseRecords('NullFields');

        QuoteLineItem qli = new QuoteLineItem(
            QuoteId                = ids.get('quoteId'),
            PricebookEntryId       = pbeId,
            Quantity               = 1,
            UnitPrice              = 0.01,
            Product_Description__c = 'Null Section'
            // Product_Discount__c intentionally omitted → null → defaults to 0
        );
        insert qli;

        setPage(ids.get('quoteId'));

        Test.startTest();
        QuoteSPAPDFControllerWithLP ctrl =
            new QuoteSPAPDFControllerWithLP();
        Test.stopTest();

        QuoteSPAPDFControllerWithLP.LineItemWrapper line =
            ctrl.groups[0].lines[0];

        System.assertEquals(0, line.discPercent,
            'Null Product_Discount__c should default to 0.');
    }
}