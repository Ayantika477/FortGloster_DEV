public with sharing class OpportunityPOandMTOFileViewerController {

    /*
     * Wrapper
     */
    public class FileItemWrapper {
        @AuraEnabled public String fileName;
        @AuraEnabled public Id contentDocumentId;
        @AuraEnabled public String fileType;
        @AuraEnabled public String previewUrl;
        @AuraEnabled public String downloadUrl;
    }

    public class FileResponseWrapper {
       
        @AuraEnabled public List<FileItemWrapper> mtoFiles;

        public FileResponseWrapper() {
            
            mtoFiles = new List<FileItemWrapper>();
        }
    }

    /*
     * Main method
     */
    @AuraEnabled(cacheable=true)
    public static FileResponseWrapper getOpportunityFiles(
        Id opportunityId
    ) {

        FileResponseWrapper response =
            new FileResponseWrapper();

        try {

            if (opportunityId == null) {
                return response;
            }

            /*
             * Fetch accessible upload records only
             */
            List<Po_and_MTO_files__c> uploadRecords = [

                SELECT Id,
                       Uploaded_from__c
                FROM Po_and_MTO_files__c
                WHERE Opportunity__c = :opportunityId
                AND Uploaded_from__c IN (
                   
                    'MTO Upload - Description & Weight'
                )
            ];

            if (uploadRecords.isEmpty()) {
                return response;
            }

            Set<Id> recordIds = new Set<Id>();

            Map<Id, String> sourceMap =
                new Map<Id, String>();

            for (Po_and_MTO_files__c rec : uploadRecords) {

                recordIds.add(rec.Id);

                sourceMap.put(
                    rec.Id,
                    rec.Uploaded_from__c
                );
            }

            /*
             * Fetch linked files
             */
            List<ContentDocumentLink> links = [

                SELECT ContentDocumentId,
                       LinkedEntityId,
                       ContentDocument.Title,
                       ContentDocument.FileType
                FROM ContentDocumentLink
                WHERE LinkedEntityId IN :recordIds
            ];

            for (ContentDocumentLink link : links) {

                FileItemWrapper file =
                    new FileItemWrapper();

                file.fileName =
                    link.ContentDocument.Title;

                file.contentDocumentId =
                    link.ContentDocumentId;

                file.fileType =
                    link.ContentDocument.FileType;

                file.previewUrl =
                    '/lightning/r/ContentDocument/'
                    + link.ContentDocumentId
                    + '/view';

                file.downloadUrl =
                    '/sfc/servlet.shepherd/document/download/'
                    + link.ContentDocumentId;


              String source = sourceMap.get(link.LinkedEntityId);

if (source == 'MTO Upload - Description & Weight') {
    response.mtoFiles.add(file);
}
            }

            return response;

        } catch (Exception e) {

            throw new AuraHandledException(
                'Unable to fetch files: '
                + e.getMessage()
            );
        }
    }
}