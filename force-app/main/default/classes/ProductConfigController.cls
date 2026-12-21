// public without sharing class ProductConfigController {
    
    //     // ─── Wrapper: for OLI insert/update payloads ──────────────────────────────
    //     public class ProductWrapper {
        //         @AuraEnabled public Id      oliId;
        //         @AuraEnabled public Id      productId;
        //         @AuraEnabled public Decimal unitPrice;
        //         @AuraEnabled public Decimal qty;
        //         @AuraEnabled public String  description;
        //         @AuraEnabled public String descriptionLong;
        //         @AuraEnabled public Decimal discount;
        //         @AuraEnabled public String  core;
        //         @AuraEnabled public String  conductor;
        
        //         public ProductWrapper() {}
    //     }
    
    //     // ─── Wrapper: for dynamic field config from Custom Setting ────────────────
    
    //     public class FieldConfig {
        //         @AuraEnabled public String api;
        //         @AuraEnabled public String label;
        //         @AuraEnabled public Boolean isHidden;
        
    //     }
    
    //     // ─── saveOpportunityProducts ──────────────────────────────────────────────
    //     @AuraEnabled
    //     public static void saveOpportunityProducts(String oppId, String dataList, String updateList) {
        
        //         if (String.isBlank(oppId)) {
            //             throw new AuraHandledException('Opportunity ID is required');
        //         }
        
        //         List<ProductWrapper> toInsert = new List<ProductWrapper>();
        //         List<ProductWrapper> toUpdate = new List<ProductWrapper>();
        
        //         if (!String.isBlank(dataList)) {
            //             try {
                //                 toInsert = (List<ProductWrapper>) JSON.deserialize(dataList, List<ProductWrapper>.class);
            //             } catch (Exception e) {
                //                 throw new AuraHandledException('Invalid insert data: ' + e.getMessage());
            //             }
        //         }
        
        //         if (!String.isBlank(updateList)) {
            //             try {
                //                 toUpdate = (List<ProductWrapper>) JSON.deserialize(updateList, List<ProductWrapper>.class);
            //             } catch (Exception e) {
                //                 throw new AuraHandledException('Invalid update data: ' + e.getMessage());
            //             }
        //         }
        
        //         if (toInsert.isEmpty() && toUpdate.isEmpty()) return;
        
        //         Id stdPricebookId = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1].Id;
        
        //         // UPDATE existing OLIs
        //         if (!toUpdate.isEmpty()) {
            //             List<OpportunityLineItem> updateOliList = new List<OpportunityLineItem>();
            //             for (ProductWrapper w : toUpdate) {
                //                 if (w.oliId == null) continue;
                //                 if (w.qty == null || w.qty <= 0)
                //                     throw new AuraHandledException('Quantity must be greater than 0');
                //                 if (w.unitPrice == null || w.unitPrice < 0)
                //                     throw new AuraHandledException('Unit price cannot be negative');
                
                //                 updateOliList.add(new OpportunityLineItem(
                //                     Id                  = w.oliId,
                //                 Quantity            = w.qty,
                //                 UnitPrice           = w.unitPrice,
                //                 Product_Discount__c = w.discount != null ? w.discount : 0,
                //                 Core__c             = w.core,
                //                 Conductor__c        = w.conductor
                //                     ));
            //             }
            //             if (!updateOliList.isEmpty()) {
                //                 try { update updateOliList; }
                //                 catch (Exception e) { throw new AuraHandledException('Update failed: ' + e.getMessage()); }
            //             }
        //         }
        
        //         // INSERT new OLIs
        //         if (!toInsert.isEmpty()) {
            //             Opportunity opp = [SELECT Id, Pricebook2Id FROM Opportunity WHERE Id = :oppId LIMIT 1];
            //             if (opp.Pricebook2Id == null) {
                //                 opp.Pricebook2Id = stdPricebookId;
                //                 update opp;
            //             }
            
            //             Set<Id> productIds = new Set<Id>();
            //             for (ProductWrapper w : toInsert) {
                //                 if (w.productId != null) productIds.add(w.productId);
            //             }
            
            //             Map<Id, PricebookEntry> productToPBE = new Map<Id, PricebookEntry>();
            //             for (PricebookEntry pbe : [
            //                 SELECT Id, Product2Id
            //                 FROM   PricebookEntry
            //                 WHERE  Product2Id IN :productIds
            //                 AND    Pricebook2Id = :stdPricebookId
            //                 AND    IsActive = true
            //             ]) {
                //                 productToPBE.put(pbe.Product2Id, pbe);
            //             }
            
            //             List<OpportunityLineItem> oliList = new List<OpportunityLineItem>();
            //             for (ProductWrapper w : toInsert) {
                //                 if (w.productId == null) continue;
                //                 if (!productToPBE.containsKey(w.productId)) continue;
                //                 if (w.qty == null || w.qty <= 0)
                //                     throw new AuraHandledException('Quantity must be greater than 0');
                //                 if (w.unitPrice == null || w.unitPrice < 0)
                //                     throw new AuraHandledException('Unit price cannot be negative');
                
                //                 oliList.add(new OpportunityLineItem(
                //                     OpportunityId       = oppId,
                //                 PricebookEntryId    = productToPBE.get(w.productId).Id,
                //                 Quantity            = w.qty,
                //                 UnitPrice           = w.unitPrice,
                //                 // Description         = w.description,
                //                 Product_Description__c = w.descriptionLong,
                //                 Product_Discount__c = w.discount != null ? w.discount : 0,
                //                 Core__c             = w.core,
                //                 Conductor__c        = w.conductor,
                //                 ServiceDate         = Date.today()
                //                     ));
            //             }
            //             if (!oliList.isEmpty()) {
                //                 try { insert oliList; }
                //                 catch (Exception e) { throw new AuraHandledException('Insert failed: ' + e.getMessage()); }
            //             }
        //         }
    //     }
    
    //     // ─── getOppDetails ────────────────────────────────────────────────────────
    //     @AuraEnabled(cacheable=true)
    //     public static Opportunity getOppDetails(Id oppId) {
        //         if (oppId == null) return null;
        //         return [SELECT Id, Name, Pricebook2Id FROM Opportunity WHERE Id = :oppId LIMIT 1];
    //     }
    
    //     // ─── getUserProfileName ───────────────────────────────────────────────────
    //     @AuraEnabled(cacheable=true)
    //     public static String getUserProfileName() {
        //         return [SELECT Profile.Name FROM User WHERE Id = :UserInfo.getUserId()].Profile.Name;
    //     }
    
    //     // ─── getOpportunityLineItems ──────────────────────────────────────────────
    //     @AuraEnabled(cacheable=true)
    //     public static List<OpportunityLineItem> getOpportunityLineItems(Id oppId) {
        //         return [
        //             // SELECT Id, Quantity, UnitPrice, Description,
        //         //        Product2Id, Product2.Name,
        //         //        Send_To_Technical__c,
        //         //        Product2.Product_Category__c,
        //         //        Core__c, Conductor__c,
        //         //        Product_Discount__c
        //         // FROM   OpportunityLineItem
        //         // WHERE  OpportunityId = :oppId
        //         SELECT Id,
        //         Quantity,
        //         UnitPrice,
        //         Product_Description__c,
        //         Description,
        //         Product2Id,
        //         Product2.Name,
        //         Send_To_Technical__c,
        //         Product2.Product_Category__c,
        //         Product2.CONDUCTOR_TYPE_MATERIAL__c,
        //         Core__c,
        //         Conductor__c,
        //         Product_Discount__c
        //             FROM OpportunityLineItem
        //             WHERE OpportunityId = :oppId
        //             ];
    //     }
    
    //     // ─── getFieldConfigBySelection ────────────────────────────────────────────
    //     // @AuraEnabled(cacheable=true)
    //     // public static List<FieldConfig> getFieldConfigBySelection(
    //     //     String businessUnit,
    //     // String productCategory
    //     // ) {
        //         //     if (String.isBlank(businessUnit) || String.isBlank(productCategory)) {
            //             //         return new List<FieldConfig>();
        //         //     }
        
        //         //     // ── Dynamically query CMDT — works for ALL categories ─────────────────
        //         //     List<Product_Field_Config__mdt> configs = [
        //         //     SELECT API_Names__c, Field_Labels__c
        //         //     FROM   Product_Field_Config__mdt
        //         //     WHERE  Business_Unit__c    = :businessUnit
        //         //     AND    Product_Category__c = :productCategory
        //         //     LIMIT  1
        //         // ];
        
        //         //     if (configs.isEmpty()
        //         //         || String.isBlank(configs[0].API_Names__c)
        //         //     || String.isBlank(configs[0].Field_Labels__c)) {
            //             //         return new List<FieldConfig>();
        //         //     }
        
        //         //     List<String> apis   = configs[0].API_Names__c.split(',');
        //         //     List<String> labels = configs[0].Field_Labels__c.split(',');
        
        //         //     List<FieldConfig> result = new List<FieldConfig>();
        //         //     for (Integer i = 0; i < apis.size() && i < labels.size(); i++) {
            //             //         String apiName   = apis[i].trim();
            //             //         String labelName = labels[i].trim();
            //             //         if (!String.isBlank(apiName) && !String.isBlank(labelName)) {
                //                 //             FieldConfig fc = new FieldConfig();
                //                 //             fc.api   = apiName;
                //                 //             fc.label = labelName;
                
                //                 //             result.add(fc);
            //             //         }
        //         //     }
        //         //     return result;
    //     // }
    //     // ─── getFieldConfigBySelection ────────────────────────────────────────────
    //     @AuraEnabled(cacheable=true)
    //     public static List<FieldConfig> getFieldConfigBySelection(
    //         String businessUnit,
    //     String productCategory
    //     ) {
        //         if (String.isBlank(businessUnit) || String.isBlank(productCategory)) {
            //             return new List<FieldConfig>();
        //         }
        
        //         List<Product_Field_Config__mdt> configs = [
        //         SELECT API_Names__c, Field_Labels__c,
        //                Hidden_Fields_api__c, Hidden_Fields__c   // ← NEW columns
        //         FROM   Product_Field_Config__mdt
        //         WHERE  Business_Unit__c    = :businessUnit
        //         AND    Product_Category__c = :productCategory
        //         LIMIT  1
        //     ];
        
        //         if (configs.isEmpty()
        //             || String.isBlank(configs[0].API_Names__c)
        //         || String.isBlank(configs[0].Field_Labels__c)) {
            //             return new List<FieldConfig>();
        //         }
        
        //         List<String> apis   = configs[0].API_Names__c.split(',');
        //         List<String> labels = configs[0].Field_Labels__c.split(',');
        
        //         List<FieldConfig> result = new List<FieldConfig>();
        
        //         // ── Section 1: description fields ────────────────────────────────────
        //         for (Integer i = 0; i < apis.size() && i < labels.size(); i++) {
            //             String apiName   = apis[i].trim();
            //             String labelName = labels[i].trim();
            //             if (!String.isBlank(apiName) && !String.isBlank(labelName)) {
                //                 FieldConfig fc = new FieldConfig();
                //                 fc.api      = apiName;
                //                 fc.label    = labelName;
                //                 fc.isHidden = false;
                //                 result.add(fc);
            //             }
        //         }
        
        //         // ── Section 2: hidden fields (only if both columns are populated) ─────
        //         if (!String.isBlank(configs[0].Hidden_Fields_api__c)
        //         && !String.isBlank(configs[0].Hidden_Fields__c)) {
            
            //             List<String> hiddenApis    = configs[0].Hidden_Fields_api__c.split(',');
            //             List<String> hiddenLabels  = configs[0].Hidden_Fields__c.split(',');
            
            //             for (Integer i = 0; i < hiddenApis.size() && i < hiddenLabels.size(); i++) {
                //                 String apiName   = hiddenApis[i].trim();
                //                 String labelName = hiddenLabels[i].trim();
                //                 if (!String.isBlank(apiName) && !String.isBlank(labelName)) {
                    //                     FieldConfig fc = new FieldConfig();
                    //                     fc.api      = apiName;
                    //                     fc.label    = labelName;
                    //                     fc.isHidden = true;
                    //                     result.add(fc);
                //                 }
            //             }
        //         }
        
        //         return result;
    //     }
    
    //     // find the matching product
    //     @AuraEnabled(cacheable=true)
    //     public static ProductWrapper findMatchingProduct(
    //         String conductorMaterial,
    //     String core,
    //     String conductor
    //     ) {
        
        //         List<Product2> products = [
        //         SELECT Id, Name
        //         FROM Product2
        //         WHERE CONDUCTOR_TYPE_MATERIAL__c = :conductorMaterial
        //         AND Number_of_Core__c = :core
        //         AND Size_of_Conductor__c = :conductor
        //         LIMIT 1
        //     ];
        
        //         if (products.isEmpty()) {
            //             return null;
        //         }
        
        //         Product2 p = products[0];
        
        //         Decimal unitPrice = 0;
        
        //         List<PricebookEntry> pbeList = [
        //         SELECT UnitPrice
        //         FROM PricebookEntry
        //         WHERE Product2Id = :p.Id
        //         AND Pricebook2.IsStandard = true
        //         AND IsActive = true
        //         LIMIT 1
        //     ];
        
        //         if (!pbeList.isEmpty()) {
            //             unitPrice = pbeList[0].UnitPrice;
        //         }
        
        //         ProductWrapper wrap = new ProductWrapper();
        //         wrap.productId = p.Id;
        //         wrap.description = p.Name;
        //         wrap.unitPrice = unitPrice;
        
        //         return wrap;
    //     }
