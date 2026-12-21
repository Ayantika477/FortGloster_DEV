//if manager changes of the daily log owner then daily log and related visits will share 
//to the new manager of the daily log owner and remove acccess to the old manager 

// without sharing: the batch must see ALL Daily Logs of the affected owners,
// not only the ones the running user (usually an admin) can see.
public without sharing class ReshareDailyLogBatch implements Database.Batchable<SObject> {

    private Set<Id> ownerIds; // users whose manager changed

    public ReshareDailyLogBatch(Set<Id> ownerIds) {
        this.ownerIds = ownerIds;
    }

    // START: all Daily Logs owned by users whose manager changed
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id FROM Daily_Log__c WHERE OwnerId IN :ownerIds
        ]);
    }

    // EXECUTE: reuse the existing sharing logic. For each Daily Log it
    //  - reads the owner's CURRENT Manager and L2 Manager
    //  - adds missing Manual shares (Edit) on the Daily Log and its Visits
    //  - removes Manual shares of anyone who is no longer the Manager / L2 Manager
    public void execute(Database.BatchableContext bc, List<Daily_Log__c> scope) {
        Set<Id> logIds = new Map<Id, Daily_Log__c>(scope).keySet();
        AttendanceSharingService.handleDailyLogSharing(logIds);
    }

    public void finish(Database.BatchableContext bc) {
        // nothing to do
    }
}