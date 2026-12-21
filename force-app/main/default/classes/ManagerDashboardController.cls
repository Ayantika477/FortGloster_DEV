public with sharing class ManagerDashboardController {

    // Fetch opportunities sent to current manager
    @AuraEnabled(cacheable=true)
    public static List<OpportunityWrapper> getManagerOpportunities(){

        Id managerId = UserInfo.getUserId();

        List<Opportunity> oppList = [
            SELECT Id, Name, Note_For_Manager__c, Status__c, Sent_By__r.Name, BOM_Owner__r.Name
            FROM Opportunity
            WHERE Manager__c = :managerId
            AND Sent_To_Manager__c = true
        ];

        // Get team users
        List<User> teamUsers = [
            SELECT Id, Name
            FROM User
            WHERE ManagerId = :managerId
            AND IsActive = true
        ];

        List<OpportunityWrapper> wrapperList = new List<OpportunityWrapper>();

        for(Opportunity opp : oppList){

            OpportunityWrapper wrap = new OpportunityWrapper();

            wrap.oppId = opp.Id;
            wrap.oppName = opp.Name;
            wrap.status = opp.Status__c; // new
            wrap.assignedUser = opp.BOM_Owner__r != null ? opp.BOM_Owner__r.Name : 'Not Assigned'; //new

           
            wrap.sentBy = opp.Sent_By__r != null ? opp.Sent_By__r.Name : '';


            wrap.note = String.isNotBlank(opp.Note_For_Manager__c) 
                        ? opp.Note_For_Manager__c 
                        : 'No Note';

            wrap.users = teamUsers;

            wrapperList.add(wrap);
        }

        return wrapperList;
    }

    // Reassign Opportunity
    @AuraEnabled
    public static void reassignOpportunity(Id oppId, Id userId){

        Opportunity opp = new Opportunity(
            Id = oppId,
            BOM_Owner__c = userId
        );

        update opp;
    }

    // Wrapper
    public class OpportunityWrapper {
        @AuraEnabled public Id oppId;
        @AuraEnabled public String oppName;
        @AuraEnabled public String sentBy;
        @AuraEnabled public String note;
        @AuraEnabled public String status; //new
        @AuraEnabled public String assignedUser; //new
        @AuraEnabled public List<User> users;
    }
}