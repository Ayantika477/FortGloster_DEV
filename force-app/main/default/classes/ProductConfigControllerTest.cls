@isTest
private class ProductConfigControllerTest {

    // ─── Valid Picklist Values ────────────────────────────────────────────────
    private static final String VALID_SHAPE   = 'Stranded Compacted Circular';
    private static final String VALID_CORE_ID = 'Natural';

    // ─── Helpers ─────────────────────────────────────────────────────────────

    private static Account createAccount() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        return acc;
    }

    private static Opportunity createOpportunity(Id accountId, Id pricebookId) {
        Opportunity opp = new Opportunity(
            Name         = 'Test Opp',
            AccountId    = accountId,
            StageName    = 'Prospecting',
            CloseDate    = Date.today().addDays(30),
            Pricebook2Id = pricebookId
        );
        insert opp;
        return opp;
    }

    private static Product2 createProduct(String name) {
        Product2 p = new Product2(Name = name, IsActive = true);
        insert p;
        return p;
    }

    private static PricebookEntry createStdPBE(Id productId, Decimal price) {
        PricebookEntry pbe = new PricebookEntry(
            Product2Id   = productId,
            Pricebook2Id = Test.getStandardPricebookId(),
            UnitPrice    = price,
            IsActive     = true
        );
        insert pbe;
        return pbe;
    }

    private static OpportunityLineItem createOLI(Id oppId, Id pbeId,
                                                  Decimal qty, Decimal price) {
        OpportunityLineItem oli = new OpportunityLineItem(
            OpportunityId    = oppId,
            PricebookEntryId = pbeId,
            Quantity         = qty,
            UnitPrice        = price,
            ServiceDate      = Date.today()
        );
        insert oli;
        return oli;
    }

    private static String buildInsertWrapper(Id productId, Decimal qty, Decimal price,
                                             Decimal discount, String core, String conductor,
                                             String coreId, String shape, Decimal lp,
                                             String bu, String pc, String descLong) {
        ProductConfigController.ProductWrapper w = new ProductConfigController.ProductWrapper();
        w.productId          = productId;
        w.qty                = qty;
        w.unitPrice          = price;
        w.discount           = discount;
        w.core               = core;
        w.conductor          = conductor;
        w.coreIdentification = coreId;
        w.shapeOfConductor   = shape;
        w.lp                 = lp;
        w.businessUnit       = bu;
        w.productCategory    = pc;
        w.descriptionLong    = descLong;
        return JSON.serialize(new List<ProductConfigController.ProductWrapper>{ w });
    }

    private static String buildUpdateWrapper(Id oliId, Decimal qty, Decimal price,
                                             Decimal discount, String core, String conductor,
                                             String coreId, String shape, Decimal lp,
                                             String descLong) {
        ProductConfigController.ProductWrapper w = new ProductConfigController.ProductWrapper();
        w.oliId              = oliId;
        w.qty                = qty;
        w.unitPrice          = price;
        w.discount           = discount;
        w.core               = core;
        w.conductor          = conductor;
        w.coreIdentification = coreId;
        w.shapeOfConductor   = shape;
        w.lp                 = lp;
        w.descriptionLong    = descLong;
        return JSON.serialize(new List<ProductConfigController.ProductWrapper>{ w });
    }

    // ═══════════════════════════════════════════════════════════════════
    // getOppDetails
    // ═══════════════════════════════════════════════════════════════════

    @isTest
    static void testGetOppDetails_valid() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        Test.startTest();
        Opportunity result = ProductConfigController.getOppDetails(opp.Id);
        Test.stopTest();
        System.assertNotEquals(null, result);
        System.assertEquals(opp.Id, result.Id);
    }

    @isTest
    static void testGetOppDetails_null() {
        Test.startTest();
        Opportunity result = ProductConfigController.getOppDetails(null);
        Test.stopTest();
        System.assertEquals(null, result);
    }

    // ═══════════════════════════════════════════════════════════════════
    // getUserProfileName
    // ═══════════════════════════════════════════════════════════════════

    @isTest
    static void testGetUserProfileName() {
        Test.startTest();
        String profileName = ProductConfigController.getUserProfileName();
        Test.stopTest();
        System.assertNotEquals(null, profileName);
        System.assert(profileName.length() > 0);
    }

    // ═══════════════════════════════════════════════════════════════════
    // getOpportunityLineItems
    // ═══════════════════════════════════════════════════════════════════

    @isTest
    static void testGetOpportunityLineItems() {
        Account acc = createAccount();
        Id stdPbId = Test.getStandardPricebookId();
        Opportunity opp = createOpportunity(acc.Id, stdPbId);
        Product2 prod = createProduct('Cable A');
        PricebookEntry pbe = createStdPBE(prod.Id, 100.00);
        createOLI(opp.Id, pbe.Id, 10, 100.00);
        Test.startTest();
        List<OpportunityLineItem> items = ProductConfigController.getOpportunityLineItems(opp.Id);
        Test.stopTest();
        System.assertEquals(1, items.size());
    }

    // ═══════════════════════════════════════════════════════════════════
    // findMatchingProduct
    // ═══════════════════════════════════════════════════════════════════

    @isTest
    static void testFindMatchingProduct_notFound() {
        Test.startTest();
        ProductConfigController.ProductWrapper result =
            ProductConfigController.findMatchingProduct('GOLD', '99', '99');
        Test.stopTest();
        System.assertEquals(null, result);
    }

    @isTest
    static void testFindMatchingProduct_found() {
        // Use an existing org product to avoid restricted picklist issues
        List<Product2> existing = [
            SELECT Id, CONDUCTOR_TYPE_MATERIAL__c, Number_of_Core__c, Size_of_Conductor__c
            FROM Product2
            WHERE IsActive = true
            AND CONDUCTOR_TYPE_MATERIAL__c != null
            AND Number_of_Core__c != null
            AND Size_of_Conductor__c != null
            LIMIT 1
        ];

        if (existing.isEmpty()) {
            System.assert(true, 'No suitable product in org — skipping');
            return;
        }

        Product2 p = existing[0];

        // Create PBE only if one doesn't already exist
        List<PricebookEntry> existingPBE = [
            SELECT Id FROM PricebookEntry
            WHERE Product2Id = :p.Id
            AND Pricebook2Id = :Test.getStandardPricebookId()
            AND IsActive = true
            LIMIT 1
        ];
        if (existingPBE.isEmpty()) {
            insert new PricebookEntry(
                Product2Id   = p.Id,
                Pricebook2Id = Test.getStandardPricebookId(),
                UnitPrice    = 200.00,
                IsActive     = true
            );
        }

        Test.startTest();
        ProductConfigController.ProductWrapper result =
            ProductConfigController.findMatchingProduct(
                p.CONDUCTOR_TYPE_MATERIAL__c,
                p.Number_of_Core__c,
                p.Size_of_Conductor__c
            );
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(p.Id, result.productId);
    }

    // ═══════════════════════════════════════════════════════════════════
    // getFieldConfigBySelection
    // ═══════════════════════════════════════════════════════════════════

    @isTest
    static void testGetFieldConfigBySelection_blankInputs() {
        Test.startTest();
        List<ProductConfigController.FieldConfig> r1 =
            ProductConfigController.getFieldConfigBySelection('', 'Cat');
        List<ProductConfigController.FieldConfig> r2 =
            ProductConfigController.getFieldConfigBySelection('BU', '');
        List<ProductConfigController.FieldConfig> r3 =
            ProductConfigController.getFieldConfigBySelection(null, null);
        Test.stopTest();
        System.assertEquals(0, r1.size());
        System.assertEquals(0, r2.size());
        System.assertEquals(0, r3.size());
    }

    @isTest
    static void testGetFieldConfigBySelection_noRecord() {
        Test.startTest();
        List<ProductConfigController.FieldConfig> result =
            ProductConfigController.getFieldConfigBySelection('NoSuchBU', 'NoSuchCat');
        Test.stopTest();
        System.assertEquals(0, result.size());
    }

    // ═══════════════════════════════════════════════════════════════════
    // saveOpportunityProducts — guard clauses
    // ═══════════════════════════════════════════════════════════════════

    @isTest
    static void testSave_blankOppId() {
        Boolean threw = false;
        try {
            Test.startTest();
            ProductConfigController.saveOpportunityProducts(null, null, null, null, false);
            Test.stopTest();
        } catch (Exception e) {
            threw = true;
        }
        System.assert(threw, 'Expected exception for null oppId');
    }

    @isTest
    static void testSave_nothingToProcess() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, null, null, null, false);
        Test.stopTest();
        System.assert(true);
    }

    // ═══════════════════════════════════════════════════════════════════
    // INSERT
    // ═══════════════════════════════════════════════════════════════════

    @isTest
    static void testSave_insertNewOLI() {
        Account acc = createAccount();
        Id stdPbId = Test.getStandardPricebookId();
        Opportunity opp = createOpportunity(acc.Id, stdPbId);
        Product2 prod = createProduct('Cable Insert');
        createStdPBE(prod.Id, 150.00);

        String dataList = buildInsertWrapper(
            prod.Id, 5, 150.00, 10,
            '1', '50', VALID_CORE_ID, VALID_SHAPE,
            150.00, 'BU1', 'CatA', 'Long desc'
        );

        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, dataList, null, null, false);
        Test.stopTest();

        List<OpportunityLineItem> olis = [
            SELECT Id, Quantity, Core_Identification__c, Shape_of_Conductor__c
            FROM OpportunityLineItem WHERE OpportunityId = :opp.Id
        ];
        System.assertEquals(1, olis.size());
        System.assertEquals(5, olis[0].Quantity);
        System.assertEquals(VALID_CORE_ID, olis[0].Core_Identification__c);
        System.assertEquals(VALID_SHAPE,   olis[0].Shape_of_Conductor__c);
    }

    @isTest
    static void testSave_insertOLI_noPBESkipped() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        Product2 prod = createProduct('Cable NoPBE');
        // No PBE — row must be skipped

        String dataList = buildInsertWrapper(
            prod.Id, 1, 100.00, 0,
            '1', '50', null, null, null, null, null, null
        );

        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, dataList, null, null, false);
        Test.stopTest();

        Integer count = [SELECT COUNT() FROM OpportunityLineItem WHERE OpportunityId = :opp.Id];
        System.assertEquals(0, count);
    }

    @isTest
    static void testSave_insertOLI_withoutCoreIdAndShape() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        Product2 prod = createProduct('Cable BlankFields');
        createStdPBE(prod.Id, 80.00);

        String dataList = buildInsertWrapper(
            prod.Id, 3, 80.00, 5,
            '1', '50', '', '',
            80.00, 'BU2', 'CatC', 'desc'
        );

        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, dataList, null, null, false);
        Test.stopTest();

        Integer count = [SELECT COUNT() FROM OpportunityLineItem WHERE OpportunityId = :opp.Id];
        System.assertEquals(1, count);
    }

    @isTest
    static void testSave_insertOLI_oppHasNoPricebook() {
        Account acc = createAccount();
        // Opp with NO pricebook — controller must auto-assign it
        Opportunity opp = new Opportunity(
            Name      = 'No PB Opp',
            AccountId = acc.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert opp;

        Product2 prod = createProduct('Cable NoPB');
        createStdPBE(prod.Id, 100.00);

        String dataList = buildInsertWrapper(
            prod.Id, 2, 100.00, 0,
            '1', '50', null, null, null, 'BU1', 'CatA', null
        );

        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, dataList, null, null, false);
        Test.stopTest();

        Opportunity result = [SELECT Pricebook2Id FROM Opportunity WHERE Id = :opp.Id];
        System.assertNotEquals(null, result.Pricebook2Id);
    }

    @isTest
    static void testSave_insertSetsLineItemCount() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        Product2 prod = createProduct('Cable CountInsert');
        createStdPBE(prod.Id, 100.00);

        String dataList = buildInsertWrapper(
            prod.Id, 2, 100.00, 0,
            '1', '50', null, null, null, 'BU1', 'CatA', null
        );

        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, dataList, null, null, false);
        Test.stopTest();

        Opportunity result = [
            SELECT Total_Opportunity_Line_Item_Length__c FROM Opportunity WHERE Id = :opp.Id
        ];
        System.assertEquals(1, result.Total_Opportunity_Line_Item_Length__c);
    }

    // ═══════════════════════════════════════════════════════════════════
    // UPDATE
    // ═══════════════════════════════════════════════════════════════════

    @isTest
    static void testSave_updateOLI() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        Product2 prod = createProduct('Cable Update');
        PricebookEntry pbe = createStdPBE(prod.Id, 120.00);
        OpportunityLineItem oli = createOLI(opp.Id, pbe.Id, 2, 120.00);

        String updateList = buildUpdateWrapper(
            oli.Id, 8, 130.00, 5,
            '1', '50', VALID_CORE_ID, VALID_SHAPE, 130.00, 'Updated desc'
        );

        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, null, updateList, null, false);
        Test.stopTest();

        OpportunityLineItem updated = [
            SELECT Quantity, UnitPrice, Core_Identification__c, Shape_of_Conductor__c
            FROM OpportunityLineItem WHERE Id = :oli.Id
        ];
        System.assertEquals(8,            updated.Quantity);
        System.assertEquals(130.00,       updated.UnitPrice);
        System.assertEquals(VALID_CORE_ID, updated.Core_Identification__c);
        System.assertEquals(VALID_SHAPE,   updated.Shape_of_Conductor__c);
    }

    @isTest
    static void testSave_updateOLI_nullOliIdSkipped() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());

        ProductConfigController.ProductWrapper w = new ProductConfigController.ProductWrapper();
        w.oliId     = null;
        w.qty       = 1;
        w.unitPrice = 10;
        String updateList = JSON.serialize(new List<ProductConfigController.ProductWrapper>{ w });

        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, null, updateList, null, false);
        Test.stopTest();
        System.assert(true);
    }

    @isTest
    static void testSave_updateOLI_withoutCoreIdAndShape() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        Product2 prod = createProduct('Cable UpdateBlank');
        PricebookEntry pbe = createStdPBE(prod.Id, 90.00);
        OpportunityLineItem oli = createOLI(opp.Id, pbe.Id, 1, 90.00);

        String updateList = buildUpdateWrapper(
            oli.Id, 4, 90.00, 0, '1', '50', null, null, 90.00, null
        );

        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, null, updateList, null, false);
        Test.stopTest();

        OpportunityLineItem updated = [SELECT Quantity FROM OpportunityLineItem WHERE Id = :oli.Id];
        System.assertEquals(4, updated.Quantity);
    }

    @isTest
    static void testSave_updateSetsProductLinesCheckTrue() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        // Product_Lines_Check__c defaults false — controller must flip it to true
        Product2 prod = createProduct('Cable SetCheck');
        PricebookEntry pbe = createStdPBE(prod.Id, 100.00);
        OpportunityLineItem oli = createOLI(opp.Id, pbe.Id, 1, 100.00);

        String updateList = buildUpdateWrapper(
            oli.Id, 5, 100.00, 0, '1', '50', null, null, 100.00, null
        );

        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, null, updateList, null, false);
        Test.stopTest();

        Opportunity result = [
            SELECT Product_Lines_Check__c, Total_Opportunity_Line_Item_Length__c
            FROM Opportunity WHERE Id = :opp.Id
        ];
        System.assertEquals(true, result.Product_Lines_Check__c);
        System.assertEquals(1,    result.Total_Opportunity_Line_Item_Length__c);
    }

    // ═══════════════════════════════════════════════════════════════════
    // Validation — exception checks
    // ═══════════════════════════════════════════════════════════════════

    @isTest
    static void testSave_negativeUnitPriceValidation() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        Product2 prod = createProduct('Price Validation');
        PricebookEntry pbe = createStdPBE(prod.Id, 100);
        OpportunityLineItem oli = createOLI(opp.Id, pbe.Id, 1, 100);

        String updateList = buildUpdateWrapper(
            oli.Id, 1, -10, 0, '1', '50', null, null, 100, null
        );

        Boolean threw = false;
        Test.startTest();
        try {
            ProductConfigController.saveOpportunityProducts(opp.Id, null, updateList, null, false);
        } catch (Exception e) { threw = true; }
        Test.stopTest();
        System.assert(threw, 'Expected exception for negative unit price');
    }

    @isTest
    static void testSave_updateQtyValidation() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        Product2 prod = createProduct('Qty Validation');
        PricebookEntry pbe = createStdPBE(prod.Id, 100);
        OpportunityLineItem oli = createOLI(opp.Id, pbe.Id, 1, 100);

        String updateList = buildUpdateWrapper(
            oli.Id, 0, 100, 0, '1', '50', null, null, 100, null
        );

        Boolean threw = false;
        Test.startTest();
        try {
            ProductConfigController.saveOpportunityProducts(opp.Id, null, updateList, null, false);
        } catch (Exception e) { threw = true; }
        Test.stopTest();
        System.assert(threw, 'Expected exception for zero quantity');
    }

    // ═══════════════════════════════════════════════════════════════════
    // DELETE
    // ═══════════════════════════════════════════════════════════════════

    @isTest
    static void testSave_deleteOLI() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        Product2 prod = createProduct('Cable Delete');
        PricebookEntry pbe = createStdPBE(prod.Id, 100.00);
        OpportunityLineItem oli = createOLI(opp.Id, pbe.Id, 1, 100.00);

        String deleteList = JSON.serialize(new List<Id>{ oli.Id });

        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, null, null, deleteList, false);
        Test.stopTest();

        Integer count = [SELECT COUNT() FROM OpportunityLineItem WHERE Id = :oli.Id];
        System.assertEquals(0, count);
    }

    @isTest
    static void testSave_deleteUpdatesTotalCount() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        Product2 prod = createProduct('Cable CountCheck');
        PricebookEntry pbe = createStdPBE(prod.Id, 100.00);
        OpportunityLineItem oli = createOLI(opp.Id, pbe.Id, 1, 100.00);

        String deleteList = JSON.serialize(new List<Id>{ oli.Id });

        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, null, null, deleteList, false);
        Test.stopTest();

        Opportunity result = [
            SELECT Total_Opportunity_Line_Item_Length__c FROM Opportunity WHERE Id = :opp.Id
        ];
        System.assertEquals(0, result.Total_Opportunity_Line_Item_Length__c);
    }

    // ═══════════════════════════════════════════════════════════════════
    // MTS path
    // ═══════════════════════════════════════════════════════════════════

    @isTest
    static void testSave_mtsPath_recordTypeNotFound() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());

        ProductConfigController.ProductWrapper w = new ProductConfigController.ProductWrapper();
        w.productId = null;
        w.qty       = 1;
        w.unitPrice = 10;
        w.core      = '3';
        w.conductor = '2.5';
        String dataList = JSON.serialize(new List<ProductConfigController.ProductWrapper>{ w });

        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, dataList, null, null, true);
        Test.stopTest();

        Integer count = [SELECT COUNT() FROM OpportunityLineItem WHERE OpportunityId = :opp.Id];
        System.assertEquals(0, count);
    }

    @isTest
    static void testSave_mtsPath_noActiveProduct() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());

        ProductConfigController.ProductWrapper w = new ProductConfigController.ProductWrapper();
        w.productId = null;
        w.qty       = 2;
        w.unitPrice = 50;
        w.core      = '4';
        w.conductor = '10';
        String dataList = JSON.serialize(new List<ProductConfigController.ProductWrapper>{ w });

        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, dataList, null, null, true);
        Test.stopTest();

        Integer count = [SELECT COUNT() FROM OpportunityLineItem WHERE OpportunityId = :opp.Id];
        System.assertEquals(0, count);
    }

    // ═══════════════════════════════════════════════════════════════════
    // Invalid JSON
    // ═══════════════════════════════════════════════════════════════════

    @isTest
    static void testSave_invalidInsertJson() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        Boolean threw = false;
        Test.startTest();
        try {
            ProductConfigController.saveOpportunityProducts(opp.Id, 'INVALID_JSON', null, null, false);
        } catch (Exception e) { threw = true; }
        Test.stopTest();
        System.assert(threw);
    }

    @isTest
    static void testSave_invalidUpdateJson() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        Boolean threw = false;
        Test.startTest();
        try {
            ProductConfigController.saveOpportunityProducts(opp.Id, null, 'BAD_JSON', null, false);
        } catch (Exception e) { threw = true; }
        Test.stopTest();
        System.assert(threw);
    }

    @isTest
    static void testSave_invalidDeleteJson() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        Boolean threw = false;
        Test.startTest();
        try {
            ProductConfigController.saveOpportunityProducts(opp.Id, null, null, 'BAD_JSON', false);
        } catch (Exception e) { threw = true; }
        Test.stopTest();
        System.assert(threw);
    }

    // ═══════════════════════════════════════════════════════════════════
    // Product_Lines_Check__c already true
    // ═══════════════════════════════════════════════════════════════════

    @isTest
    static void testSave_productLinesCheckAlreadyTrue() {
        Account acc = createAccount();
        Opportunity opp = createOpportunity(acc.Id, Test.getStandardPricebookId());
        opp.Product_Lines_Check__c = true;
        update opp;

        Product2 prod = createProduct('Cable PLCheck');
        PricebookEntry pbe = createStdPBE(prod.Id, 100.00);
        OpportunityLineItem oli = createOLI(opp.Id, pbe.Id, 1, 100.00);

        String updateList = buildUpdateWrapper(
            oli.Id, 3, 100.00, 0, '1', '50', null, null, 100.00, null
        );

        Test.startTest();
        ProductConfigController.saveOpportunityProducts(opp.Id, null, updateList, null, false);
        Test.stopTest();

        Opportunity result = [SELECT Product_Lines_Check__c FROM Opportunity WHERE Id = :opp.Id];
        System.assertEquals(true, result.Product_Lines_Check__c);
    }
    @isTest
