/**
 * @description This trigger manages Apex Managed Sharing for Daily_Log__c
 *              records. It ensures that each Daily Log is shared with the
 *              Owner's Manager (ManagerId) and L2 Manager (L2_Manager__c).
 *              The trigger also propagates the same sharing to all related
 *              CheckIn_CMV__Visit__c records through the AttendanceSharingService.
 *
 *              The trigger executes in the following scenarios:
 *              • After Insert: Shares newly created Daily Log records with the
 *                appropriate managerial hierarchy.
 *              • After Update: Re-evaluates and reassigns sharing when the
 *                OwnerId of the Daily Log changes, ensuring that access is
 *                granted to the new Manager and L2 Manager while obsolete
 *                shares are removed.
 *
 * @author Pratik Mondal
 */

trigger DailyLogSharingTrigger on Daily_Log__c (after insert, after update) {
    Set<Id> logIds = new Set<Id>();

    if (Trigger.isInsert) {
        for (Daily_Log__c log : Trigger.new) {
            logIds.add(log.Id);
        }
    }

    if (Trigger.isUpdate) {
        for (Daily_Log__c log : Trigger.new) {
            if (log.OwnerId != Trigger.oldMap.get(log.Id).OwnerId) {
                logIds.add(log.Id);
            }
        }
    }

    if (!logIds.isEmpty()) {
        AttendanceSharingService.handleDailyLogSharing(logIds);
    }
}