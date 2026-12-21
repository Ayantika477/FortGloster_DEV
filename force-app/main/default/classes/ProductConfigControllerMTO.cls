// Pratik Mondal

public without sharing class ProductConfigControllerMTO {

    // ─────────────────────────────────────────────────────────────────────────
    // WRAPPERS
    // ─────────────────────────────────────────────────────────────────────────

    public class ProductWrapper {
        @AuraEnabled public String description;
        @AuraEnabled public String core;
        @AuraEnabled public String conductor;
        public ProductWrapper() {}
    }

    public class UpdateWrapper {
        @AuraEnabled public Id      id;
        @AuraEnabled public Decimal qty;
        @AuraEnabled public Decimal discount;
        public UpdateWrapper() {}
    }


    public class FileWrapper {
        @AuraEnabled public String  fileName;
        @AuraEnabled public String  base64Data;
        @AuraEnabled public String  contentType;
        @AuraEnabled public Integer section;     
        public FileWrapper() {}
    }

  



    // ─────────────────────────────────────────────────────────────────────────
    // GET SAVED OLIs — for Costing Team screen
    // ─────────────────────────────────────────────────────────────────────────

    @AuraEnabled
    public static List<OpportunityLineItem> getOpportunityProducts(Id oppId) {

        if (oppId == null) return new List<OpportunityLineItem>();

        if (!Schema.sObjectType.OpportunityLineItem.isAccessible()) {
            throw new AuraHandledException('No access to Opportunity Products');
        }

        return [
            SELECT Id, Description, Product_Description__c, Core__c, Conductor__c,
                   Quantity, UnitPrice, Discount
            FROM   OpportunityLineItem
            WHERE  OpportunityId        = :oppId
            AND    Send_To_Technical__c = true
            //WITH   SECURITY_ENFORCED
            ORDER BY CreatedDate ASC
        ];
    }

    // ─────────────────────────────────────────────────────────────────────────
    // UPDATE OLIs — Costing Team edits qty / discount
    // ─────────────────────────────────────────────────────────────────────────

    @AuraEnabled
    public static void updateOpportunityProducts(String dataList) {

        if (String.isBlank(dataList)) return;

        List<UpdateWrapper> wrapperList =
            (List<UpdateWrapper>) JSON.deserialize(dataList, List<UpdateWrapper>.class);

        if (wrapperList == null || wrapperList.isEmpty()) return;

        if (!Schema.sObjectType.OpportunityLineItem.isUpdateable()) {
            throw new AuraHandledException('No permission to update Opportunity Products');
        }

        List<OpportunityLineItem> toUpdate = new List<OpportunityLineItem>();
        for (UpdateWrapper w : wrapperList) {
            toUpdate.add(new OpportunityLineItem(
                Id       = w.id,
                Quantity = w.qty,
                Discount = w.discount
            ));
        }

        try {
            update toUpdate;
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // SAVE OPPORTUNITY PRODUCTS — called by Technical Team LWC
    // ─────────────────────────────────────────────────────────────────────────

    @AuraEnabled
    public static void saveOpportunityProducts(String oppId, String dataList) {

        System.debug('>>> oppId: '    + oppId);
        System.debug('>>> dataList: ' + dataList);

        if (String.isBlank(dataList)) return;

        // ── 1. Deserialize ──────────────────────────────────────────────────
        List<ProductWrapper> wrapperList =
            (List<ProductWrapper>) JSON.deserialize(dataList, List<ProductWrapper>.class);

        if (wrapperList == null || wrapperList.isEmpty()) return;

        if (!Schema.sObjectType.OpportunityLineItem.isCreateable()) {
            throw new AuraHandledException('No permission to create Opportunity Products');
        }

        // ── 2. Standard Pricebook ───────────────────────────────────────────
        Id stdPricebookId = [
            SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1
        ].Id;

        // ── 3. Opportunity ──────────────────────────────────────────────────
        Opportunity opp = [
            SELECT Id, Name, Costing_Member__c, Pricebook2Id
            FROM   Opportunity
            WHERE  Id = :oppId
            LIMIT  1
        ];

        if (opp.Pricebook2Id == null) {
            opp.Pricebook2Id = stdPricebookId;
            update opp;
        }

        // ── 4. Placeholder PricebookEntry ───────────────────────────────────
        List<PricebookEntry> mtoPBE = [
            SELECT Id
            FROM   PricebookEntry
            WHERE  Product2.Name = 'ALL MTO PRODUCTS'
            AND    Pricebook2Id  = :stdPricebookId
            AND    IsActive      = true
            LIMIT  1
        ];

        Id placeholderPBEId;

        if (!mtoPBE.isEmpty()) {
            placeholderPBEId = mtoPBE[0].Id;
        } else {
            List<PricebookEntry> fallback = [
                SELECT Id
                FROM   PricebookEntry
                WHERE  Pricebook2Id = :stdPricebookId
                AND    IsActive     = true
                LIMIT  1
            ];

            if (fallback.isEmpty()) {
                throw new AuraHandledException(
                    'No active products found in the Standard Pricebook. '
                    + 'Please create a product named "ALL MTO PRODUCTS" to proceed.'
                );
            }

            placeholderPBEId = fallback[0].Id;
            System.debug('>>> Using fallback PricebookEntry: ' + placeholderPBEId);
        }

        // ── 5. Build OLI list ───────────────────────────────────────────────
        List<OpportunityLineItem> oliList = new List<OpportunityLineItem>();

        for (ProductWrapper w : wrapperList) {
            oliList.add(new OpportunityLineItem(
                OpportunityId         = oppId,
                PricebookEntryId      = placeholderPBEId,
                Quantity              = 1,
                UnitPrice             = 0,
                Product_Description__c = w.description,
                Core__c               = w.core,
                Conductor__c          = w.conductor,
                Send_To_Technical__c  = true
            ));
        }

        // ── 6. Insert OLIs ──────────────────────────────────────────────────
        SObjectAccessDecision decision = Security.stripInaccessible(
            AccessType.CREATABLE, oliList
        );

        try {
            insert decision.getRecords();
            System.debug('>>> OLI insert successful: ' + oliList.size());
        } catch (Exception e) {
            System.debug('>>> OLI insert error: ' + e.getMessage());
            throw new AuraHandledException(e.getMessage());
        }

        // ── 7. Update Opportunity ───────────────────────────────────────────
        try {
            update new Opportunity(
                Id                   = oppId,
                Costing_Sub_Stage__c = 'Final Costing',
                Tech_Team_Tat_End__c = System.now(),
                MTO_created_by_Technical_Team__c = true
            );
        } catch (Exception e) {
            throw new AuraHandledException(
                'Products saved but Opportunity sub-stage update failed: ' + e.getMessage()
            );
        }

        // ── 8. Resolve Costing Team user from Opportunity field ─────────────
        Id costingUserId = opp.Costing_Member__c;

        if (costingUserId == null) {
            System.debug('>>> No Costing Member on Opportunity — skipping notifications.');
            return;
        }

        List<User> costingUsers = [
            SELECT Id, Email, Name
            FROM   User
            WHERE  Id       = :costingUserId
            AND    IsActive = true
            LIMIT  1
        ];

        if (costingUsers.isEmpty()) {
            System.debug('>>> Costing user inactive or missing — skipping notifications.');
            return;
        }

        User costingUser = costingUsers[0];

        // ── 9. Email body ───────────────────────────────────────────────────
        String emailBody =
              'Dear ' + costingUser.Name + ',\n\n'
            + 'The Technical Team has submitted products for Opportunity: '
            + opp.Name + '\n\n'
            + 'The Costing Sub Stage has been updated to "Final Costing".\n'
            + 'Supporting files have also been attached to the Opportunity.\n\n'
            + '──────────────────────────────────────────────────\n'
            + 'SUBMITTED PRODUCT DETAILS\n'
            + '──────────────────────────────────────────────────\n';

        Integer srNo = 1;
        for (ProductWrapper w : wrapperList) {
            emailBody +=
                  srNo + '. Description : ' + w.description + '\n'
                + '   Core        : ' + w.core             + '\n'
                + '   Conductor   : ' + w.conductor        + '\n\n';
            srNo++;
        }

        emailBody +=
              '──────────────────────────────────────────────────\n'
            + 'Please log in to Salesforce to review and complete the costing.\n\n'
            + 'Regards,\nTechnical Team (Automated Notification)';

        // ── 10. Send Email ──────────────────────────────────────────────────
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(new List<String>{ costingUser.Email });
        mail.setSubject('⚡ Action Required: Final Costing – ' + opp.Name);
        mail.setPlainTextBody(emailBody);
        mail.setSaveAsActivity(false);

        try {
            Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
            System.debug('>>> Email sent to: ' + costingUser.Email);
        } catch (Exception e) {
            System.debug('>>> Email error (non-critical): ' + e.getMessage());
        }

        // ── 11. Bell Notification ───────────────────────────────────────────
        List<CustomNotificationType> notifTypes = [
            SELECT Id
            FROM   CustomNotificationType
            WHERE  DeveloperName = 'Costing_Notification'
            LIMIT  1
        ];

        if (!notifTypes.isEmpty()) {
            try {
                Messaging.CustomNotification notif = new Messaging.CustomNotification();
                notif.setTitle('⚡ Final Costing Required – ' + opp.Name);
                notif.setBody(
                    wrapperList.size() + ' product(s) submitted. Please complete the costing.'
                );
                notif.setNotificationTypeId(notifTypes[0].Id);
                notif.setTargetId(oppId);
                notif.send(new Set<String>{ (String) costingUserId });
                System.debug('>>> Bell notification sent to: ' + costingUserId);
            } catch (Exception e) {
                System.debug('>>> Bell notification error (non-critical): ' + e.getMessage());
            }
        }
    }

    // ─────────────────────────────────────────────────────────────────────────
    // GET OPPORTUNITY DETAILS
    // ─────────────────────────────────────────────────────────────────────────

    @AuraEnabled(cacheable=true)
    public static Opportunity getOppDetails(Id oppId) {

        if (oppId == null) return null;

        if (!Schema.sObjectType.Opportunity.isAccessible()) {
            throw new AuraHandledException('No access to Opportunity');
        }

        return [
            SELECT Id, Name, Pricebook2Id
            FROM   Opportunity
            WHERE  Id = :oppId
            LIMIT  1
        ];
    }
    
    @AuraEnabled
public static void deleteFiles(List<Id> docIds) {

    if (docIds == null || docIds.isEmpty()) return;

    try {
        List<ContentDocument> docs = [
            SELECT Id
            FROM ContentDocument
            WHERE Id IN :docIds
        ];

        delete docs;

    } catch (Exception e) {
        throw new AuraHandledException('File delete failed: ' + e.getMessage());
    }
}
    
@AuraEnabled
public static void updateFileVisibility(List<Id> docIds, Id oppId) {

    Opportunity opp = [
        SELECT Id, Costing_Member__c
        FROM Opportunity
        WHERE Id = :oppId
        LIMIT 1
    ];

    // Opportunity Team
    List<OpportunityTeamMember> teamMembers = [
        SELECT UserId
        FROM OpportunityTeamMember
        WHERE OpportunityId = :oppId
    ];

    Set<Id> allowedUsers = new Set<Id>();

    // uploader
    allowedUsers.add(UserInfo.getUserId());

    // costing
    if (opp.Costing_Member__c != null) {
        allowedUsers.add(opp.Costing_Member__c);
    }

    // team
    for (OpportunityTeamMember tm : teamMembers) {
        allowedUsers.add(tm.UserId);
    }

    List<ContentDocumentLink> links = new List<ContentDocumentLink>();

    for (Id docId : docIds) {
        for (Id uid : allowedUsers) {
            links.add(new ContentDocumentLink(
                ContentDocumentId = docId,
                LinkedEntityId    = uid,
                ShareType         = 'V',
                Visibility        = 'AllUsers'
            ));
        }
    }

    insert links;
}

@AuraEnabled
public static Id createMTOUploadSession(Id oppId) {

    try {

        if (oppId == null) {
            throw new AuraHandledException(
                'Opportunity Id is required'
            );
        }

        List<Opportunity> oppList = [
            SELECT Id,
                   Costing_Member__c,
                   Costing_Member__r.Name
            FROM Opportunity
            WHERE Id = :oppId
            LIMIT 1
        ];

        if (oppList.isEmpty()) {
            throw new AuraHandledException(
                'Opportunity not found'
            );
        }

        Opportunity opp = oppList[0];

        Po_and_MTO_files__c uploadRecord =
            new Po_and_MTO_files__c();

        uploadRecord.Opportunity__c = opp.Id;
        uploadRecord.Technical_User__c = true;
        uploadRecord.Technical_User_Name__c = UserInfo.getUserId();
        uploadRecord.Uploaded_user_name__c = UserInfo.getName();
        uploadRecord.Uploaded_from__c = 'MTO Upload - Description & Weight';
        uploadRecord.Save_Clicked__c = false;

        if (
            opp.Costing_Member__c != null &&
            opp.Costing_Member__r != null
        ) {
            uploadRecord.Costing_Member_Name__c =
                opp.Costing_Member__r.Name;
        }

        insert uploadRecord;

        if (opp.Costing_Member__c != null) {

            Po_and_MTO_files__Share shareRec =
                new Po_and_MTO_files__Share();

            shareRec.ParentId =
                uploadRecord.Id;

            shareRec.UserOrGroupId =
                opp.Costing_Member__c;

            shareRec.AccessLevel = 'Read';

            insert shareRec;
        }

        return uploadRecord.Id;

    } catch (Exception e) {

        throw new AuraHandledException(
            'MTO upload session failed: '
            + e.getMessage()
        );
    }
}

@AuraEnabled
public static void deleteMTOUploadedFile(

    Id contentDocumentId,
    Id uploadSessionId
) {

    try {

        if (contentDocumentId == null) {
            return;
        }

        Integer remainingFiles = 0;

        if (uploadSessionId != null) {

            remainingFiles = [

                SELECT COUNT()
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :uploadSessionId
            ];
        }

        delete [
            SELECT Id
            FROM ContentDocument
            WHERE Id = :contentDocumentId
            LIMIT 1
        ];

        if (
            uploadSessionId != null &&
            remainingFiles == 1
        ) {

            delete [
                SELECT Id
                FROM Po_and_MTO_files__c
                WHERE Id = :uploadSessionId
                LIMIT 1
            ];
        }

    } catch (Exception e) {

        throw new AuraHandledException(
            e.getMessage()
        );
    }
}

@AuraEnabled
public static void cancelMTOUploadSession(
    Id uploadSessionId
) {

    try {

        if (uploadSessionId == null) {
            return;
        }

        List<ContentDocumentLink> links = [

            SELECT ContentDocumentId
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :uploadSessionId
        ];

        Set<Id> docIds = new Set<Id>();

        for (ContentDocumentLink link : links) {
            docIds.add(link.ContentDocumentId);
        }

        if (!docIds.isEmpty()) {

            delete [
                SELECT Id
                FROM ContentDocument
                WHERE Id IN :docIds
            ];
        }

        delete [
            SELECT Id
            FROM Po_and_MTO_files__c
            WHERE Id = :uploadSessionId
            LIMIT 1
        ];

    } catch (Exception e) {

        throw new AuraHandledException(
            e.getMessage()
        );
    }
}

@AuraEnabled
public static void markMTOUploadSaved(
    Id uploadSessionId
) {

    if (uploadSessionId == null) {
        return;
    }

    update new Po_and_MTO_files__c(
        Id = uploadSessionId,
        Save_Clicked__c = true
    );
}


}