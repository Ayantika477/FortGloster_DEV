public without sharing class TechTeamAssignmentService {

    // =========================
    // INPUT FROM FLOW
    // =========================
    public class Request {
        @InvocableVariable(required=true)
        public List<Id> activeUserIds;
    }

    // =========================
    // OUTPUT TO FLOW
    // =========================
    public class Response {
        @InvocableVariable public Id assignedUserId;
        @InvocableVariable public String message;
        @InvocableVariable public Boolean isSuccess;
    }

    // =========================
    // FLOW ENTRY
    // =========================
    @InvocableMethod(label='Assign Tech Team User')
    public static List<Response> assignTechUser(List<Request> requests){

        List<Response> responses = new List<Response>();

        for(Request req : requests){

            Response res = new Response();

            try{
                res = processRoundRobin(req.activeUserIds);
            }catch(Exception e){
                res.isSuccess = false;
                res.message = 'Error: ' + e.getMessage();
                System.debug('ERROR: ' + e.getMessage());
            }

            responses.add(res);
        }

        return responses;
    }

    // =========================
    // ROUND ROBIN LOGIC
    // =========================
    public static Response processRoundRobin(List<Id> userIds){

        Response res = new Response();

        System.debug('Incoming Users: ' + userIds);

        if(userIds == null || userIds.isEmpty()){
            res.isSuccess = false;
            res.message = 'No users received from Flow';
            return res;
        }

        // Get Custom Setting (Hierarchy)
        Costing_Assignment__c cs = Costing_Assignment__c.getOrgDefaults();

        Integer index = 0;

        if(cs != null && cs.Last_Assigned_Tech_User_ID__c != null){

            Integer lastIndex = userIds.indexOf(cs.Last_Assigned_Tech_User_ID__c);

            if(lastIndex != -1 && lastIndex < userIds.size()-1){
                index = lastIndex + 1;
            }
        }

        Id nextUser = userIds[index];

        // Update Custom Setting
      if(cs == null){
    cs = new Costing_Assignment__c();
}
cs.Last_Assigned_Tech_User_ID__c = nextUser;
upsert cs;

        System.debug('Selected Tech User: ' + nextUser);

        res.assignedUserId = nextUser;
        res.isSuccess = true;
        res.message = 'Tech user assigned successfully';

        return res;
    }
}