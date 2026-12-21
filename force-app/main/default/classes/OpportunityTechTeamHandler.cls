/**
* OpportunityTechTeamHandler
*
* Purpose:
* Automatically assigns a Technical Team Member when an Opportunity
* is moved to Negotiation without going through the
* "Send To Technical" process.
*
* Conditions:
* 1. Stage changes to Negotiation.
* 2. Technical_Team_Member__c is blank.
* 3. Cost_Sent_to_Technical__c = FALSE.
* 4. Costing_Sub_Stage__c != 'Technical Team Review'.
*
* Assignment Logic:
* - Fetch active users from Public Group FG_Tech_Team.
* - Apply round robin assignment.
* - Store last assigned user in Costing_Assignment__c custom setting.
*/
public without sharing class OpportunityTechTeamHandler {
    
    private static final String NEGOTIATION_STAGE = 'Negotiation';
    private static final String TECH_SUB_STAGE = 'Technical Team Review';
    @TestVisible private static Boolean forceTriggerEnabled = null;
    
    public static Boolean isTriggerEnabled() {
        if (forceTriggerEnabled != null) {
            return forceTriggerEnabled;
        }
        Trigger_Switch_for_Opportunity__mdt sw =
            Trigger_Switch_for_Opportunity__mdt.getInstance('Opportunity_Switch');
        return sw != null && sw.Opportunity_Trigger__c == true;
    }
    
    public static void assignTechnicalTeam(
        List<Opportunity> newList,
        Map<Id, Opportunity> oldMap
    ) {
        
        List<Opportunity> oppsToAssign = new List<Opportunity>();
        
        // Identify Opportunities that require auto assignment
        for (Opportunity opp : newList) {
            
            Opportunity oldOpp = oldMap.get(opp.Id);
            
            Boolean movedToNegotiation =
                oldOpp.StageName != NEGOTIATION_STAGE &&
                opp.StageName == NEGOTIATION_STAGE;
            
            Boolean techUserBlank =
                opp.Technical_Team_Member__c == null;
            
            Boolean techNotSent =
                opp.Cost_Sent_to_Technical__c == false;
            
            Boolean notInTechReview =
                opp.Costing_Sub_Stage__c != TECH_SUB_STAGE;
            
            if (
                movedToNegotiation &&
                techUserBlank &&
                techNotSent &&
                notInTechReview
            ) {
                oppsToAssign.add(opp);
            }
        }
        
        if (oppsToAssign.isEmpty()) {
            return;
        }
        
        List<Id> techUsers = getActiveTechUsers();
        
        if (techUsers.isEmpty()) {
            return;
        }
        
        // Retrieve round robin tracker
        Costing_Assignment__c cs =
            Costing_Assignment__c.getOrgDefaults();
        
        Integer startIndex = 0;
        
        if (
            cs != null &&
            cs.Last_Assigned_Tech_User_ID__c != null
        ) {
            Integer lastIndex =
                techUsers.indexOf(cs.Last_Assigned_Tech_User_ID__c);
            
            if (
                lastIndex >= 0 &&
                lastIndex < techUsers.size() - 1
            ) {
                startIndex = lastIndex + 1;
            }
        }
        
        Integer currentIndex = startIndex;
        Id lastAssignedUserId;
        
        // Assign users in round robin sequence
        for (Opportunity opp : oppsToAssign) {
            
            Id assignedUser = techUsers[currentIndex];
            
            opp.Technical_Team_Member__c = assignedUser;
            
            lastAssignedUserId = assignedUser;
            
            currentIndex++;
            
            if (currentIndex >= techUsers.size()) {
                currentIndex = 0;
            }
        }
        
        // Update round robin tracker
        if (lastAssignedUserId != null) {
            
            try {
                
                if (cs == null) {
                    cs = new Costing_Assignment__c(
                        SetupOwnerId = UserInfo.getOrganizationId()
                    );
                }
                
                cs.Last_Assigned_Tech_User_ID__c =
                    lastAssignedUserId;
                
                Database.upsert(cs, false);
                
            } catch (Exception e) {
                // Do not block Opportunity save if tracker update fails.
                System.debug(
                    'Round Robin Custom Setting Update Failed: '
                    + e.getMessage()
                );
            }
        }
    }
    
    /**
* Returns active users from Public Group FG_Tech_Team.
* Users are sorted by Name to ensure consistent assignment order.
*/
    private static List<Id> getActiveTechUsers() {
        
        List<Group> groups = [
            SELECT Id
            FROM Group
            WHERE Type = 'Regular'
            AND DeveloperName = 'FG_Tech_Team'
            LIMIT 1
        ];
        
        if (groups.isEmpty()) {
            return new List<Id>();
        }
        
        Group techGroup = groups[0];
        
        Set<Id> userIds = new Set<Id>();
        
        for (
            GroupMember gm :
            [
                SELECT UserOrGroupId
                FROM GroupMember
                WHERE GroupId = :techGroup.Id
            ]
        ) {
            if (
                String.valueOf(gm.UserOrGroupId)
                .startsWith('005')
            ) {
                userIds.add(gm.UserOrGroupId);
            }
        }
        
        if (userIds.isEmpty()) {
            return new List<Id>();
        }
        
        List<Id> activeUserIds = new List<Id>();
        
        for (
            User u :
            [
                SELECT Id
                FROM User
                WHERE Id IN :userIds
                AND IsActive = TRUE
                ORDER BY Name
            ]
        ) {
            activeUserIds.add(u.Id);
        }
        
        return activeUserIds;
    }
    
    /**
* Creates Opportunity Team Member records for
* Technical Team users assigned through round robin.
*
* This gives the assigned user access to the Opportunity.
*/
    public static void createOpportunityTeamMembers(
        List<Opportunity> newList,
        Map<Id, Opportunity> oldMap
    ) {
        
        List<OpportunityTeamMember> membersToInsert =
            new List<OpportunityTeamMember>();
        
        Set<String> uniqueKeys = new Set<String>();
        
        for (Opportunity opp : newList) {
            
            Opportunity oldOpp = oldMap.get(opp.Id);
            
            // Only create when Technical Team Member
            // was assigned by the trigger
            if (
                oldOpp.Technical_Team_Member__c == null &&
                opp.Technical_Team_Member__c != null
            ) {
                
                String key =
                    opp.Id + '-' +
                    opp.Technical_Team_Member__c;
                
                uniqueKeys.add(key);
            }
        }
        
        if (uniqueKeys.isEmpty()) {
            return;
        }
        
        Set<Id> oppIds = new Set<Id>();
        
        for (Opportunity opp : newList) {
            
            if (opp.Technical_Team_Member__c != null) {
                oppIds.add(opp.Id);
            }
        }
        
        Map<String, OpportunityTeamMember> existingMembers =
            new Map<String, OpportunityTeamMember>();
        
        for (
            OpportunityTeamMember otm :
            [
                SELECT Id,
                OpportunityId,
                UserId
                FROM OpportunityTeamMember
                WHERE OpportunityId IN :oppIds
            ]
        ) {
            
            existingMembers.put(
                otm.OpportunityId + '-' + otm.UserId,
                otm
            );
        }
        
        for (Opportunity opp : newList) {
            
            if (
                opp.Technical_Team_Member__c != null
            ) {
                
                String key =
                    opp.Id + '-' +
                    opp.Technical_Team_Member__c;
                
                if (
                    uniqueKeys.contains(key) &&
                    !existingMembers.containsKey(key)
                ) {
                    
                    membersToInsert.add(
                        new OpportunityTeamMember(
                            OpportunityId = opp.Id,
                            UserId = opp.Technical_Team_Member__c,
                            TeamMemberRole = 'Technical'
                        )
                    );
                }
            }
        }
        
        if (!membersToInsert.isEmpty()) {
            insert membersToInsert;
        }
    }
    
    public static void shareWithOwnerManager(List<Opportunity> newList) {
        
        Set<Id> ownerIds = new Set<Id>();
        Set<Id> oppIds = new Set<Id>();
        for (Opportunity o : newList) {
            ownerIds.add(o.OwnerId);
            oppIds.add(o.Id);
        }
        
        Map<Id, User> owners = new Map<Id, User>(
            [SELECT Id, ManagerId FROM User WHERE Id IN :ownerIds]
        );
        
        // Avoid duplicate errors (e.g. manager already added via a default team)
        Set<String> existing = new Set<String>();
        for (OpportunityTeamMember otm :
             [SELECT OpportunityId, UserId FROM OpportunityTeamMember
              WHERE OpportunityId IN :oppIds]) {
                  existing.add(otm.OpportunityId + '-' + otm.UserId);
              }
        
        List<OpportunityTeamMember> toInsert = new List<OpportunityTeamMember>();
        for (Opportunity o : newList) {
            User owner = owners.get(o.OwnerId);
            Id mgrId = owner != null ? owner.ManagerId : null;
            
            if (mgrId != null
                && mgrId != o.OwnerId
                && !existing.contains(o.Id + '-' + mgrId)) {
                    
                    toInsert.add(new OpportunityTeamMember(
                        OpportunityId = o.Id,
                        UserId = mgrId,
                        TeamMemberRole = 'Manager',
                        OpportunityAccessLevel = 'Edit'
                    ));
                }
        }
        
        if (!toInsert.isEmpty()) {
            Database.insert(toInsert, false);
        }
    }
}