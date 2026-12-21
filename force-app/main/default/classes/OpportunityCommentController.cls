public with sharing class OpportunityCommentController {

    @AuraEnabled
    public static void saveComment(String recordId, String comment) {
        
        // Fetch existing opportunity
        Opportunity opp = [
            SELECT Id, Comments__c 
            FROM Opportunity 
            WHERE Id = :recordId 
            LIMIT 1
        ];

        // Append new comment with timestamp
        String timestamp = System.now().format('dd/MM/yyyy HH:mm');
        String newComment = timestamp + ' - ' + comment;

        if (opp.Comments__c != null) {
            opp.Comments__c = opp.Comments__c + '\n' + newComment;
        } else {
            opp.Comments__c = newComment;
        }

        update opp;
    }
}