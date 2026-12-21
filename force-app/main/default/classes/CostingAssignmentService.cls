public without sharing class CostingAssignmentService {
    
    // =========================
    // INPUT FOR FLOW
    // =========================
    public class Request {
        @InvocableVariable(required=true)
        public Id opportunityId;
    }
    
    // =========================
    // OUTPUT FOR FLOW
    // =========================
    public class Response {
        @InvocableVariable public Boolean isSuccess;
        @InvocableVariable public String message;
        @InvocableVariable public Id assignedUserId;
    }
    
    // =========================
    // FLOW ENTRY METHOD
    // =========================
    @InvocableMethod(label='Assign Costing Team')
    public static List<Response> assignFromFlow(List<Request> requests){
        
        List<Response> responses = new List<Response>();
        
        for(Request req : requests){
            Response res = new Response();
            
            try {
                res = processAssignment(req.opportunityId);
            }
            catch(Exception e){
                res.isSuccess = false;
                res.message = 'Error: ' + e.getMessage();
                System.debug('ERROR in Flow Entry: ' + e.getMessage());
            }
            
            responses.add(res);
        }
        return responses;
    }
    
    // =========================
    // MAIN LOGIC
    // =========================
    public static Response processAssignment(Id oppId){
        
        Response res = new Response();
        
        System.debug('START Assignment for Opp: ' + oppId);
        
        if(oppId == null){
            res.isSuccess = false;
            res.message = 'Opportunity Id is NULL';
            return res;
        }
        
        // Get next user (Round Robin)
        Id userId = getNextCostingUser();
        
        if(userId == null){
            res.isSuccess = false;
            res.message = 'No users found in FG_Costing_Team group';
            System.debug(res.message);
            return res;
        }
        
        System.debug('User selected: ' + userId);
        
        // Share Opportunity
        //shareOpportunity(oppId, userId);
        
        // =========================
        // SECURITY: Check READ access before SOQL
        // =========================
        List<ContentDocumentLink> links = new List<ContentDocumentLink>();
        
        if(Schema.sObjectType.ContentDocumentLink.isAccessible()){
            links = [
                SELECT ContentDocumentId
                FROM ContentDocumentLink
                WHERE LinkedEntityId = :oppId
            ];
        } else {
            System.debug('No READ access to ContentDocumentLink');
        }
        
        System.debug('Files count: ' + links.size());
        
        // Share Files
        // for(ContentDocumentLink cdl : links){
        //     shareFile(cdl.ContentDocumentId, userId);
        // }
        
        res.isSuccess = true;
        res.assignedUserId = userId;
        res.message = 'Assignment Successful';
        
        return res;
    }
    
    // =========================
    // ROUND ROBIN LOGIC
    // =========================
    public static Id getNextCostingUser(){
        
        List<Id> userIds = new List<Id>();
        
        // =========================
        // SECURITY: Check READ access before SOQL
        // =========================
        if(!Schema.sObjectType.Group.isAccessible()){
            System.debug('No access to Group object');
            return null;
        }
        
        List<Group> groups = [
            SELECT Id 
            FROM Group 
            WHERE DeveloperName = 'FG_Costing_Team'
            LIMIT 1
        ];
        
        if(groups.isEmpty()){
            System.debug('Group not found');
            return null;
        }
        
        Group g = groups[0];
        
        // =========================
        // SECURITY: Check GroupMember access
        // =========================
        if(!Schema.sObjectType.GroupMember.isAccessible()){
            System.debug('No access to GroupMember');
            return null;
        }
        
        // Fetch ONLY ACTIVE users from group (avoid Flow failure)
        for(GroupMember gm : [SELECT UserOrGroupId, UserOrGroup.IsActive FROM GroupMember WHERE GroupId = :g.Id]){
            if(
                String.valueOf(gm.UserOrGroupId).startsWith('005') &&
                gm.UserOrGroup.IsActive
            ){
                userIds.add(gm.UserOrGroupId);
            }
        }
        
        // Debug only useful info
        System.debug('Active users found: ' + userIds.size());
        
        if(userIds.isEmpty()){
            System.debug('No users inside group');
            return null;
        }
        
        // Get org default (Hierarchy Custom Setting)
        Costing_Assignment__c cs = Costing_Assignment__c.getOrgDefaults();
        
        
        Integer index = 0;
        
        if(cs != null && cs.Last_Assigned_User__c != null){
            Integer lastIndex = userIds.indexOf(cs.Last_Assigned_User__c);
            if(lastIndex != -1 && lastIndex < userIds.size()-1){
                index = lastIndex + 1;
            }
        }
        
        Id nextUser = userIds[index];
        
        // =========================
        // SECURITY: Check UPSERT permission
        // =========================
        
        System.debug('Can Update CS = ' +Schema.sObjectType.Costing_Assignment__c.isUpdateable());

System.debug('Can Read CS = ' +Schema.sObjectType.Costing_Assignment__c.isAccessible());
        
        if(cs == null){
    cs = new Costing_Assignment__c();
}
System.debug('Updating CS with User = ' + nextUser);
cs.Last_Assigned_User__c = nextUser;
upsert cs;
System.debug('CS Updated Successfully: ' + cs);
        
        System.debug('Next User: ' + nextUser);
        
        return nextUser;
    }
    
    // =========================
    // SHARE OPPORTUNITY
    // =========================
    /*public static void shareOpportunity(Id oppId, Id userId){
        
        OpportunityShare share = new OpportunityShare();
        share.OpportunityId = oppId;
        share.UserOrGroupId = userId;
        share.OpportunityAccessLevel = 'Edit';
        
        // SECURITY: Check CREATE permission
        if(Schema.sObjectType.OpportunityShare.isCreateable()){
            try{
                insert share;
                System.debug('Opportunity shared');
            } catch(Exception e){
                System.debug('Share failed: ' + e.getMessage());
            }
        } else {
            System.debug('No CREATE access on OpportunityShare');
        }
    }*/
    
    // =========================
    // SHARE FILE
    // =========================
    /*public static void shareFile(Id contentDocumentId, Id userId){
        
        if(contentDocumentId == null){
            return;
        }
        
        ContentDocumentLink cdl = new ContentDocumentLink();
        cdl.ContentDocumentId = contentDocumentId;
        cdl.LinkedEntityId = userId;
        cdl.ShareType = 'V';
        cdl.Visibility = 'AllUsers';
        
        // SECURITY: Check CREATE permission
        if(Schema.sObjectType.ContentDocumentLink.isCreateable()){
            try{
                insert cdl;
            } catch(Exception e){
                System.debug('File share failed: ' + e.getMessage());
            }
        } else {
            System.debug('No CREATE access on ContentDocumentLink');
        }
    }*/
}