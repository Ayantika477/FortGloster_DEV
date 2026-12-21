public with sharing class OpportunityPOUploadController {

    /*
     *save logic
     */
    @AuraEnabled
    public static String updateOpportunityAfterUpload(Id opportunityId) {

        try {

            if (opportunityId == null) {

                throw new AuraHandledException(
                    'Opportunity Id is required'
                );
            }

          List<Opportunity> oppList = [

    SELECT Id,
           Name,
           Costing_Member__c,
           Costing_Member__r.Name
    FROM Opportunity
    WHERE Id = :opportunityId
    LIMIT 1
];

if (oppList.isEmpty()) {

    throw new AuraHandledException(
        'Opportunity not found'
    );
}

Opportunity opp = oppList[0];

           
            opp.Negotiation_Sub_Stage__c ='PO upload';
            opp.Win_Percentage__c = 99;
            opp.StageName = 'Order Request';
            opp.Order_Created__c = true;

            update opp;

          
            if (opp.Costing_Member__c != null) {

                List<User> users = [

                    SELECT Id,
                           Name,
                           Email,
                           IsActive

                    FROM User

                    WHERE Id = :opp.Costing_Member__c
                    AND IsActive = true

                    LIMIT 1
                ];

                if (!users.isEmpty()) {

                    User costingUser = users[0];

                    /*
                     * EMAIL
                     */
                    if (!String.isBlank(
                        costingUser.Email
                    )) {

                        try {

                            Messaging.SingleEmailMessage mail =
                                new Messaging.SingleEmailMessage();

                            mail.setToAddresses(
                                new List<String>{
                                    costingUser.Email
                                }
                            );

                            mail.setSubject(
                                'Order File Uploaded - '
                                + opp.Name
                            );

                            mail.setPlainTextBody(

                                'Hello '
                                + costingUser.Name
                                + ',\n\n'

                                + 'Order files have been uploaded '
                                + 'for Opportunity: '
                                + opp.Name
                                + '.\n\n'

                                + 'Please review the uploaded files '
                                + 'in Salesforce.\n\n'

                                + 'Regards,\n'
                                + 'Fort Gloster'
                            );

                            mail.setSaveAsActivity(false);

                            Messaging.sendEmail(
                                new List<
                                    Messaging.SingleEmailMessage
                                >{ mail }
                            );

                        } catch (Exception e) {

                            System.debug(
                                '>>> Email Error: '
                                + e.getMessage()
                            );
                        }
                    }

                    /*
                     * Notification
                     */
                    sendCustomNotification(
                        costingUser.Id,
                        opp.Id,
                        opp.Name
                    );
                }
            }

            return 'Success';

        } catch (Exception e) {

            throw new AuraHandledException(
                'Error: ' + e.getMessage()
            );
        }
    }

// @AuraEnabled
// public static String updateOpportunityAfterUpload(Id opportunityId) {

//     try {

//         if (opportunityId == null) {
//             throw new AuraHandledException(
//                 'Opportunity Id is required'
//             );
//         }

//         // DEBUG 1: who is running this, and do they have Modify All Data?
//         System.debug('>>> Running User Id: ' + UserInfo.getUserId());
//         System.debug('>>> Running User Profile: ' + UserInfo.getProfileId());

//         // DEBUG 2: is the record currently locked, right now, at this exact moment?
//         Boolean isLockedNow = Approval.isLocked(opportunityId);
//         System.debug('>>> Approval.isLocked(opportunityId) = ' + isLockedNow);

//         // DEBUG 3: check ALL approval process instances on this record,
//         // not just the one you think ran. A second pending approval
//         // process is the most common cause of "locked even after approval".
//         List<ProcessInstance> piList = [
//             SELECT Id, Status, TargetObjectId, ProcessDefinition.Name
//             FROM ProcessInstance
//             WHERE TargetObjectId = :opportunityId
//             ORDER BY CreatedDate DESC
//         ];

//         for (ProcessInstance pi : piList) {
//             System.debug(
//                 '>>> ProcessInstance: ' + pi.ProcessDefinition.Name +
//                 ' | Status: ' + pi.Status +
//                 ' | Id: ' + pi.Id
//             );
//         }

//         List<Opportunity> oppList = [
//             SELECT Id,
//                    Name,
//                    Costing_Member__c,
//                    Costing_Member__r.Name
//             FROM Opportunity
//             WHERE Id = :opportunityId
//             LIMIT 1
//         ];

//         if (oppList.isEmpty()) {
//             throw new AuraHandledException(
//                 'Opportunity not found'
//             );
//         }

//         Opportunity opp = oppList[0];

//         // DEBUG 4: if it's still locked here, try to unlock and log the result
//         // explicitly, rather than letting the update fail silently into a
//         // generic ENTITY_IS_LOCKED message.
//         if (isLockedNow) {

//             System.debug('>>> Record reported as LOCKED. Attempting Approval.unlock()...');

//             try {
//                 Approval.UnlockResult unlockResult = Approval.unlock(opp);

//                 System.debug('>>> Unlock success? ' + unlockResult.isSuccess());

//                 if (!unlockResult.isSuccess()) {
//                     for (Database.Error err : unlockResult.getErrors()) {
//                         System.debug('>>> Unlock error: ' + err.getStatusCode() + ' - ' + err.getMessage());
//                     }
//                 }

//             } catch (Exception unlockEx) {
//                 // This catches permission errors, e.g. running user lacks
//                 // "Modify All Data" or isn't a delegated approver.
//                 System.debug('>>> Approval.unlock() threw: ' + unlockEx.getMessage());
//             }
//         }

//         opp.Negotiation_Sub_Stage__c = 'PO upload';
//         opp.Win_Percentage__c = 99;
//         opp.StageName = 'Order Request';

//         // DEBUG 5: confirm lock status again immediately before the DML,
//         // right at the point of failure.
//         System.debug('>>> Lock status immediately before update: ' + Approval.isLocked(opp.Id));

//         update opp;

//         System.debug('>>> Update succeeded.');

//         if (opp.Costing_Member__c != null) {

//             List<User> users = [
//                 SELECT Id, Name, Email, IsActive
//                 FROM User
//                 WHERE Id = :opp.Costing_Member__c
//                 AND IsActive = true
//                 LIMIT 1
//             ];

//             if (!users.isEmpty()) {

//                 User costingUser = users[0];

//                 if (!String.isBlank(costingUser.Email)) {

//                     try {

//                         Messaging.SingleEmailMessage mail =
//                             new Messaging.SingleEmailMessage();

//                         mail.setToAddresses(
//                             new List<String>{ costingUser.Email }
//                         );

//                         mail.setSubject(
//                             'Order File Uploaded - ' + opp.Name
//                         );

//                         mail.setPlainTextBody(
//                             'Hello ' + costingUser.Name + ',\n\n'
//                             + 'Order files have been uploaded '
//                             + 'for Opportunity: ' + opp.Name + '.\n\n'
//                             + 'Please review the uploaded files '
//                             + 'in Salesforce.\n\n'
//                             + 'Regards,\n'
//                             + 'Fort Gloster'
//                         );

//                         mail.setSaveAsActivity(false);

//                         Messaging.sendEmail(
//                             new List<Messaging.SingleEmailMessage>{ mail }
//                         );

//                     } catch (Exception e) {
//                         System.debug('>>> Email Error: ' + e.getMessage());
//                     }
//                 }

//                 sendCustomNotification(
//                     costingUser.Id,
//                     opp.Id,
//                     opp.Name
//                 );
//             }
//         }

//         return 'Success';

//     } catch (Exception e) {

//         // DEBUG 6: log the full stack trace, not just getMessage(),
//         // so you can see the exact line and exception type.
//         System.debug('>>> EXCEPTION TYPE: ' + e.getTypeName());
//         System.debug('>>> EXCEPTION MESSAGE: ' + e.getMessage());
//         System.debug('>>> EXCEPTION LINE: ' + e.getLineNumber());
//         System.debug('>>> EXCEPTION STACK TRACE: ' + e.getStackTraceString());

//         throw new AuraHandledException(
//             'Error: ' + e.getMessage()
//         );
//     }
// }

    /*
     * Delete uploaded file
     */
@AuraEnabled
public static void deleteUploadedFile(Id contentDocumentId) {

    try {

        if (contentDocumentId == null) {
            return;
        }

        delete [
    SELECT Id
    FROM ContentDocument
    WHERE Id = :contentDocumentId
    LIMIT 1
];

     

    } catch (Exception e) {

        throw new AuraHandledException(
            e.getMessage()
        );
    }
}


    /*
     * notification logic 
     */
    private static void sendCustomNotification(

        Id userId,
        Id oppId,
        String oppName
    ) {

        try {

            if (userId == null ||
                oppId == null) {
                return;
            }

            List<CustomNotificationType> notifTypes = [

                SELECT Id

                FROM CustomNotificationType

                WHERE DeveloperName =
                    'Costing_Notification'

                LIMIT 1
            ];

            if (notifTypes.isEmpty()) {
                return;
            }

            Messaging.CustomNotification notif =
                new Messaging.CustomNotification();

            notif.setTitle(
                'Order Request Created'
            );

            notif.setBody(
                'Order Created for Opportunity: '
                + oppName
            );

            notif.setNotificationTypeId(
                notifTypes[0].Id
            );

            notif.setTargetId(oppId);

            notif.send(
                new Set<String>{ userId }
            );

        } catch (Exception e) {

            System.debug(
                'Notification Error: '
                + e.getMessage()
            );
        }
    }
}