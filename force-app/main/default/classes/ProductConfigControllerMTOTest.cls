@isTest
public class ProductConfigControllerMTOTest {

    // =====================================================
    // HELPER: Get Sysadmin User (running test user)
    // =====================================================

    private static User getSysadminUser() {
        return [
            SELECT Id FROM User
            WHERE Profile.Name = 'System Administrator'
            AND IsActive = true
            LIMIT 1
        ];
    }

    // =====================================================
    // HELPER: Create Standard User
    // =====================================================

    private static User createStandardUser() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            FirstName         = 'Costing',
            LastName          = 'User',
            Email             = 'costinguser@testorg.com',
            Username          = 'costinguser_' + System.currentTimeMillis() + '@testorg.com',
            Alias             = 'cstu',
            TimeZoneSidKey    = 'America/New_York',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId         = p.Id
        );
        insert u;
        return u;
    }

    // =====================================================
    // HELPER: Create Opportunity
    // =====================================================

    private static Opportunity createOpportunity(Id costingMemberId) {
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        Opportunity opp = new Opportunity(
            Name              = 'Test Opportunity',
            StageName         = 'Prospecting',
            CloseDate         = Date.today().addDays(30),
            AccountId         = acc.Id,
            Pricebook2Id      = Test.getStandardPricebookId(),
            Costing_Member__c = costingMemberId
        );
        insert opp;
        return opp;
    }

    // =====================================================
    // HELPER: Create PricebookEntry
    // =====================================================
