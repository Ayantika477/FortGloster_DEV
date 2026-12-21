/**
 * UserTrigger
 * USE CASE: Fires on User update. Checks the ON/OFF switch in Custom Metadata
 *           first. If ON, it hands over to the handler. No other logic here.
 *
 * SWITCH: Custom Metadata Type "Trigger Switch for User"
 *         Record name : managerChanged
 *         Field       : IsActive (checkbox)
 *         Untick IsActive on that record to turn this trigger off, no deployment needed.
 */
trigger UserTrigger on User (after update) {

    // Read the switch (getInstance does not count against SOQL limits)
    Trigger_Switch_for_User__mdt managerSwitch =
        Trigger_Switch_for_User__mdt.getInstance('managerChanged');

    // If the record is missing or IsActive is unticked, do nothing
    if (managerSwitch != null && managerSwitch.IsActive__c == true) {
        UserTriggerHandler.onAfterUpdate(Trigger.new, Trigger.oldMap);
    }
}