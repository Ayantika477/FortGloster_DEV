public with sharing class OpportunityFileUploadController {

    @AuraEnabled
    public static Id createInvoiceAndLinkFiles(Id opportunityId, List<Id> contentDocumentIds) {
        try {
            // Step 1: Create Invoice record linked to Opportunity
            Invoice__c invoice = new Invoice__c();
            invoice.Opportunity__c = opportunityId;
            insert invoice;

            // Step 2: Re-link uploaded ContentDocuments to the new Invoice record
            List<ContentDocumentLink> linksToInsert = new List<ContentDocumentLink>();

            for (Id docId : contentDocumentIds) {
                ContentDocumentLink link = new ContentDocumentLink();
                link.ContentDocumentId = docId;
                link.LinkedEntityId    = invoice.Id;
                link.ShareType         = 'V';
                link.Visibility        = 'AllUsers';
                linksToInsert.add(link);
            }

            if (!linksToInsert.isEmpty()) {
                insert linksToInsert;
            }

            return invoice.Id;

        } catch (Exception e) {
            throw new AuraHandledException('Error creating invoice: ' + e.getMessage());
        }
    }
}