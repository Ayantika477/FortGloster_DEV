trigger OpportunityTrigger on Opportunity (
    before update,
    after insert,
    after update
) {
    // Kill switch
    if (!OpportunityTechTeamHandler.isTriggerEnabled()) {
        return;
    }

    if (Trigger.isBefore && Trigger.isUpdate) {
        OpportunityTechTeamHandler.assignTechnicalTeam(Trigger.new, Trigger.oldMap);
    }
    if (Trigger.isAfter && Trigger.isInsert) {
        OpportunityTechTeamHandler.shareWithOwnerManager(Trigger.new);
    }
    if (Trigger.isAfter && Trigger.isUpdate) {
        OpportunityTechTeamHandler.createOpportunityTeamMembers(Trigger.new, Trigger.oldMap);
    }
}