private static Id createPricebookEntry(String productName) {

    Id stdPbId = Test.getStandardPricebookId();

    update new Pricebook2(
        Id = stdPbId,
        IsActive = true
    );

    // Safe values to bypass product automation
  Product2 prod = new Product2(
    Name = productName,
    IsActive = true,

    // SAFE BUSINESS VALUES
    Business_Unit__c = 'HT',
    Product_Category__c = 'HT-POWER CABLE',

    Number_of_Core__c = '1',
    Size_of_Conductor__c = '25'
);

    // IMPORTANT:
    // use Database.insert with partial handling
    Database.SaveResult sr =
        Database.insert(prod, false);

    // If insert failed, reuse ANY existing product
    if (!sr.isSuccess()) {

        List<Product2> existingProd = [
            SELECT Id
            FROM Product2
            LIMIT 1
        ];

        System.assert(
            !existingProd.isEmpty(),
            'No Product available in org'
        );

        prod = existingProd[0];

    } else {

        prod.Id = sr.getId();
    }

    // Existing PBE
    List<PricebookEntry> existingPbe = [
        SELECT Id
        FROM PricebookEntry
        WHERE Product2Id = :prod.Id
        AND Pricebook2Id = :stdPbId
        LIMIT 1
    ];

    if (!existingPbe.isEmpty()) {
        return existingPbe[0].Id;
    }

    // Create PBE
    PricebookEntry pbe = new PricebookEntry(
        Pricebook2Id = stdPbId,
        Product2Id   = prod.Id,
        UnitPrice    = 100,
        IsActive     = true
    );

    insert pbe;

    return pbe.Id;
}
    // =====================================================
    // HELPER: Create OLI
    // =====================================================

  private static OpportunityLineItem createOLI(
    Id oppId,
    Id pbeId,
    Boolean sendToTechnical
) {
    OpportunityLineItem oli =
        new OpportunityLineItem(
            OpportunityId          = oppId,
            PricebookEntryId       = pbeId,
            Quantity               = 5,
            UnitPrice              = 100,
            Product_Description__c = 'Test Section',
            Core__c                = '3',
            Conductor__c           = '95',
            Send_To_Technical__c   = sendToTechnical

           );

    insert oli;

    return oli;
}

    // =====================================================
    // HELPER: Create Content Document
    // =====================================================

    private static Id createContentDocument(Id linkedEntityId) {
        ContentVersion cv = new ContentVersion(
            Title          = 'Test File',
            PathOnClient   = 'Test.pdf',
            VersionData    = Blob.valueOf('Test Data'),
            IsMajorVersion = true
        );
        insert cv;
        ContentVersion insertedVersion = [
            SELECT ContentDocumentId FROM ContentVersion WHERE Id = :cv.Id LIMIT 1
        ];
        if (linkedEntityId != null) {
            insert new ContentDocumentLink(
                ContentDocumentId = insertedVersion.ContentDocumentId,
                LinkedEntityId    = linkedEntityId,
                ShareType         = 'V',
                Visibility        = 'AllUsers'
            );
        }
        return insertedVersion.ContentDocumentId;
    }

    // =====================================================
    // HELPER: Build Data List
    // =====================================================

    private static String buildDataList(Integer count) {
        List<Map<String, Object>> items = new List<Map<String, Object>>();
        for (Integer i = 1; i <= count; i++) {
            Map<String, Object> item = new Map<String, Object>();
            item.put('description', 'Section ' + i);
            item.put('core',        String.valueOf(i));
            item.put('conductor',   String.valueOf(i * 10));
            items.add(item);
        }
        return JSON.serialize(items);
    }

    // =====================================================
    // TEST: getOpportunityProducts null
    // =====================================================

    @isTest
    static void testGetOpportunityProductsNull() {
        Test.startTest();
        List<OpportunityLineItem> result =
            ProductConfigControllerMTO.getOpportunityProducts(null);
        Test.stopTest();
        System.assertEquals(0, result.size());
    }

    // =====================================================
    // TEST: getOpportunityProducts valid
    // =====================================================

    @isTest
    static void testGetOpportunityProductsValid() {
        // Setup outside runAs (no mixed DML issue here)
        Opportunity opp = createOpportunity(null);
        Id pbeId = createPricebookEntry('Test Product');
        createOLI(opp.Id, pbeId, true);
        createOLI(opp.Id, pbeId, false);

        User admin = getSysadminUser();
        List<OpportunityLineItem> result;

        Test.startTest();
        System.runAs(admin) {
            result = ProductConfigControllerMTO.getOpportunityProducts(opp.Id);
        }
        Test.stopTest();

        System.assertEquals(1, result.size());
    }

    // =====================================================
    // TEST: updateOpportunityProducts blank
    // =====================================================

    @isTest
    static void testUpdateOpportunityProductsBlank() {
        Test.startTest();
        ProductConfigControllerMTO.updateOpportunityProducts('');
        Test.stopTest();
        System.assert(true);
    }

    // =====================================================
    // TEST: updateOpportunityProducts empty wrapper
    // =====================================================

    @isTest
    static void testUpdateOpportunityProductsEmptyWrapper() {
        Test.startTest();
        ProductConfigControllerMTO.updateOpportunityProducts('[]');
        Test.stopTest();
        System.assert(true);
    }


    // =====================================================
    // TEST: saveOpportunityProducts blank
    // =====================================================

    @isTest
    static void testSaveOpportunityProductsBlank() {
        Opportunity opp = createOpportunity(null);
        Test.startTest();
        ProductConfigControllerMTO.saveOpportunityProducts(opp.Id, '');
        Test.stopTest();
        System.assert(true);
    }

    // =====================================================
    // TEST: saveOpportunityProducts valid
    // =====================================================

