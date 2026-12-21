public with sharing class opportunityBoqTechDocumentController{
    @AuraEnabled 
    public static void updateDocumentType( Id contentVersionId, String documentType ) { 
        
        ContentVersion cv = [ SELECT Id FROM ContentVersion WHERE Id = :contentVersionId ]; 
        cv.Document_Type__c = documentType; 
        update cv; 
    } 

   @AuraEnabled
    public static void updateOpportunityFlag(Id oppId) {

          if (oppId == null) {
        throw new AuraHandledException('Opportunity Id is missing');
    }

        Opportunity opp = new Opportunity(
            Id = oppId,
            Checking_of_BOQ_Tech_Specification__c = true
        );

        update opp;
    }
    
    @AuraEnabled
	public static void deleteFiles(List<Id> docIds) {

    List<ContentDocument> docs =
    [
        SELECT Id
        FROM ContentDocument
        WHERE Id IN :docIds
    ];

    delete docs;
}

}