/*
 * ------------------------------------------------------------
 * Class Name  : SendToManagerService
 * Created By  : Pratik Mondal
 * Description :
 * This class handles "Send to Manager" functionality.
 *
 * Features:
 * 1. Fetch logged-in user's Manager
 * 2. Update Opportunity for Manager dashboard tracking
 * 3. Share Opportunity record with Manager (for OWD Private)
 * 4. Fetch BOM file linked to Opportunity
 * 5. Send email to Manager with Opportunity & File link
 * ------------------------------------------------------------
 */

public without sharing class SendToManagerService {

    
    // MAIN METHOD (Called from LWC Quick Action)
    

    @AuraEnabled
    public static void sendToManager(Id oppId){

        System.debug('===== START Send To Manager =====');

        // Validate Opportunity Id
        if(oppId == null){
            throw new AuraHandledException('Opportunity Id is missing.');
        }

        System.debug('Opp Id from LWC: ' + oppId);

        
        // Get Current Logged-in User
        
        User currentUser = [
            SELECT Id, Name, ManagerId
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];

        System.debug('Current User: ' + currentUser);

        // Validate Manager
        if(currentUser.ManagerId == null){
            throw new AuraHandledException('No Manager assigned to current user.');
        }

       
        // Get Manager Details
       
        User manager = [
            SELECT Id, Name, Email
            FROM User
            WHERE Id = :currentUser.ManagerId
            LIMIT 1
        ];

        System.debug('Manager Details: ' + manager);

        // Validate Manager Email
        if(String.isBlank(manager.Email)){
            throw new AuraHandledException('Manager email is not available.');
        }

        
        // Get Opportunity
        
        Opportunity opp = [
            SELECT Id, Name
            FROM Opportunity
            WHERE Id = :oppId
            LIMIT 1
        ];

        System.debug('Opportunity: ' + opp);

        
        // Update Opportunity (for Manager Dashboard)
        
        opp.Sent_To_Manager__c = true;          
        opp.Sent_By__c = currentUser.Id;        
        opp.Manager__c = currentUser.ManagerId;
        opp.BOM_Owner__c= null; //new
        opp.Status__c= 'Pending'; //new

        update opp;

        System.debug('Opportunity updated for Manager Dashboard');

        
        // Share Opportunity with Manager 
    
        try{
            OpportunityShare share = new OpportunityShare();
            share.OpportunityId = opp.Id;
            share.UserOrGroupId = manager.Id;     
            share.OpportunityAccessLevel = 'Edit'; 

            insert share;

            System.debug('Opportunity shared with Manager USER');

        }catch(Exception e){
            System.debug('Sharing Error: ' + e.getMessage());
        }

       
        // Get Latest BOM File (SAFE QUERY)
       
        List<ContentDocumentLink> cdlList = [
            SELECT ContentDocumentId
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :oppId
            ORDER BY SystemModstamp DESC
            LIMIT 1
        ];

        Id contentDocumentId;

        if(!cdlList.isEmpty()){
            contentDocumentId = cdlList[0].ContentDocumentId;
        }

        System.debug('File Id: ' + contentDocumentId);

       
        // Prepare Links
      
        String baseUrl = URL.getOrgDomainUrl().toExternalForm();

        String oppLink = baseUrl + '/lightning/r/Opportunity/' + opp.Id + '/view';

        String fileLink = contentDocumentId != null 
            ? baseUrl + '/lightning/r/ContentDocument/' + contentDocumentId + '/view'
            : 'No File Available';

       
        // Send Email to Manager
        
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();

        mail.setToAddresses(new List<String>{ manager.Email });

        mail.setSubject('BOM Sent for Review');

        mail.setHtmlBody(
            'Hello ' + manager.Name + ',<br/><br/>' +
            '<b>' + currentUser.Name + '</b> has sent a BOM for your review.<br/><br/>' +
            '<b>Opportunity:</b> <a href="' + oppLink + '">Open Opportunity</a><br/><br/>' +
            '<b>BOM File:</b> ' + 
                (contentDocumentId != null 
                    ? '<a href="' + fileLink + '">Open File</a>' 
                    : 'No File Available'
                ) +
            '<br/><br/>Please review and take necessary action.'
        );

        Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });

        System.debug('Email sent to Manager Email: ' + manager.Email);

        System.debug('===== END Send To Manager =====');
    }
}