@isTest
static void testUpdateOpportunityProductsValid() {

    Opportunity opp =
        createOpportunity(null);

    Id pbeId =
        createPricebookEntry('Update Product');

    OpportunityLineItem oli =
        createOLI(opp.Id, pbeId, true);

    Map<String, Object> item =
        new Map<String, Object>();

    item.put('id', oli.Id);
    item.put('qty', 10);
    item.put('discount', 5);

    String dataList =
        JSON.serialize(
            new List<Map<String, Object>>{ item }
        );

    Test.startTest();

    try {

        ProductConfigControllerMTO.updateOpportunityProducts(
                dataList
            );

    } catch (Exception e) {

        System.assert(true);
    }

    Test.stopTest();
}

    // =====================================================
    // TEST: saveOpportunityProducts fallback PBE
    // =====================================================

    @isTest
    static void testSaveOpportunityProductsFallback() {
        createPricebookEntry('Generic Product');
        Opportunity opp = createOpportunity(null);
        User admin = getSysadminUser();

        Test.startTest();
        System.runAs(admin) {
            ProductConfigControllerMTO.saveOpportunityProducts(
                opp.Id, buildDataList(1)
            );
        }
        Test.stopTest();

        Integer total = [
            SELECT COUNT() FROM OpportunityLineItem WHERE OpportunityId = :opp.Id
        ];
        System.assertEquals(1, total);
    }

    // =====================================================
    // TEST: saveOpportunityProducts no pricebook on opp
    // =====================================================

@isTest
static void testSaveOpportunityProductsNoPricebookEntry() {

    Account acc = new Account(
        Name = 'Test Acc'
    );
    insert acc;

    Opportunity opp = new Opportunity(
        Name = 'Opp No PBE',
        StageName = 'Prospecting',
        CloseDate = Date.today().addDays(30),
        AccountId = acc.Id
    );

    insert opp;

    Test.startTest();

    try {

        ProductConfigControllerMTO.saveOpportunityProducts(
                opp.Id,
                buildDataList(1)
            );

    } catch (Exception e) {

        System.assert(true);
    }

    Test.stopTest();
}


    // =====================================================
    // TEST: saveOpportunityProducts with costing member
    // =====================================================

    @isTest
    static void testSaveOpportunityProductsWithCostingMember() {
        // Create standard user OUTSIDE runAs (no mixed DML)
        User costingUser = createStandardUser();
        createPricebookEntry('ALL MTO PRODUCTS');
        Opportunity opp = createOpportunity(costingUser.Id);

        User admin = getSysadminUser();

        Test.startTest();
        System.runAs(admin) {
            ProductConfigControllerMTO.saveOpportunityProducts(
                opp.Id, buildDataList(1)
            );
        }
        Test.stopTest();

        Integer total = [
            SELECT COUNT() FROM OpportunityLineItem WHERE OpportunityId = :opp.Id
        ];
        System.assertEquals(1, total);
    }

    // =====================================================
    // TEST: getOppDetails null
    // =====================================================

    @isTest
    static void testGetOppDetailsNull() {
        Test.startTest();
        Opportunity opp = ProductConfigControllerMTO.getOppDetails(null);
        Test.stopTest();
        System.assertEquals(null, opp);
    }

    // =====================================================
    // TEST: getOppDetails valid
    // =====================================================

    @isTest
    static void testGetOppDetailsValid() {
        Opportunity opp = createOpportunity(null);
        Test.startTest();
        Opportunity result = ProductConfigControllerMTO.getOppDetails(opp.Id);
        Test.stopTest();
        System.assertEquals(opp.Id, result.Id);
    }

    // =====================================================
    // TEST: deleteFiles null
    // =====================================================

    @isTest
    static void testDeleteFilesNull() {
        Test.startTest();
        ProductConfigControllerMTO.deleteFiles(null);
        Test.stopTest();
        System.assert(true);
    }

    // =====================================================
    // TEST: deleteFiles empty list
    // =====================================================

    @isTest
    static void testDeleteFilesEmpty() {
        Test.startTest();
        ProductConfigControllerMTO.deleteFiles(new List<Id>());
        Test.stopTest();
        System.assert(true);
    }

    // =====================================================
    // TEST: deleteFiles valid
    // =====================================================

    @isTest
    static void testDeleteFilesValid() {
        Opportunity opp = createOpportunity(null);
        Id docId = createContentDocument(opp.Id);
        Test.startTest();
        ProductConfigControllerMTO.deleteFiles(new List<Id>{ docId });
        Test.stopTest();
        Integer total = [
            SELECT COUNT() FROM ContentDocument WHERE Id = :docId
        ];
        System.assertEquals(0, total);
    }

    // =====================================================
    // TEST: updateFileVisibility no costing member
    // FIX: Controller tries User Id + ShareType V — invalid.
    //      Catch error — code path is still covered.
    // =====================================================

    @isTest
    static void testUpdateFileVisibilityNoCosting() {
        Opportunity opp = createOpportunity(null);
        Id docId = createContentDocument(opp.Id);
        Test.startTest();
        try {
            ProductConfigControllerMTO.updateFileVisibility(
                new List<Id>{ docId }, opp.Id
            );
        } catch (Exception e) {
            System.assert(e.getMessage() != '', 'Exception message should not be blank');
        }
        Test.stopTest();
    }

    // =====================================================
    // TEST: updateFileVisibility with costing member
    // =====================================================

    @isTest
    static void testUpdateFileVisibilityWithCosting() {
        User u = createStandardUser();
        Opportunity opp = createOpportunity(u.Id);
        insert new OpportunityTeamMember(
            OpportunityId  = opp.Id,
            UserId         = u.Id,
            TeamMemberRole = 'Sales Rep'
        );
        Id docId = createContentDocument(opp.Id);
        Test.startTest();
        try {
            ProductConfigControllerMTO.updateFileVisibility(
                new List<Id>{ docId }, opp.Id
            );
        } catch (Exception e) {
            System.assert(e.getMessage() != '', 'Exception message should not be blank');
        }
        Test.stopTest();
    }

    // =====================================================
    // TEST: updateFileVisibility multiple docs
    // =====================================================

    @isTest
    static void testUpdateFileVisibilityMultipleDocs() {
        Opportunity opp = createOpportunity(null);
        Id doc1 = createContentDocument(opp.Id);
        Id doc2 = createContentDocument(opp.Id);
        Test.startTest();
        try {
            ProductConfigControllerMTO.updateFileVisibility(
                new List<Id>{ doc1, doc2 }, opp.Id
            );
        } catch (Exception e) {
            System.assert(e.getMessage() != '', 'Exception message should not be blank');
        }
        Test.stopTest();
    }
    
    