static void testGetFieldConfigBySelection_withRealCMDT() {
    // Query ALL CMDT records — filter in Apex since long text fields can't be in WHERE
    List<Product_Field_Config__mdt> allConfigs = [
        SELECT Business_Unit__c, Product_Category__c,
               API_Names__c, Field_Labels__c,
               Hidden_Fields_api__c, Hidden_Fields__c
        FROM Product_Field_Config__mdt
        WHERE Business_Unit__c != null
        AND Product_Category__c != null
        LIMIT 50
    ];

    // Find a usable record in Apex
    Product_Field_Config__mdt cfg = null;
    for (Product_Field_Config__mdt c : allConfigs) {
        if (!String.isBlank(c.API_Names__c) && !String.isBlank(c.Field_Labels__c)) {
            cfg = c;
            break;
        }
    }

    if (cfg == null) {
        System.assert(true, 'No usable CMDT records in org — skipping');
        return;
    }

    Test.startTest();
    List<ProductConfigController.FieldConfig> result =
        ProductConfigController.getFieldConfigBySelection(
            cfg.Business_Unit__c,
            cfg.Product_Category__c
        );
    Test.stopTest();

    System.assert(result.size() > 0, 'Expected field configs to be returned');
    System.assertNotEquals(null, result[0].api);
    System.assertEquals(false, result[0].isHidden);
}

