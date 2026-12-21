@isTest
public class QuoteSPAPDFControllerTest {

    // =====================================================
    // HELPER: Standard Pricebook Product Setup
    // Returns PricebookEntry Id
    // =====================================================

    private static Id createProduct() {

        Product2 prod = new Product2(
            Name        = 'Test Cable Product',
            Description = 'Test Product Description',
            IsActive    = true
        );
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
    // =====================================================

    private static Quote createQuote(String label) {

        Account acc = new Account(Name = label + ' Account');
        insert acc;

        Opportunity opp = new Opportunity(
            Name         = label + ' Opp',
            StageName    = 'Prospecting',
            CloseDate    = Date.today().addDays(30),
            AccountId    = acc.Id,
            Pricebook2Id = Test.getStandardPricebookId()
        );
        insert opp;

        Quote qt = new Quote(
            Name          = label + ' Quote',
            OpportunityId = opp.Id,
            Pricebook2Id  = Test.getStandardPricebookId(),
            Status        = 'Draft'
        );
        insert qt;

        return qt;
    }

    // =====================================================
    // TEST 1 — Blank quoteId (early return branch)
    // =====================================================

    @isTest
    static void testBlankQuoteId() {

        PageReference pg = Page.QuoteSPAPDF;
        pg.getParameters().put('id', '');
        Test.setCurrentPage(pg);

        Test.startTest();
        QuoteSPAPDFController ctrl = new QuoteSPAPDFController();
        Test.stopTest();

        System.assertEquals(
            null,
            ctrl.quoteRecord,
            'quoteRecord should be null when id is blank.'
        );
    }

    // =====================================================
    // TEST 2 — Valid Quote, QLIs with full Core+Conductor
    //          (covers: Core X Conductor SQMM branch,
    //           Product_Description__c as section key,
    //           Color present, all numeric fields set)
    // =====================================================

    @isTest
    static void testWithFullCoreAndConductor() {

        Id    pbeId = createProduct();
        Quote qt    = createQuote('Full Core');

        QuoteLineItem qli = new QuoteLineItem(
            QuoteId                = qt.Id,
            PricebookEntryId       = pbeId,
            Quantity               = 100,
            UnitPrice              = 80.00,
            Product_Description__c = 'Section A',
            Core__c                = '3',
            Conductor__c           = '95',
            Color__c               = 'Red',
            UOM__c                 = 'Mtr',
            Product_Discount__c    = 10,
            SortOrder              = 1
        );
        insert qli;

        PageReference pg = Page.QuoteSPAPDF;
        pg.getParameters().put('id', qt.Id);
        Test.setCurrentPage(pg);

        Test.startTest();
        QuoteSPAPDFController ctrl = new QuoteSPAPDFController();
        Test.stopTest();

        System.assertNotEquals(null, ctrl.quoteRecord,
            'quoteRecord should not be null.');
        System.assertNotEquals(null, ctrl.groups,
            'groups should not be null.');
        System.assertEquals(1, ctrl.groups.size(),
            'Should have 1 section group.');

        QuoteSPAPDFController.SectionGroup grp = ctrl.groups[0];

        System.assertEquals('Section A', grp.sectionHeader,
            'Section header should match Product_Description__c.');
        System.assertEquals(1, grp.lines.size(),
            'Should have 1 line item.');

        QuoteSPAPDFController.LineItemWrapper line = grp.lines[0];

        System.assertEquals('3 X 95 SQMM', line.description,
            'Description should be Core X Conductor SQMM.');
        System.assertEquals('1.01', line.serialNo,
            'First line serial should be 1.01.');
        System.assertEquals('Red', line.color,
            'Color should be Red.');
        System.assertEquals('Mtr', line.uom,
            'UOM should always be Mtr.');
        System.assert(ctrl.grandTotal > 0,
            'Grand total should be positive.');
    }

    // =====================================================
    // TEST 3 — QLI with Core only (no Conductor)
    //          (covers: Core-only description branch,
    //           blank color → default 'Black')
    // =====================================================

    @isTest
    static void testWithCoreOnly() {

        Id    pbeId = createProduct();
        Quote qt    = createQuote('Core Only');

        QuoteLineItem qli = new QuoteLineItem(
            QuoteId                = qt.Id,
            PricebookEntryId       = pbeId,
            Quantity               = 50,
            UnitPrice              = 60.00,
            Product_Description__c = 'Section B',
            Core__c                = '4',
            Conductor__c           = '',   // blank — no conductor
            Color__c               = '',   // blank — falls to default
            Product_Discount__c    = 5,
            SortOrder              = 1
        );
        insert qli;

        PageReference pg = Page.QuoteSPAPDF;
        pg.getParameters().put('id', qt.Id);
        Test.setCurrentPage(pg);

        Test.startTest();
        QuoteSPAPDFController ctrl = new QuoteSPAPDFController();
        Test.stopTest();

        QuoteSPAPDFController.LineItemWrapper line =
            ctrl.groups[0].lines[0];

        System.assertEquals('4', line.description,
            'Description should equal Core value only.');
        System.assertEquals('Black', line.color,
            'Blank color should default to Black.');
    }

    // =====================================================
    // TEST 4 — QLI with no Core and no Conductor
    //          (covers: Product2.Name fallback branch)
    // =====================================================

    @isTest
    static void testWithNoCoreFallsToProductName() {

        Id    pbeId = createProduct();
        Quote qt    = createQuote('No Core');

        QuoteLineItem qli = new QuoteLineItem(
            QuoteId                = qt.Id,
            PricebookEntryId       = pbeId,
            Quantity               = 10,
            UnitPrice              = 50.00,
            Product_Description__c = 'Section C',
            Core__c                = '',   // blank
            Conductor__c           = '',   // blank
            SortOrder              = 1
        );
        insert qli;

        PageReference pg = Page.QuoteSPAPDF;
        pg.getParameters().put('id', qt.Id);
        Test.setCurrentPage(pg);

        Test.startTest();
        QuoteSPAPDFController ctrl = new QuoteSPAPDFController();
        Test.stopTest();

        QuoteSPAPDFController.LineItemWrapper line =
            ctrl.groups[0].lines[0];

        System.assertEquals('Test Cable Product', line.description,
            'Description should fall back to Product2.Name.');
    }

    // =====================================================
    // TEST 5 — Section key fallback to QLI.Description
    //          (no Product_Description__c, has Description)
    // =====================================================

    @isTest
    static void testSectionKeyFallsToDescription() {

        Id    pbeId = createProduct();
        Quote qt    = createQuote('Desc Fallback');

        QuoteLineItem qli = new QuoteLineItem(
            QuoteId          = qt.Id,
            PricebookEntryId = pbeId,
            Quantity         = 20,
            UnitPrice        = 70.00,
            // Product_Description__c intentionally omitted (null)
            Description      = 'OLI Description Section',
            Core__c          = '2',
            Conductor__c     = '50',
            SortOrder        = 1
        );
        insert qli;

        PageReference pg = Page.QuoteSPAPDF;
        pg.getParameters().put('id', qt.Id);
        Test.setCurrentPage(pg);

        Test.startTest();
        QuoteSPAPDFController ctrl = new QuoteSPAPDFController();
        Test.stopTest();

        System.assertEquals(1, ctrl.groups.size(),
            'Should have 1 section.');
        System.assertEquals(
            'OLI Description Section',
            ctrl.groups[0].sectionHeader,
            'Section header should fall back to QLI.Description.');
    }

    // =====================================================
    // TEST 6 — Section key fallback to 'General'
    //          (no Product_Description__c, no Description)
    // =====================================================

    @isTest
    static void testSectionKeyFallsToGeneral() {

        Id    pbeId = createProduct();
        Quote qt    = createQuote('General Section');

        QuoteLineItem qli = new QuoteLineItem(
            QuoteId          = qt.Id,
            PricebookEntryId = pbeId,
            Quantity         = 5,
            UnitPrice        = 30.00,
            // Both blank → 'General'
            SortOrder        = 1
        );
        insert qli;

        PageReference pg = Page.QuoteSPAPDF;
        pg.getParameters().put('id', qt.Id);
        Test.setCurrentPage(pg);

        Test.startTest();
        QuoteSPAPDFController ctrl = new QuoteSPAPDFController();
        Test.stopTest();

        System.assertEquals(
            'General',
            ctrl.groups[0].sectionHeader,
            'Section header should be General when both fields blank.');
    }

    // =====================================================
    // TEST 7 — Multiple sections + multiple lines per section
    //          (covers secCounter++, serial ≥ 10 pad branch)
    // =====================================================

    @isTest
    static void testMultipleSectionsAndLines() {

        Id    pbeId = createProduct();
        Quote qt    = createQuote('Multi Section');

        List<QuoteLineItem> qliList = new List<QuoteLineItem>();

        // Section 1 — 1 line
        qliList.add(new QuoteLineItem(
            QuoteId                = qt.Id,
            PricebookEntryId       = pbeId,
            Quantity               = 10,
            UnitPrice              = 50.00,
            Product_Description__c = 'Section Alpha',
            Core__c                = '3',
            Conductor__c           = '95',
            SortOrder              = 1
        ));

        // Section 2 — 10 lines (line 10 → no leading zero)
        for (Integer i = 1; i <= 10; i++) {
            qliList.add(new QuoteLineItem(
                QuoteId                = qt.Id,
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

        PageReference pg = Page.QuoteSPAPDF;
        pg.getParameters().put('id', qt.Id);
        Test.setCurrentPage(pg);

        Test.startTest();
        QuoteSPAPDFController ctrl = new QuoteSPAPDFController();
        Test.stopTest();

        System.assertEquals(2, ctrl.groups.size(),
            'Should have 2 section groups.');

        QuoteSPAPDFController.SectionGroup betaGrp = ctrl.groups[1];

        System.assertEquals(10, betaGrp.lines.size(),
            'Section Beta should have 10 lines.');

        // Line 10 serial should be '2.10' (no leading zero)
        QuoteSPAPDFController.LineItemWrapper tenthLine =
            betaGrp.lines[9];

        System.assertEquals('2.10', tenthLine.serialNo,
            'Tenth line serial should have no leading zero.');
        System.assert(ctrl.grandTotal > 0,
            'Grand total should be positive.');
    }

    // =====================================================
    // TEST 8 — Null numeric fields default to 0
    //          (Product_Discount__c omitted → null)
    // =====================================================

    @isTest
    static void testNullNumericFieldsDefaultToZero() {

        Id    pbeId = createProduct();
        Quote qt    = createQuote('Null Fields');

        QuoteLineItem qli = new QuoteLineItem(
            QuoteId                = qt.Id,
            PricebookEntryId       = pbeId,
            Quantity               = 1,
            UnitPrice              = 0.01,
            Product_Description__c = 'Null Section'
            // Product_Discount__c intentionally omitted → null
        );
        insert qli;

        PageReference pg = Page.QuoteSPAPDF;
        pg.getParameters().put('id', qt.Id);
        Test.setCurrentPage(pg);

        Test.startTest();
        QuoteSPAPDFController ctrl = new QuoteSPAPDFController();
        Test.stopTest();

        QuoteSPAPDFController.LineItemWrapper line =
            ctrl.groups[0].lines[0];

        System.assertEquals(0, line.discPercent,
            'Null discount should default to 0.');
    }
}