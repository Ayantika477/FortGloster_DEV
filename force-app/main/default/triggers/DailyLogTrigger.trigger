/**
 *
 *              1) DailyLogSharingTrigger (after insert, after update)
 *                 - Shared Daily Logs (and related Visits) with the Owner's
 *                   Manager and L2 Manager via AttendanceSharingService.
 *
 *              2) UpdateUpdatedKM (before update)
 *                 - Calculated Updated_Total_KM__c when a Daily Log's
 *                   Approval_Status__c transitioned to 'Approved'.
 *
 * @author Pratik Mondal
 */
    trigger DailyLogTrigger on Daily_Log__c (before update, after insert, after update) {
        
        //trigger switch
          Trigger_switch_for_Daily_Log__mdt triggerSwitch =Trigger_switch_for_Daily_Log__mdt.getInstance('Daily_Log_switch');

    // Kill switch: if the record is missing or unchecked, do nothing
    if (triggerSwitch == null || triggerSwitch.Daily_Log_trigger__c != true) {
        return;
    }
    
        if (Trigger.isBefore) {
    
            if (Trigger.isUpdate) {
                // Formerly: UpdateUpdatedKM (before update)
                DailyLogTriggerHandler.beforeUpdate(Trigger.new, Trigger.oldMap);
            }
        }
    
        if (Trigger.isAfter) {
    
            if (Trigger.isInsert) {
                // Formerly: DailyLogSharingTrigger (after insert)
                DailyLogTriggerHandler.afterInsert(Trigger.new);
            }
    
            if (Trigger.isUpdate) {
                // Formerly: DailyLogSharingTrigger (after update)
                DailyLogTriggerHandler.afterUpdate(Trigger.new, Trigger.oldMap);
            }
        }
    }