// }

public without sharing class ProductConfigController {
    
    // ─── Wrapper: for OLI insert/update payloads ──────────────────────────────
    public class ProductWrapper {
        @AuraEnabled public Id      oliId;
        @AuraEnabled public Id      productId;
        @AuraEnabled public Decimal unitPrice;
        @AuraEnabled public Decimal qty;
        @AuraEnabled public String  description;
        @AuraEnabled public String  descriptionLong;
        @AuraEnabled public Decimal discount;
        @AuraEnabled public String  core;
        @AuraEnabled public String  conductor;
        // CHANGE 3: new fields
        @AuraEnabled public String  coreIdentification;
        @AuraEnabled public String  shapeOfConductor;
        @AuraEnabled public Decimal lp;
        @AuraEnabled public String businessUnit;
        @AuraEnabled public String productCategory;
        
        public ProductWrapper() {}
    }
    
    // ─── Wrapper: for dynamic field config from Custom Setting ────────────────
    public class FieldConfig {
        @AuraEnabled public String  api;
        @AuraEnabled public String  label;
        @AuraEnabled public Boolean isHidden;
        @AuraEnabled public String  controllingField;
    }
    
    // ─── saveOpportunityProducts ──────────────────────────────────────────────
    // @AuraEnabled
    // public static void saveOpportunityProducts(String oppId, String dataList, String updateList, Boolean isMTS) {
        
        //     if (String.isBlank(oppId)) {
            //         throw new AuraHandledException('Opportunity ID is required');
        //     }
        
        //     List<ProductWrapper> toInsert = new List<ProductWrapper>();
        //     List<ProductWrapper> toUpdate = new List<ProductWrapper>();
        
        //     if (!String.isBlank(dataList)) {
            //         try {
                //             toInsert = (List<ProductWrapper>) JSON.deserialize(dataList, List<ProductWrapper>.class);
            //         } catch (Exception e) {
                //             throw new AuraHandledException('Invalid insert data: ' + e.getMessage());
            //         }
        //     }
        
        //     if (!String.isBlank(updateList)) {
            //         try {
                //             toUpdate = (List<ProductWrapper>) JSON.deserialize(updateList, List<ProductWrapper>.class);
            //         } catch (Exception e) {
                //             throw new AuraHandledException('Invalid update data: ' + e.getMessage());
            //         }
        //     }
        
        //     if (toInsert.isEmpty() && toUpdate.isEmpty()) return;
        
        //     Id stdPricebookId = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1].Id;
        
        //     // CHANGE 2: Resolve MTS record type Id
        //     Id mtsRecordTypeId = null;
        //     if (isMTS == true) {
            //         List<RecordType> rtList = [
            //             SELECT Id FROM RecordType
            //             WHERE SObjectType = 'Product2'
            //             AND DeveloperName = 'MTS'
            //             LIMIT 1
            //         ];
            //         if (!rtList.isEmpty()) {
                //             mtsRecordTypeId = rtList[0].Id;
            //         }
        //     }
        
        //     // UPDATE existing OLIs
        //     if (!toUpdate.isEmpty()) {
            //         List<OpportunityLineItem> updateOliList = new List<OpportunityLineItem>();
            //         for (ProductWrapper w : toUpdate) {
                //             if (w.oliId == null) continue;
                //             if (w.qty == null || w.qty <= 0)
                //                 throw new AuraHandledException('Quantity must be greater than 0');
                //             if (w.unitPrice == null || w.unitPrice < 0)
                //                 throw new AuraHandledException('Unit price cannot be negative');
                
                //             // CHANGE 2: If no productId and isMTS — try resolving (informational only;
                //             // Salesforce does not allow changing PricebookEntryId after insert)
                //             if (w.productId == null && isMTS == true && mtsRecordTypeId != null) {
                    //                 resolveMTSProduct(w.core, w.conductor, mtsRecordTypeId);
                //             }
                
                //             // CHANGE 3: build OLI as variable so we can conditionally set new fields
                //             OpportunityLineItem updateOli = new OpportunityLineItem(
                //                 Id                  = w.oliId,
                //                 Quantity            = w.qty,
                //                 UnitPrice           = w.unitPrice,
                //                 Product_Discount__c = w.discount != null ? w.discount : 0,
                //                 Core__c             = w.core,
                //                 Conductor__c        = w.conductor
                //             );
                //             if (String.isNotBlank(w.coreIdentification)) {
                    //                 updateOli.Core_Identification__c = w.coreIdentification;
                //             }
                //             if (String.isNotBlank(w.shapeOfConductor)) {
                    //                 updateOli.Shape_of_Conductor__c = w.shapeOfConductor;
                //             }
                //             updateOliList.add(updateOli);
            //         }
            //         if (!updateOliList.isEmpty()) {
                //             try { update updateOliList; }
                //             catch (Exception e) { throw new AuraHandledException('Update failed: ' + e.getMessage()); }
            //         }
        //     }
        
        //     // INSERT new OLIs
        //     if (!toInsert.isEmpty()) {
            //         Opportunity opp = [SELECT Id, Pricebook2Id FROM Opportunity WHERE Id = :oppId LIMIT 1];
            //         if (opp.Pricebook2Id == null) {
                //             opp.Pricebook2Id = stdPricebookId;
                //             update opp;
            //         }
            
            //         Set<Id> productIds = new Set<Id>();
            //         for (ProductWrapper w : toInsert) {
                //             if (w.productId != null) productIds.add(w.productId);
            //         }
            
            //         // CHANGE 2: For MTS rows with no productId — resolve from MTS record type
            //         Map<String, Id> mtsProductMap = new Map<String, Id>();
            //         if (isMTS == true && mtsRecordTypeId != null) {
                //             for (ProductWrapper w : toInsert) {
                    //                 if (w.productId == null && String.isNotBlank(w.core) && String.isNotBlank(w.conductor)) {
                        //                     String comboKey = w.core + '|' + w.conductor;
                        //                     if (!mtsProductMap.containsKey(comboKey)) {
                            //                         Id resolved = resolveMTSProduct(w.core, w.conductor, mtsRecordTypeId);
                            //                         if (resolved != null) {
                                //                             mtsProductMap.put(comboKey, resolved);
                                //                             productIds.add(resolved);
                            //                         }
                        //                     }
                    //                 }
                //             }
            //         }
            
            //         Map<Id, PricebookEntry> productToPBE = new Map<Id, PricebookEntry>();
            //         for (PricebookEntry pbe : [
            //             SELECT Id, Product2Id
            //             FROM   PricebookEntry
            //             WHERE  Product2Id IN :productIds
            //             AND    Pricebook2Id = :stdPricebookId
            //             AND    IsActive = true
            //         ]) {
                //             productToPBE.put(pbe.Product2Id, pbe);
            //         }
            
            //         List<OpportunityLineItem> oliList = new List<OpportunityLineItem>();
            //         for (ProductWrapper w : toInsert) {
                //             // CHANGE 2: Resolve productId — use wrapper value or MTS lookup result
                //             Id resolvedProductId = w.productId;
                //             if (resolvedProductId == null && isMTS == true) {
                    //                 String comboKey = (w.core != null ? w.core : '') + '|' + (w.conductor != null ? w.conductor : '');
                    //                 resolvedProductId = mtsProductMap.get(comboKey);
                //             }
                
                //             if (resolvedProductId == null) continue;
                //             if (!productToPBE.containsKey(resolvedProductId)) continue;
                //             if (w.qty == null || w.qty <= 0)
                //                 throw new AuraHandledException('Quantity must be greater than 0');
                //             if (w.unitPrice == null || w.unitPrice < 0)
                //                 throw new AuraHandledException('Unit price cannot be negative');
                
                //             // CHANGE 3: build OLI as variable so we can conditionally set new fields
                //             OpportunityLineItem newOli = new OpportunityLineItem(
                //                 OpportunityId          = oppId,
                //                 PricebookEntryId       = productToPBE.get(resolvedProductId).Id,
                //                 Quantity               = w.qty,
                //                 UnitPrice              = w.unitPrice,
                //                 Product_Description__c = w.descriptionLong,
                //                 Product_Discount__c    = w.discount != null ? w.discount : 0,
                //                 Core__c                = w.core,
                //                 Conductor__c           = w.conductor,
                //                 ServiceDate            = Date.today()
                //             );
                //             if (String.isNotBlank(w.coreIdentification)) {
                    //                 newOli.Core_Identification__c = w.coreIdentification;
                //             }
                //             if (String.isNotBlank(w.shapeOfConductor)) {
                    //                 newOli.Shape_of_Conductor__c = w.shapeOfConductor;
                //             }
                //             oliList.add(newOli);
            //         }
            //         if (!oliList.isEmpty()) {
                //             try { insert oliList; }
                //             catch (Exception e) { throw new AuraHandledException('Insert failed: ' + e.getMessage()); }
            //         }
        //     }
    // }
    @AuraEnabled
    public static void saveOpportunityProducts(String oppId, String dataList, String updateList,String deleteList, Boolean isMTS) {
        
        if (String.isBlank(oppId)) {
            throw new AuraHandledException('Opportunity ID is required');
        }
        
        System.debug('=== saveOpportunityProducts START ===');
        System.debug('oppId: ' + oppId);
        System.debug('isMTS: ' + isMTS);
        System.debug('dataList: ' + dataList);
        System.debug('updateList: ' + updateList);
        
        List<Id> oliIdsToDelete = new List<Id>();
        
        if (!String.isBlank(deleteList)) {
            oliIdsToDelete = (List<Id>)JSON.deserialize(deleteList, List<Id>.class);
        }
        
        List<ProductWrapper> toInsert = new List<ProductWrapper>();
        List<ProductWrapper> toUpdate = new List<ProductWrapper>();
        
        if (!String.isBlank(dataList)) {
            try {
                toInsert = (List<ProductWrapper>) JSON.deserialize(dataList, List<ProductWrapper>.class);
            } catch (Exception e) {
                throw new AuraHandledException('Invalid insert data: ' + e.getMessage());
            }
        }
        
        if (!String.isBlank(updateList)) {
            try {
                toUpdate = (List<ProductWrapper>) JSON.deserialize(updateList, List<ProductWrapper>.class);
            } catch (Exception e) {
                throw new AuraHandledException('Invalid update data: ' + e.getMessage());
            }
        }
        
        System.debug('toInsert size: ' + toInsert.size());
        System.debug('toUpdate size: ' + toUpdate.size());
        
        if (toInsert.isEmpty() &&toUpdate.isEmpty() && oliIdsToDelete.isEmpty()) {
            System.debug('Nothing to process');
            return;
        }
        
        if (!oliIdsToDelete.isEmpty()) {
            
            delete [
        SELECT Id
        FROM OpportunityLineItem
        WHERE Id IN :oliIdsToDelete
    ];
        }
        
        //Id stdPricebookId = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1].Id;
        Id stdPricebookId = Test.isRunningTest()
    ? Test.getStandardPricebookId()
    : [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1].Id;
        System.debug('stdPricebookId: ' + stdPricebookId);
        
        Id mtsRecordTypeId = null;
        if (isMTS == true) {
            List<RecordType> rtList = [
            SELECT Id, DeveloperName FROM RecordType
            WHERE SObjectType = 'Product2'
            AND DeveloperName = 'MTS'
            LIMIT 1
        ];
            System.debug('MTS RecordType query result size: ' + rtList.size());
            if (!rtList.isEmpty()) {
                mtsRecordTypeId = rtList[0].Id;
                System.debug('mtsRecordTypeId: ' + mtsRecordTypeId);
            } else {
                System.debug('❌ NO MTS RecordType found on Product2 — DeveloperName=MTS does not exist!');
            }
        }
        
        // INSERT path
        if (!toInsert.isEmpty()) {
            Opportunity opp = [SELECT Id, Pricebook2Id FROM Opportunity WHERE Id = :oppId LIMIT 1];
            System.debug('Opp Pricebook2Id before: ' + opp.Pricebook2Id);
            if (opp.Pricebook2Id == null) {
                opp.Pricebook2Id = stdPricebookId;
                update opp;
                System.debug('Pricebook assigned to Opp');
            }
            
            Set<Id> productIds = new Set<Id>();
            for (ProductWrapper w : toInsert) {
                System.debug('INSERT wrapper — productId=' + w.productId
                    + ' | core=' + w.core
                    + ' | conductor=' + w.conductor
                    + ' | qty=' + w.qty
                    + ' | unitPrice=' + w.unitPrice);
                if (w.productId != null) productIds.add(w.productId);
            }
            
            // MTS resolution
            // Map<String, Id> mtsProductMap = new Map<String, Id>();
            // if (isMTS == true && mtsRecordTypeId != null) {
                //     for (ProductWrapper w : toInsert) {
                    //         if (w.productId == null && String.isNotBlank(w.core) && String.isNotBlank(w.conductor)) {
                        //             String comboKey = w.core + '|' + w.conductor;
                        //             System.debug('Trying MTS resolve for comboKey: ' + comboKey);
                        //             if (!mtsProductMap.containsKey(comboKey)) {
                            //                 Id resolved = resolveMTSProduct(w.core, w.conductor, mtsRecordTypeId);
                            //                 System.debug('resolveMTSProduct result for ' + comboKey + ': ' + resolved);
                            //                 if (resolved != null) {
                                //                     mtsProductMap.put(comboKey, resolved);
                                //                     productIds.add(resolved);
                            //                 } else {
                                //                     System.debug('❌ No MTS product found for core=' + w.core + ' conductor=' + w.conductor);
                                //                     // ── DEBUG: show what products DO exist under this RecordType
                                //                     List<Product2> debugProds = [
                                //                     SELECT Id, Name, Number_of_Core__c, Size_of_Conductor__c, IsActive
                                //                     FROM Product2
                                //                     WHERE RecordTypeId = :mtsRecordTypeId
                                //                     LIMIT 10
                                //                 ];
                                //                     System.debug('Sample MTS products in org (up to 10):');
                                //                     for (Product2 dp : debugProds) {
                                    //                         System.debug('  → Id=' + dp.Id
                                    //                             + ' | Name=' + dp.Name
                                    //                             + ' | Core=' + dp.Number_of_Core__c
                                    //                             + ' | Conductor=' + dp.Size_of_Conductor__c
                                    //                             + ' | IsActive=' + dp.IsActive);
                                //                     }
                            //                 }
                        //             }
                    //         }
                //     }
            // } else {
                //     System.debug('MTS resolve skipped — isMTS=' + isMTS + ' | mtsRecordTypeId=' + mtsRecordTypeId);
            // }
            // REPLACE the MTS resolution block inside INSERT path
            Map<String, Id> mtsProductMap = new Map<String, Id>();
            if (isMTS == true && mtsRecordTypeId != null) {
                // Resolve once — all MTS rows use the same catch-all product
                Id mtsSingleProductId = resolveMTSProduct(null, null, mtsRecordTypeId);
                System.debug('MTS catch-all productId: ' + mtsSingleProductId);
                
                if (mtsSingleProductId != null) {
                    for (ProductWrapper w : toInsert) {
                        if (w.productId == null && String.isNotBlank(w.core) && String.isNotBlank(w.conductor)) {
                            String comboKey = w.core + '|' + w.conductor;
                            mtsProductMap.put(comboKey, mtsSingleProductId);
                            productIds.add(mtsSingleProductId);
                        }
                    }
                } else {
                    System.debug('❌ No active MTS product found under MTS RecordType');
                }
            }
            
            System.debug('productIds to look up PBE: ' + productIds);
            
            Map<Id, PricebookEntry> productToPBE = new Map<Id, PricebookEntry>();
            for (PricebookEntry pbe : [
            SELECT Id, Product2Id
            FROM   PricebookEntry
            WHERE  Product2Id IN :productIds
            AND    Pricebook2Id = :stdPricebookId
            AND    IsActive = true
        ]) {
                productToPBE.put(pbe.Product2Id, pbe);
            }
            System.debug('productToPBE size: ' + productToPBE.size());
            System.debug('productToPBE keys: ' + productToPBE.keySet());
            
            List<OpportunityLineItem> oliList = new List<OpportunityLineItem>();
            for (ProductWrapper w : toInsert) {
                Id resolvedProductId = w.productId;
                if (resolvedProductId == null && isMTS == true) {
                    String comboKey = (w.core != null ? w.core : '') + '|' + (w.conductor != null ? w.conductor : '');
                    resolvedProductId = mtsProductMap.get(comboKey);
                    System.debug('Resolved productId from mtsProductMap for ' + comboKey + ': ' + resolvedProductId);
                }
                
                if (resolvedProductId == null) {
                    System.debug('❌ SKIPPED row — resolvedProductId is null | core=' + w.core + ' | conductor=' + w.conductor);
                    continue;
                }
                if (!productToPBE.containsKey(resolvedProductId)) {
                    System.debug('❌ SKIPPED row — no PricebookEntry found for productId=' + resolvedProductId);
                    continue;
                }
                
                System.debug('✅ Building OLI for productId=' + resolvedProductId + ' | qty=' + w.qty + ' | unitPrice=' + w.unitPrice);
                
                OpportunityLineItem newOli = new OpportunityLineItem(
                    OpportunityId          = oppId,
                PricebookEntryId       = productToPBE.get(resolvedProductId).Id,
                Quantity               = w.qty,
                UnitPrice              = w.unitPrice,
                ListPrice__c           = w.lp,
                Product_Description__c = w.descriptionLong,
                Product_Discount__c    = w.discount != null ? w.discount : 0,
                Core__c                = w.core,
                Conductor__c           = w.conductor,
                
                
                Business_Unit__c       = w.businessUnit,
                Product_Category__c    = w.productCategory,
                
                ServiceDate            = Date.today()
                    );
                if (String.isNotBlank(w.coreIdentification)) {
                    newOli.Core_Identification__c = w.coreIdentification;
                }
                if (String.isNotBlank(w.shapeOfConductor)) {
                    newOli.Shape_of_Conductor__c = w.shapeOfConductor;
                }
                oliList.add(newOli);
            }
            
            System.debug('oliList to insert: ' + oliList.size());
            if (!oliList.isEmpty()) {
                try {
                    insert oliList;
                    System.debug('✅ INSERT SUCCESS — ' + oliList.size() + ' OLIs inserted');
                } catch (Exception e) {
                    System.debug('❌ INSERT FAILED: ' + e.getMessage());
                    throw new AuraHandledException('Insert failed: ' + e.getMessage());
                }
            } else {
                System.debug('❌ oliList is empty — nothing inserted. Check resolvedProductId and PBE lookups above.');
            }
        }
        
        // UPDATE path (keep your existing update code, just add these two lines around it)
        if (!toUpdate.isEmpty()) {
            System.debug('UPDATE path — ' + toUpdate.size() + ' records');
            List<OpportunityLineItem> updateOliList = new List<OpportunityLineItem>();
            
            for (ProductWrapper w : toUpdate) {
                if (w.oliId == null) continue;
                if (w.qty == null || w.qty <= 0)
                    throw new AuraHandledException('Quantity must be greater than 0');
                if (w.unitPrice == null || w.unitPrice < 0)
                    throw new AuraHandledException('Unit price cannot be negative');
                
                OpportunityLineItem updateOli = new OpportunityLineItem(
                    Id                  = w.oliId,
                Quantity            = w.qty,
                UnitPrice           = w.unitPrice,
                ListPrice__c = w.lp,
                Product_Discount__c = w.discount != null ? w.discount : 0,
                Core__c             = w.core,
                Conductor__c        = w.conductor,
                Product_Description__c = w.descriptionLong
                    
                );
                if (String.isNotBlank(w.coreIdentification)) {
                    updateOli.Core_Identification__c = w.coreIdentification;
                }
                if (String.isNotBlank(w.shapeOfConductor)) {
                    updateOli.Shape_of_Conductor__c = w.shapeOfConductor;
                }
                updateOliList.add(updateOli);
            }
            
            if (!updateOliList.isEmpty()) {
                try {
                    update updateOliList;
                    System.debug('✅ UPDATE SUCCESS — ' + updateOliList.size() + ' OLIs updated');
                } catch (Exception e) {
                    System.debug('❌ UPDATE FAILED: ' + e.getMessage());
                    throw new AuraHandledException('Update failed: ' + e.getMessage());
                }
            }
        }
        
        //       Opportunity oppCheck = [
        //     SELECT Product_Lines_Check__c
        //     FROM Opportunity
        //     WHERE Id = :oppId
        //     LIMIT 1
        // ];
        
        // if (!oppCheck.Product_Lines_Check__c) {
            //     oppCheck.Product_Lines_Check__c = true;
            //     update oppCheck;
        // }
        
        Integer totalLineItemCount = [
    SELECT COUNT()
    FROM OpportunityLineItem
    WHERE OpportunityId = :oppId
];
        
        Opportunity oppToUpdate = [
    SELECT Product_Lines_Check__c, Total_Opportunity_Line_Item_Length__c ,  MTS_Created__c
    FROM Opportunity
    WHERE Id = :oppId
    LIMIT 1
];
        
        oppToUpdate.Total_Opportunity_Line_Item_Length__c = totalLineItemCount;
        
        if (!oppToUpdate.Product_Lines_Check__c) {
            oppToUpdate.Product_Lines_Check__c = true;
        }

        oppToUpdate.MTS_Created__c = true;
        
        update oppToUpdate;
        
        
    }
    
    // CHANGE 2: Helper — find a Product2 under MTS record type matching core + conductor
    // private static Id resolveMTSProduct(String core, String conductor, Id mtsRecordTypeId) {
        //     if (String.isBlank(core) || String.isBlank(conductor) || mtsRecordTypeId == null) return null;
        
        //     List<Product2> products = [
        //         SELECT Id
        //         FROM   Product2
        //         WHERE  RecordTypeId         = :mtsRecordTypeId
        //         AND    Number_of_Core__c    = :core
        //         AND    Size_of_Conductor__c = :conductor
        //         AND    IsActive             = true
        //         LIMIT  1
        //     ];
        
        //     if (products.isEmpty()) return null;
        //     return products[0].Id;
    // }
    // REPLACE the old resolveMTSProduct helper with this
    private static Id resolveMTSProduct(String core, String conductor, Id mtsRecordTypeId) {
        if (mtsRecordTypeId == null) return null;
        
        // MTS uses a single catch-all product — core/conductor are stored on OLI, not used to find product
        List<Product2> products = [
        SELECT Id
        FROM   Product2
        WHERE  RecordTypeId = :mtsRecordTypeId
        AND    IsActive     = true
        LIMIT  1
    ];
        
        if (products.isEmpty()) return null;
        return products[0].Id;
    }
    
    // ─── getOppDetails ────────────────────────────────────────────────────────
    @AuraEnabled(cacheable=true)
    public static Opportunity getOppDetails(Id oppId) {
        if (oppId == null) return null;
        return [SELECT Id, Name, Pricebook2Id FROM Opportunity WHERE Id = :oppId LIMIT 1];
    }
    
    // ─── getUserProfileName ───────────────────────────────────────────────────
    @AuraEnabled(cacheable=true)
    public static String getUserProfileName() {
        return [SELECT Profile.Name FROM User WHERE Id = :UserInfo.getUserId()].Profile.Name;
    }
    
    // ─── getOpportunityLineItems ──────────────────────────────────────────────
    @AuraEnabled(cacheable=true)
    public static List<OpportunityLineItem> getOpportunityLineItems(Id oppId) {
        return [
            SELECT Id,
                   Quantity,
                   UnitPrice,
                   Product_Description__c,
                   Description,
                   Product2Id,
                   Product2.Name,
                   Send_To_Technical__c,
                   Product2.Product_Category__c,
                   Product2.CONDUCTOR_TYPE_MATERIAL__c,
                   Core__c,
                   Conductor__c,
                   Product_Discount__c,
            	Business_Unit__c,
            Product_Category__c,
                   Core_Identification__c,
                   Shape_of_Conductor__c
            FROM   OpportunityLineItem
            WHERE  OpportunityId = :oppId
        ];
    }
    
    // ─── getFieldConfigBySelection ────────────────────────────────────────────
    // @AuraEnabled(cacheable=true)
    // public static List<FieldConfig> getFieldConfigBySelection(
    //     String businessUnit,
    // String productCategory
    // ) {
        //     if (String.isBlank(businessUnit) || String.isBlank(productCategory)) {
            //         return new List<FieldConfig>();
        //     }
        
        //     List<Product_Field_Config__mdt> configs = [
        //         SELECT API_Names__c, Field_Labels__c,
        //                Hidden_Fields_api__c, Hidden_Fields__c
        //         FROM   Product_Field_Config__mdt
        //         WHERE  Business_Unit__c    = :businessUnit
        //         AND    Product_Category__c = :productCategory
        //         LIMIT  1
        //     ];
        
        //     if (configs.isEmpty()
        //         || String.isBlank(configs[0].API_Names__c)
        //     || String.isBlank(configs[0].Field_Labels__c)) {
            //         return new List<FieldConfig>();
        //     }
        
        //     List<String> apis   = configs[0].API_Names__c.split(',');
        //     List<String> labels = configs[0].Field_Labels__c.split(',');
        
        //     List<FieldConfig> result = new List<FieldConfig>();
        
        //     // ── Section 1: description fields ────────────────────────────────────
        //     for (Integer i = 0; i < apis.size() && i < labels.size(); i++) {
            //         String apiName   = apis[i].trim();
            //         String labelName = labels[i].trim();
            //         if (!String.isBlank(apiName) && !String.isBlank(labelName)) {
                //             FieldConfig fc = new FieldConfig();
                //             fc.api      = apiName;
                //             fc.label    = labelName;
                //             fc.isHidden = false;
                //             result.add(fc);
            //         }
        //     }
        
        //     // ── Section 2: hidden fields (only if both columns are populated) ─────
        //     if (!String.isBlank(configs[0].Hidden_Fields_api__c)
        //     &&  !String.isBlank(configs[0].Hidden_Fields__c)) {
            
            //         List<String> hiddenApis   = configs[0].Hidden_Fields_api__c.split(',');
            //         List<String> hiddenLabels = configs[0].Hidden_Fields__c.split(',');
            
            //         for (Integer i = 0; i < hiddenApis.size() && i < hiddenLabels.size(); i++) {
                //             String apiName   = hiddenApis[i].trim();
                //             String labelName = hiddenLabels[i].trim();
                //             if (!String.isBlank(apiName) && !String.isBlank(labelName)) {
                    //                 FieldConfig fc = new FieldConfig();
                    //                 fc.api      = apiName;
                    //                 fc.label    = labelName;
                    //                 fc.isHidden = true;
                    //                 result.add(fc);
                //             }
            //         }
        //     }
        
        //     return result;
    // }
    @AuraEnabled(cacheable=true)
    public static List<FieldConfig> getFieldConfigBySelection(
        String businessUnit,
    String productCategory
    ) {
        if (String.isBlank(businessUnit) || String.isBlank(productCategory)) {
            return new List<FieldConfig>();
        }
        
        List<Product_Field_Config__mdt> configs = [
        SELECT API_Names__c, Field_Labels__c,
               Hidden_Fields_api__c, Hidden_Fields__c,
               X2nd_Dependency__c, X1st_Dependency__c   // ← ADD these two
        FROM   Product_Field_Config__mdt
        WHERE  Business_Unit__c    = :businessUnit
        AND    Product_Category__c = :productCategory
        LIMIT  1
    ];
        
        if (configs.isEmpty()
            || String.isBlank(configs[0].API_Names__c)
        || String.isBlank(configs[0].Field_Labels__c)) {
            return new List<FieldConfig>();
        }
        
        // The controlling field for ALL dynamic fields = 2nd Dependency from metadata
        String controllingField = configs[0].X2nd_Dependency__c != null
            ? configs[0].X2nd_Dependency__c.trim()
            : configs[0].X1st_Dependency__c?.trim();
        
        List<String> apis   = configs[0].API_Names__c.split(',');
        List<String> labels = configs[0].Field_Labels__c.split(',');
        
        List<FieldConfig> result = new List<FieldConfig>();
        
        // Section 1: visible description fields
        for (Integer i = 0; i < apis.size() && i < labels.size(); i++) {
            String apiName   = apis[i].trim();
            String labelName = labels[i].trim();
            if (!String.isBlank(apiName) && !String.isBlank(labelName)) {
                FieldConfig fc = new FieldConfig();
                fc.api              = apiName;
                fc.label            = labelName;
                fc.isHidden         = false;
                fc.controllingField = controllingField;  // ← SET
                result.add(fc);
            }
        }
        
        // Section 2: hidden fields
        if (!String.isBlank(configs[0].Hidden_Fields_api__c)
        &&  !String.isBlank(configs[0].Hidden_Fields__c)) {
            
            List<String> hiddenApis   = configs[0].Hidden_Fields_api__c.split(',');
            List<String> hiddenLabels = configs[0].Hidden_Fields__c.split(',');
            
            for (Integer i = 0; i < hiddenApis.size() && i < hiddenLabels.size(); i++) {
                String apiName   = hiddenApis[i].trim();
                String labelName = hiddenLabels[i].trim();
                if (!String.isBlank(apiName) && !String.isBlank(labelName)) {
                    FieldConfig fc = new FieldConfig();
                    fc.api              = apiName;
                    fc.label            = labelName;
                    fc.isHidden         = true;
                    fc.controllingField = controllingField;  // ← SET (hidden fields same dependency)
                    result.add(fc);
                }
            }
        }
        
        return result;
    }
    
    // ─── findMatchingProduct ──────────────────────────────────────────────────
    @AuraEnabled(cacheable=true)
    public static ProductWrapper findMatchingProduct(
        String conductorMaterial,
    String core,
    String conductor
    ) {
        List<Product2> products = [
            SELECT Id, Name
            FROM   Product2
            WHERE  CONDUCTOR_TYPE_MATERIAL__c = :conductorMaterial
            AND    Number_of_Core__c          = :core
            AND    Size_of_Conductor__c       = :conductor
            LIMIT  1
        ];
        
        if (products.isEmpty()) return null;
        
        Product2 p = products[0];
        Decimal unitPrice = 0;
        
        List<PricebookEntry> pbeList = [
            SELECT UnitPrice
            FROM   PricebookEntry
            WHERE  Product2Id            = :p.Id
            AND    Pricebook2.IsStandard = true
            AND    IsActive              = true
            LIMIT  1
        ];
        
        if (!pbeList.isEmpty()) {
            unitPrice = pbeList[0].UnitPrice;
        }
        
        ProductWrapper wrap = new ProductWrapper();
        wrap.productId   = p.Id;
        wrap.description = p.Name;
        wrap.unitPrice   = unitPrice;
        
        return wrap;
    }
@AuraEnabled(cacheable=true)
public static List<Product2> getProducts(String searchKey) {
    String likeKey = '%' + (String.isBlank(searchKey) ? '' : searchKey) + '%';
    return [
        SELECT Id, Name
        FROM Product2
        WHERE IsActive = true
        AND Name LIKE :likeKey
        LIMIT 200
    ];
}
    @AuraEnabled(cacheable=true)
public static Decimal getUnitPrice(Id productId) {

    List<PricebookEntry> pbeList = [
        SELECT UnitPrice
        FROM PricebookEntry
        WHERE Product2Id = :productId
        AND Pricebook2.IsStandard = true
        AND IsActive = true
        LIMIT 1
    ];

    if(pbeList.isEmpty()) {
        return 0;
    }

    return pbeList[0].UnitPrice;
}
}