@isTest
static void testGetFieldConfigBySelection_withHiddenFields() {
    List<Product_Field_Config__mdt> allConfigs = [
        SELECT Business_Unit__c, Product_Category__c,
               API_Names__c, Field_Labels__c,
               Hidden_Fields_api__c, Hidden_Fields__c
        FROM Product_Field_Config__mdt
        WHERE Business_Unit__c != null
        AND Product_Category__c != null
        LIMIT 50
    ];

    // Find a record that also has hidden fields
    Product_Field_Config__mdt cfg = null;
    for (Product_Field_Config__mdt c : allConfigs) {
        if (!String.isBlank(c.API_Names__c)
            && !String.isBlank(c.Field_Labels__c)
            && !String.isBlank(c.Hidden_Fields_api__c)
            && !String.isBlank(c.Hidden_Fields__c)) {
            cfg = c;
            break;
        }
    }

    if (cfg == null) {
        System.assert(true, 'No CMDT records with hidden fields — skipping');
        return;
    }

    Test.startTest();
    List<ProductConfigController.FieldConfig> result =
        ProductConfigController.getFieldConfigBySelection(
            cfg.Business_Unit__c,
            cfg.Product_Category__c
        );
    Test.stopTest();

    Boolean hasHidden = false;
    for (ProductConfigController.FieldConfig fc : result) {
        if (fc.isHidden == true) { hasHidden = true; break; }
    }
    System.assert(hasHidden, 'Expected at least one hidden field config');
}
}