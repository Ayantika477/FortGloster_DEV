public without sharing class ManagerReassignmentService {

    @AuraEnabled
    public static void reassign(Id oppId, Id newUserId){

        System.debug('===== START Manager Reassignment =====');
        System.debug('Input OppId: ' + oppId);
        System.debug('Input NewUserId: ' + newUserId);

        try{

            if(oppId == null || newUserId == null){
                throw new AuraHandledException('Invalid input');
            }

            // -----------------------------------------
            // Fetch Opportunity
            // -----------------------------------------
            Opportunity opp;

            try{
                opp = [
                    SELECT Id, BOM_Owner__c
                    FROM Opportunity
                    WHERE Id = :oppId
                    LIMIT 1
                ];
                System.debug('Fetched Opportunity: ' + opp);

            }catch(Exception e){
                System.debug('ERROR fetching Opportunity: ' + e.getMessage());
                throw e;
            }

            Id oldUserId = opp.BOM_Owner__c;

            System.debug('Old User Id: ' + oldUserId);
            System.debug('New User Id: ' + newUserId);

            // -----------------------------------------
            // Update BOM Owner
            // -----------------------------------------
            try{
                opp.BOM_Owner__c = newUserId;
                opp.Status__c = 'Reassigned'; //new
                update opp;
                System.debug('BOM Owner Updated Successfully');

            }catch(Exception e){
                System.debug('ERROR updating Opportunity: ' + e.getMessage());
                throw e;
            }

            // -----------------------------------------
            // REMOVE OLD USER ACCESS
            // -----------------------------------------
            if(oldUserId != null){

                try{
                    List<OpportunityShare> oldShares = [
                        SELECT Id
                        FROM OpportunityShare
                        WHERE OpportunityId = :oppId
                        AND UserOrGroupId = :oldUserId
                    ];

                    System.debug('Old Shares Found: ' + oldShares.size());

                    if(!oldShares.isEmpty()){
                        delete oldShares;
                        System.debug('Old user access removed');
                    }

                }catch(Exception e){
                    System.debug('ERROR removing old shares: ' + e.getMessage());
                }
            }

            // -----------------------------------------
            // ADD NEW USER ACCESS
            // -----------------------------------------
            try{
                OpportunityShare newShare = new OpportunityShare();
                newShare.OpportunityId = oppId;
                newShare.UserOrGroupId = newUserId;
                newShare.OpportunityAccessLevel = 'Edit';

                insert newShare;

                System.debug('New user access granted');

            }catch(Exception e){
                System.debug('ERROR inserting new share: ' + e.getMessage());
            }

            // -----------------------------------------
            // FETCH FILE
            // -----------------------------------------
            Id contentDocumentId;

            try{
                List<ContentDocumentLink> files = [
                    SELECT ContentDocumentId
                    FROM ContentDocumentLink
                    WHERE LinkedEntityId = :oppId
                    ORDER BY SystemModstamp DESC
                    LIMIT 1
                ];

                if(!files.isEmpty()){
                    contentDocumentId = files[0].ContentDocumentId;
                }

                System.debug('File Id: ' + contentDocumentId);

            }catch(Exception e){
                System.debug('ERROR fetching file: ' + e.getMessage());
            }

            // -----------------------------------------
            // REMOVE OLD FILE ACCESS
            // -----------------------------------------
            if(oldUserId != null && contentDocumentId != null){

                try{
                    List<ContentDocumentLink> oldFileLinks = [
                        SELECT Id
                        FROM ContentDocumentLink
                        WHERE ContentDocumentId = :contentDocumentId
                        AND LinkedEntityId = :oldUserId
                    ];

                    System.debug('Old File Links: ' + oldFileLinks.size());

                    if(!oldFileLinks.isEmpty()){
                        delete oldFileLinks;
                        System.debug('Old file access removed');
                    }

                }catch(Exception e){
                    System.debug('ERROR removing old file access: ' + e.getMessage());
                }
            }

            // -----------------------------------------
            // ADD NEW FILE ACCESS
            // -----------------------------------------
            if(contentDocumentId != null){

                try{
                    ContentDocumentLink newFile = new ContentDocumentLink();
                    newFile.ContentDocumentId = contentDocumentId;
                    newFile.LinkedEntityId = newUserId;
                    newFile.ShareType = 'V';

                    insert newFile;

                    System.debug('New file access granted');

                }catch(Exception e){
                    System.debug('ERROR sharing file: ' + e.getMessage());
                }
            }

            // -----------------------------------------
            // SEND EMAIL
            // -----------------------------------------
            try{
                sendEmail(newUserId, oppId, contentDocumentId);
                System.debug('Email method executed');

            }catch(Exception e){
                System.debug('ERROR sending email: ' + e.getMessage());
            }

        }catch(Exception ex){
            System.debug('FATAL ERROR: ' + ex.getMessage());
            System.debug('STACK TRACE: ' + ex.getStackTraceString());

            throw new AuraHandledException(ex.getMessage());
        }

        System.debug('===== END Manager Reassignment =====');
    }


    // EMAIL METHOD
    public static void sendEmail(Id userId, Id oppId, Id contentDocumentId){

        System.debug('Entering sendEmail');

        User u = [
            SELECT Id, Name
            FROM User
            WHERE Id = :userId
            LIMIT 1
        ];

        System.debug('Email User: ' + u);

        String baseUrl = URL.getOrgDomainUrl().toExternalForm();

        String oppLink = baseUrl + '/lightning/r/Opportunity/' + oppId + '/view';

        String fileLink = contentDocumentId != null
            ? baseUrl + '/lightning/r/ContentDocument/' + contentDocumentId + '/view'
            : 'No File Available';

        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();

        mail.setTargetObjectId(userId);
        mail.setSaveAsActivity(false);

        mail.setSubject('Opportunity Reassigned');

        mail.setHtmlBody(
            'Hello ' + u.Name + ',<br/><br/>' +
            'An Opportunity has been reassigned to you.<br/><br/>' +
            '<b>Opportunity:</b> <a href="' + oppLink + '">Open Opportunity</a><br/><br/>' +
            '<b>BOM File:</b> ' +
                (contentDocumentId != null 
                    ? '<a href="' + fileLink + '">Open File</a>' 
                    : 'No File Available'
                )
        );

        Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });

        System.debug('Email sent successfully');
    }
}