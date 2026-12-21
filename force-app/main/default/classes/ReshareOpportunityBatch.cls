public class ReshareOpportunityBatch implements Database.Batchable<SObject>, Database.Stateful {

    private static final String ACCESS_LEVEL = 'Read';       
    private static final String TEAM_ROLE    = 'Sales Manager'; 

    private Map<Id, Id> ownerToOldMgr; // ownerId -> old manager Id
    private Map<Id, Id> ownerToNewMgr; // ownerId -> new manager Id
    // TEST ONLY: when true, one invalid team member row is added so the error path
    // (logError + failure email in finish) can be tested. Always false in production.
    @TestVisible private static Boolean forceErrorForTest = false;

    // Counters for the summary email
    private Integer membersAdded   = 0;
    private Integer membersRemoved = 0;
    private Integer manualSharesRemoved = 0;
    private Integer failures       = 0;
    private List<String> errorSamples = new List<String>();

    public ReshareOpportunityBatch(Map<Id, Id> oldMgr, Map<Id, Id> newMgr) {
        this.ownerToOldMgr = oldMgr;
        this.ownerToNewMgr = newMgr;
    }

    // START: select all Opportunities owned by users whose manager changed
    public Database.QueryLocator start(Database.BatchableContext bc) {
        Set<Id> ownerIds = ownerToNewMgr.keySet();
        return Database.getQueryLocator([
            SELECT Id, OwnerId FROM Opportunity WHERE OwnerId IN :ownerIds
        ]);
    }

    // EXECUTE: runs once per chunk of Opportunities
    public void execute(Database.BatchableContext bc, List<Opportunity> scope) {

        Set<Id> oppIds          = new Set<Id>();
        Set<Id> oldMgrIds       = new Set<Id>();
        Set<Id> newMgrIds       = new Set<Id>();
        Set<String> deletePairs = new Set<String>(); // "OppId-OldManagerId"

        for (Opportunity opp : scope) {
            oppIds.add(opp.Id);
            Id oldMgr = ownerToOldMgr.get(opp.OwnerId);
            Id newMgr = ownerToNewMgr.get(opp.OwnerId);

            if (oldMgr != null) {
                oldMgrIds.add(oldMgr);
                deletePairs.add(opp.Id + '-' + oldMgr);
            }
            if (newMgr != null) newMgrIds.add(newMgr);
        }

        // STEP 1: remove the old manager from the Opportunity Team.
        // Matched as (Opportunity + old manager) pairs so we never remove a team member
        // that belongs to a different owner's manager.
        if (!oldMgrIds.isEmpty()) {
            List<OpportunityTeamMember> toDelete = new List<OpportunityTeamMember>();
            for (OpportunityTeamMember m : [
                SELECT Id, OpportunityId, UserId
                FROM OpportunityTeamMember
                WHERE OpportunityId IN :oppIds
                AND UserId IN :oldMgrIds
            ]) {
                if (deletePairs.contains(m.OpportunityId + '-' + m.UserId)) {
                    toDelete.add(m);
                }
            }
            for (Database.DeleteResult dr : Database.delete(toDelete, false)) {
                if (dr.isSuccess()) membersRemoved++;
                else logError('DELETE TEAM', dr.getErrors());
            }

            // Also remove the old manager's MANUAL share (the one shown under the
            // Sharing button). Manual shares are not part of the Opportunity Team,
            // so deleting the team member alone does not remove them.
            List<OpportunityShare> sharesToDelete = new List<OpportunityShare>();
            for (OpportunityShare s : [
                SELECT Id, OpportunityId, UserOrGroupId
                FROM OpportunityShare
                WHERE OpportunityId IN :oppIds
                AND UserOrGroupId IN :oldMgrIds
                AND RowCause = 'Manual'
            ]) {
                if (deletePairs.contains(s.OpportunityId + '-' + s.UserOrGroupId)) {
                    sharesToDelete.add(s);
                }
            }
            for (Database.DeleteResult dr : Database.delete(sharesToDelete, false)) {
                if (dr.isSuccess()) manualSharesRemoved++;
                else logError('DELETE SHARE', dr.getErrors());
            }
        }

        // STEP 2: add the new manager to the Opportunity Team (active managers only)
        Map<Id, User> activeMgrs = new Map<Id, User>([
            SELECT Id FROM User WHERE Id IN :newMgrIds AND IsActive = true
        ]);

        // Team members that already exist (so we do not create duplicates)
        Set<String> alreadyOnTeam = new Set<String>(); // "OppId-UserId"
        for (OpportunityTeamMember m : [
            SELECT OpportunityId, UserId
            FROM OpportunityTeamMember
            WHERE OpportunityId IN :oppIds
            AND UserId IN :newMgrIds
        ]) {
            alreadyOnTeam.add(m.OpportunityId + '-' + m.UserId);
        }

        List<OpportunityTeamMember> toInsert = new List<OpportunityTeamMember>();
        for (Opportunity opp : scope) {
            Id newMgr = ownerToNewMgr.get(opp.OwnerId);

            // Skip: no manager, inactive manager, manager is the owner, or already on the team
            if (newMgr == null
                || !activeMgrs.containsKey(newMgr)
                || newMgr == opp.OwnerId
                || alreadyOnTeam.contains(opp.Id + '-' + newMgr)) {
                continue;
            }
            toInsert.add(new OpportunityTeamMember(
                OpportunityId          = opp.Id,
                UserId                 = newMgr,
                TeamMemberRole         = TEAM_ROLE,
                OpportunityAccessLevel = ACCESS_LEVEL
            ));
        }

        // TEST ONLY: an empty team member fails with REQUIRED_FIELD_MISSING.
        // Must be added BEFORE the insert so the failure actually happens.
        if (forceErrorForTest) {
            toInsert.add(new OpportunityTeamMember());
        }

        // allOrNone = false: one bad row does not fail the whole chunk
        for (Database.SaveResult sr : Database.insert(toInsert, false)) {
            if (sr.isSuccess()) membersAdded++;
            else logError('INSERT', sr.getErrors());
        }
    }

    // FINISH: send a summary email only if something failed
    public void finish(Database.BatchableContext bc) {
        AsyncApexJob job = [
            SELECT Id, Status, NumberOfErrors
            FROM AsyncApexJob WHERE Id = :bc.getJobId()
        ];

        if (failures == 0 && job.NumberOfErrors == 0) return;

        try {
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();

            mail.setToAddresses(new List<String>{
                'Ayantika.Chakraborty@halsaglobal.io',
                'Pratik.Mondal@halsaglobal.io'
            });
            mail.setSubject('Opportunity re-share batch finished with errors');
            mail.setPlainTextBody(
                'Job Id: ' + job.Id + '\n' +
                'Status: ' + job.Status + '\n' +
                'Batch errors: ' + job.NumberOfErrors + '\n' +
                'Team members added: ' + membersAdded + '\n' +
                'Team members removed: ' + membersRemoved + '\n' +
                'Manual shares removed: ' + manualSharesRemoved + '\n' +
                'Failed rows: ' + failures + '\n\n' +
                'Sample errors:\n' + String.join(errorSamples, '\n')
            );

            Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, 'Could not send email: ' + e.getMessage());
        }
    }

    // Count the failure and keep the first 20 messages for the email
    private void logError(String op, List<Database.Error> errs) {
        failures++;
        if (errorSamples.size() < 20 && !errs.isEmpty()) {
            errorSamples.add(op + ': ' + errs[0].getStatusCode() + ' - ' + errs[0].getMessage());
        }
    }
}