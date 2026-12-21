/**
 * @description This trigger manages Apex Managed Sharing for
 *              CheckIn_CMV__Visit__c records. It ensures that each Visit
 *              is shared with the Manager (ManagerId) and L2 Manager
 *              (L2_Manager__c) of the related Daily_Log__c owner.
 *
 *              The trigger executes after insert and after update events:
 *              • After Insert: Shares newly created Visit records that are
 *                associated with a Daily Log.
 *              • After Update: Re-evaluates sharing when the Daily_Log__c
 *                lookup changes, ensuring access is reassigned accordingly.
 *
 * @author Pratik Mondal
 */    

trigger VisitSharingTrigger on CheckIn_CMV__Visit__c (after insert, after update) {
    
        //trigger switch 
           Trigger_Switch_for_visit__mdt triggerSwitch =
        Trigger_Switch_for_visit__mdt.getInstance('visit_switch');

    // Kill switch: if the record is missing or unchecked, do nothing
    if (triggerSwitch == null || triggerSwitch.Visit_Trigger__c != true) {
        return;
    }
      
    
        Set<Id> visitIds = new Set<Id>();
    
        if (Trigger.isInsert) {
            for (CheckIn_CMV__Visit__c visit : Trigger.new) {
                if (visit.Daily_Log__c != null) {
                    visitIds.add(visit.Id);
                }
            }
        }
    
        if (Trigger.isUpdate) {
            for (CheckIn_CMV__Visit__c visit : Trigger.new) {
                if (visit.Daily_Log__c != Trigger.oldMap.get(visit.Id).Daily_Log__c) {
                    visitIds.add(visit.Id);
                }
            }
        }
    
        if (!visitIds.isEmpty()) {
            AttendanceSharingService.handleVisitSharing(visitIds);
        }
    }