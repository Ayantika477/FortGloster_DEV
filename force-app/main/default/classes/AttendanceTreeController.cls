/**
 * @description : Controller for Attendance Tree LWC to fetch and manage Daily Logs and related Visits.
 *                Provides functionalities for searching logs, updating visit distances,
 *                submitting logs for approval, and validating user access.
 * @author      : Pratik Mondal
 */

public with sharing class AttendanceTreeController {

    @AuraEnabled
    public static List<Daily_Log__c> getLogs(Date startDate, Date endDate, String searchKey){

        String searchFilter = '%' + (searchKey == null ? '' : searchKey) + '%';

        String query = 'SELECT Id, Name, Date__c, Day_In_Time__c, Day_Out_Time__c,Day_Out_KM__c,Updated_Total_KM__c, Total_KM__c, Status__c,' +
                       ' Submit__c, Integration_with_HRMS__c, Approval_Status__c, Owner.Name,' +
                       ' (SELECT Id, Name, Visit_Date__c,Type__c,' +
                       ' CheckIn_CMV__Account__r.Name,' +
                       ' CheckIn_Distance_KM__c, CheckOut_Distance_KM__c,' +
                       ' Adjusted_KM__c' +
                       ' FROM Visits__r)' +
                       ' FROM Daily_Log__c';
            
           
        // if(startDate != null && endDate != null){
        //     query += ' AND Date__c >= :startDate AND Date__c <= :endDate';
        // } else if(startDate != null){
        //     query += ' AND Date__c >= :startDate';
        // } else if(endDate != null){
        //     query += ' AND Date__c <= :endDate';
        // }

        List<String> conditions = new List<String>();

    //  SEARCH (to show all the logs)
    if(String.isNotBlank(searchKey)){
        conditions.add('Name LIKE :searchFilter');
    } 
    else {
        if(startDate != null){
            conditions.add('Date__c >= :startDate');
        }
        if(endDate != null){
            conditions.add('Date__c <= :endDate');
        }
    }

    // ADD WHERE ONLY IF CONDITIONS EXIST
    if(!conditions.isEmpty()){
        query += ' WHERE ' + String.join(conditions, ' AND ');
    }
            

        query += ' ORDER BY Date__c DESC';

        return Database.query(query);
    }

    //  BULK UPDATE 
    @AuraEnabled
    public static void updateAdjustedKM(List<CheckIn_CMV__Visit__c> visits){
        update visits;
    }
    
//     // SUBMIT (checkbox true)
// @AuraEnabled
// public static void submitLogs(List<Id> logIds){
//     List<Daily_Log__c> logs = [
//         SELECT Id, Submit__c
//         FROM Daily_Log__c
//         WHERE Id IN :logIds
//     ];

//     for(Daily_Log__c l : logs){
//         l.Submit__c = true;
//     }

//     //update logs;
// }

//  SUBMIT FOR APPROVAL

// SUBMIT FOR APPROVAL
@AuraEnabled
public static void submitForApproval(List<Id> logIds) {

    if (logIds == null || logIds.isEmpty()) {
        throw new AuraHandledException('No Daily Logs provided.');
    }

    // ------------------------------------------------------------
    // 1.Fetch the current logged-in user's manager using the WITHOUT SHARING helper
    // ------------------------------------------------------------
    User currentUser = new UserQueries().getCurrentUserWithManager();

    if (currentUser.ManagerId == null || currentUser.Manager.Email == null) {
        throw new AuraHandledException(
            'No manager is assigned to the current user or the manager does not have an email address.'
        );
    }

    // ------------------------------------------------------------
    // 2.Update Approval Status (Entry Criteria for Approval Process)
    // ------------------------------------------------------------
    List<Daily_Log__c> logsToUpdate = new List<Daily_Log__c>();
    for (Id logId : logIds) {
        logsToUpdate.add(new Daily_Log__c(
            Id = logId,
            Approval_Status__c = 'Submit for approval'
        ));
    }

    if (!logsToUpdate.isEmpty()) {
        update logsToUpdate;
    }

    // ------------------------------------------------------------
    // 3.Submit Records to the Approval Process
    // ------------------------------------------------------------
    List<Approval.ProcessSubmitRequest> requests = new List<Approval.ProcessSubmitRequest>();

    for (Id logId : logIds) {
        Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
        req.setObjectId(logId);
        req.setComments('Submitted from Attendance LWC');
        req.setProcessDefinitionNameOrId('Attendance_Approval_Process');
        req.setSubmitterId(UserInfo.getUserId());
        requests.add(req);
    }

    if (!requests.isEmpty()) {
        Approval.process(requests);
    }

    // ------------------------------------------------------------
    // 4.Query Daily Logs for Email Content
    // ------------------------------------------------------------
    List<Daily_Log__c> logs = [
        SELECT Id, Name, Total_Deviation_Percentage__c, Total_KM__c
        FROM Daily_Log__c
        WHERE Id IN :logIds
    ];

    // ------------------------------------------------------------
    //5.Prepare and Send Custom HTML Email to Manager
    // ------------------------------------------------------------
    List<Messaging.SingleEmailMessage> emailList = new List<Messaging.SingleEmailMessage>();

    for (Daily_Log__c log : logs) {

        String deviationValue = log.Total_Deviation_Percentage__c != null
            ? String.valueOf(log.Total_Deviation_Percentage__c.setScale(2))
            : '0.00';

        String htmlBody =
            'Hello ' + currentUser.Manager.Name + ',<br/><br/>' +
            'A record has been submitted for your approval.<br/><br/>' +
            '<b>Record Name:</b> ' + log.Name + '<br/>' +
            '<b>Deviation:</b> ' + deviationValue + '%<br/>' +
            '<b>Total KM:</b> ' + log.Total_KM__c + '<br/><br/>' +
            'Please review and approve or reject it.<br/><br/>' +
            'Thank You,<br/>' +
            '<b>Fort Gloster</b>';

        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
        mail.setToAddresses(new List<String>{ currentUser.Manager.Email });
        mail.setSubject('Attendance Came for Approval');
        mail.setHtmlBody(htmlBody);
        mail.setSaveAsActivity(false); // Required when sending to Users

        emailList.add(mail);
    }

    // Send Emails
    if (!emailList.isEmpty()) {
        Messaging.sendEmail(emailList);
    }
}

// @AuraEnabled
// public static void submitForApproval(List<Id> logIds){

//     // Update status first (your existing logic)
//     List<Daily_Log__c> logsToUpdate = new List<Daily_Log__c>();

//     for(Id logId : logIds){
//         logsToUpdate.add(new Daily_Log__c(
//             Id = logId,
//             Approval_Status__c = 'Submit for Approval'
//         ));
//     }

//     if(!logsToUpdate.isEmpty()){
//         update logsToUpdate;
//     }

//     // Now call Approval Process
//     List<Approval.ProcessSubmitRequest> requests = new List<Approval.ProcessSubmitRequest>();

//     for(Id logId : logIds){

//         Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
//         req.setObjectId(logId);

//         // Optional
//         req.setComments('Submitted from Attendance LWC');

//         // Optional (only if multiple processes exist)
//         req.setProcessDefinitionNameOrId('Attendance_Approval_Process');

//         requests.add(req);
//     }

//     if(!requests.isEmpty()){
//         Approval.process(requests);
//     }
// }
    
@AuraEnabled
public static void updateDeviation(List<Daily_Log__c> logs){
    update logs;
}
    
@AuraEnabled(cacheable=true)
public static Boolean isAllowedUser(){

    String profileName = [SELECT Profile.Name FROM User WHERE Id = :UserInfo.getUserId()].Profile.Name;

    return (profileName == 'System Administrator' || profileName == 'FG Sales');
}
    
    // ------------------------------------------------------------
    // Inner class to bypass sharing rules ONLY for querying User data
    // ------------------------------------------------------------
    private without sharing class UserQueries {
        public User getCurrentUserWithManager() {
            return [
                SELECT Id, Name, ManagerId, Manager.Name, Manager.Email
                FROM User
                WHERE Id = :UserInfo.getUserId()
                LIMIT 1
            ];
        }
    }
    
}