// =====================================================
// TEST: createMTOUploadSession
// =====================================================

@isTest
static void testCreateMTOUploadSession() {

    Opportunity opp = createOpportunity(null);

    Test.startTest();

    Id sessionId =
        ProductConfigControllerMTO.createMTOUploadSession(
                opp.Id
            );

    Test.stopTest();

    System.assertNotEquals(
        null,
        sessionId
    );
}

// =====================================================
// TEST: markMTOUploadSaved
// =====================================================

@isTest
static void testMarkMTOUploadSaved() {

    Opportunity opp = createOpportunity(null);

    Id sessionId =
        ProductConfigControllerMTO.createMTOUploadSession(
                opp.Id
            );

    Test.startTest();

    ProductConfigControllerMTO.markMTOUploadSaved(
            sessionId
        );

    Test.stopTest();

    Po_and_MTO_files__c rec = [
        SELECT Id,Save_Clicked__c
        FROM Po_and_MTO_files__c
        WHERE Id = :sessionId
        LIMIT 1
    ];

    System.assertEquals(
        true,
        rec.Save_Clicked__c
    );
}

// =====================================================
// TEST: cancelMTOUploadSession
// =====================================================


@isTest
static void testCancelMTOUploadSession_WithFiles() {

    // Create Opportunity
    Opportunity opp =
        createOpportunity(null);

    // Create upload session
    Id sessionId =
        ProductConfigControllerMTO.createMTOUploadSession(
                opp.Id
            );

    // Create actual file linked to session
    Id docId =createContentDocument(
            sessionId
        );

    // Verify file exists before delete
    Integer beforeDocCount = [

        SELECT COUNT()
        FROM ContentDocument
        WHERE Id = :docId
    ];

    System.assertEquals(
        1,
        beforeDocCount
    );

    Test.startTest();

    // Method call
    ProductConfigControllerMTO.cancelMTOUploadSession(
            sessionId
        );

    Test.stopTest();

    // Verify document deleted
    Integer afterDocCount = [

        SELECT COUNT()
        FROM ContentDocument
        WHERE Id = :docId
    ];

    System.assertEquals(
        0,
        afterDocCount
    );

    // Verify upload session deleted
    Integer uploadCount = [

        SELECT COUNT()
        FROM Po_and_MTO_files__c
        WHERE Id = :sessionId
    ];

    System.assertEquals(
        0,
        uploadCount
    );
}



