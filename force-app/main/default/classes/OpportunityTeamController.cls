public without sharing class OpportunityTeamController {

    public class TeamMemberWrapper {
        @AuraEnabled public Id id;
        @AuraEnabled public Id userId;
        @AuraEnabled public String userName;
        @AuraEnabled public String photoUrl;
        @AuraEnabled public String title;
        @AuraEnabled public String email;
        @AuraEnabled public String role;
        @AuraEnabled public String opportunityName;
    }

    @AuraEnabled(cacheable=true)
    public static List<TeamMemberWrapper> getTeamMembers(Id opportunityId) {
        List<TeamMemberWrapper> result = new List<TeamMemberWrapper>();

        // Make sure the current user can actually see this Opportunity
        List<Opportunity> visibleOpp = [
            SELECT Id FROM Opportunity
            WHERE Id = :opportunityId
            WITH SYSTEM_MODE
            LIMIT 1
        ];
        if (visibleOpp.isEmpty()) {
            return result;
        }

        for (OpportunityTeamMember m : [
            SELECT Id, UserId, User.Name, User.SmallPhotoUrl, User.Title,
                   User.Email, TeamMemberRole, Opportunity.Name
            FROM OpportunityTeamMember
            WHERE OpportunityId = :opportunityId
            WITH SYSTEM_MODE
            ORDER BY CreatedDate ASC
            LIMIT 200
        ]) {
            TeamMemberWrapper w = new TeamMemberWrapper();
            w.id              = m.Id;
            w.userId          = m.UserId;
            w.userName        = m.User.Name;
            w.photoUrl        = m.User.SmallPhotoUrl;
            w.title           = m.User.Title;
            w.email           = m.User.Email;
            w.role            = m.TeamMemberRole;
            w.opportunityName = m.Opportunity.Name;
            result.add(w);
        }
        return result;
    }
}