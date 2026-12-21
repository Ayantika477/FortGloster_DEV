public without sharing class BOMLeadConverter {

    @AuraEnabled
    public static void updateLeadAndLinkFiles(Id leadId, List<Id> documentIds){

        System.debug('===== START BOMLeadConverter =====');
        System.debug('Lead Id Received: ' + leadId);
        System.debug('Document IDs Received: ' + documentIds);

        try{
            // 1. Update Lead Path
            Lead ld = new Lead(
                Id = leadId,
                Lead_Path__c = 'Converted'
            );
            
            update ld;
            System.debug('Lead updated successfully');

            // 2. link the fetched Document IDs to the Lead
            if(documentIds != null && !documentIds.isEmpty()){
                List<ContentDocumentLink> linksToInsert = new List<ContentDocumentLink>();

                for(Id docId : documentIds){
                    ContentDocumentLink cdl = new ContentDocumentLink();
                    cdl.ContentDocumentId = docId;
                    cdl.LinkedEntityId = leadId; // Linking to Lead
                    cdl.ShareType = 'V';
                    cdl.Visibility = 'AllUsers';
                    
                    linksToInsert.add(cdl);
                }

                // Database.insert with false allows it to insert cleanly 
                // and skip any files that might already be linked.
                Database.insert(linksToInsert, false);
                
                System.debug('Files Explicitly Linked To Lead');
            }

        }
        catch(Exception e){
            System.debug('ERROR OCCURRED: ' + e.getMessage());
            System.debug('STACKTRACE: ' + e.getStackTraceString());

            throw new AuraHandledException(e.getMessage());
        }
    }
}