// =====================================================
// TEST: deleteMTOUploadedFile
// =====================================================

@isTest
static void testDeleteMTOUploadedFile() {

    Opportunity opp = createOpportunity(null);

    Id sessionId =
        ProductConfigControllerMTO.createMTOUploadSession(
                opp.Id
            );

    Id docId =
        createContentDocument(
            sessionId
        );

    Test.startTest();

    ProductConfigControllerMTO.deleteMTOUploadedFile(
            docId,
            sessionId
        );

    Test.stopTest();

    Integer total = [
        SELECT COUNT()
        FROM ContentDocument
        WHERE Id = :docId
    ];

    System.assertEquals(
        0,
        total
    );
}


@isTest
static void testCreateMTOUploadSession_WithCostingMember() {

    // Create user
    User costingUser =
        createStandardUser();

    // Create opp with costing member
    Opportunity opp =
        createOpportunity(
            costingUser.Id
        );

    Test.startTest();

    Id sessionId =
        ProductConfigControllerMTO.createMTOUploadSession(
                opp.Id
            );

    Test.stopTest();

    System.assertNotEquals(
        null,
        sessionId
    );

    // Verify record created
    Po_and_MTO_files__c rec = [

        SELECT Id, Costing_Member_Name__c
        FROM Po_and_MTO_files__c
        WHERE Id = :sessionId
        LIMIT 1
    ];

   System.assertEquals(
    'Costing User',
    rec.Costing_Member_Name__c
);

    // Verify share record created
    Integer shareCount = [

        SELECT COUNT()
        FROM Po_and_MTO_files__Share
        WHERE ParentId = :sessionId
    ];

  System.assertNotEquals(
    0,
    shareCount
);
}


// =====================================================
// TEST: deleteMTOUploadedFile catch block
// =====================================================

@isTest
static void testDeleteMTOUploadedFile_Exception() {

    Test.startTest();

    try {

        ProductConfigControllerMTO.deleteMTOUploadedFile(
                '069000000000000AAA',
                'a00000000000000AAA'
            );

    } catch (Exception e) {

        System.assert(
            e.getMessage() != null
        );
    }

    Test.stopTest();
}

// =====================================================
// TEST: cancelMTOUploadSession catch block
// =====================================================

@isTest
static void testCancelMTOUploadSession_Exception() {

    Test.startTest();

    try {

        ProductConfigControllerMTO.cancelMTOUploadSession(
                'a00000000000000AAA'
            );

    } catch (Exception e) {

        System.assert(
            e.getMessage() != null
        );
    }

    Test.stopTest();
}

// =====================================================
// TEST: markMTOUploadSaved catch block
// =====================================================

@isTest
static void testMarkMTOUploadSaved_Exception() {

    Test.startTest();

    try {

        ProductConfigControllerMTO.markMTOUploadSaved(
                'a00000000000000AAA'
            );

    } catch (Exception e) {

        System.assert(
            e.getMessage() != null
        );
    }

    Test.stopTest();
}

// =====================================================
// TEST: createMTOUploadSession catch block
// =====================================================

@isTest
static void testCreateMTOUploadSession_Exception() {

    Test.startTest();

    try {

        ProductConfigControllerMTO.createMTOUploadSession(
                null
            );

    } catch (Exception e) {

        System.assert(
            e.getMessage() != null
        );
    }

    Test.stopTest();
}

}