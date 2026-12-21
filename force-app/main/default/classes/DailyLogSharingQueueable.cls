public without sharing class DailyLogSharingQueueable implements Queueable {

    Set<Id> logIds;
    Id nitishId;
    Id antoniId;

    // ✅ REQUIRED FIX: Add this constructor
    public DailyLogSharingQueueable(Set<Id> logIds) {
        this.logIds = logIds;
    }

    // ✅ Existing constructor (keep it)
    public DailyLogSharingQueueable(Set<Id> logIds, Id nitishId, Id antoniId) {
        this.logIds = logIds;
        this.nitishId = nitishId;
        this.antoniId = antoniId;
    }

    public void execute(QueueableContext context) {

        List<Daily_Log__Share> shares = new List<Daily_Log__Share>();

        for (Daily_Log__c log : [
            SELECT Id, CreatedById
            FROM Daily_Log__c
            WHERE Id IN :logIds
        ]) {

            // ✅ If IDs not passed (from Service), skip logic safely
            if (nitishId == null || antoniId == null) {
                continue;
            }

            if (log.CreatedById == nitishId) {

                Daily_Log__Share share = new Daily_Log__Share();
                share.ParentId = log.Id;
                share.UserOrGroupId = antoniId;
                share.AccessLevel = 'Edit';
                share.RowCause = Schema.Daily_Log__Share.RowCause.Manual;

                shares.add(share);
            }
        }

        if (!shares.isEmpty()) {
            insert shares;
        }
    }
}