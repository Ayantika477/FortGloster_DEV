/**
 * @description Handler class for the DailyLogTrigger on Daily_Log__c.
 *           
 *
 *              BEFORE UPDATE:
 *              • calculateUpdatedTotalKM() — recalculates Updated_Total_KM__c
 *                the moment a Daily Log's Approval_Status__c changes to
 *                'Approved'. Sums Day Out KM + all Visit KMs (skipping
 *                'Office Visit' types, prioritizing Adjusted KM, falling back
 *                to Check-In KM), safely parsing text fields and converting
 *                meters to km.
 *
 *              AFTER INSERT / AFTER UPDATE:
 *              • Collects the relevant Daily Log Ids (all new records on
 *                insert; only records whose OwnerId changed on update) and
 *                delegates to AttendanceSharingService.handleDailyLogSharing,
 *                which shares the Daily Log (and related Visits) with the
 *                Owner's Manager and L2 Manager.
 *
 * @author Pratik Mondal
 */
public with sharing class DailyLogTriggerHandler {

    /*-------------------------------------------------------
     * BEFORE UPDATE
     *------------------------------------------------------*/
    public static void beforeUpdate(List<Daily_Log__c> newList, Map<Id, Daily_Log__c> oldMap) {
        calculateUpdatedTotalKM(newList, oldMap);
    }

    /*-------------------------------------------------------
     * AFTER INSERT
     *------------------------------------------------------*/
    public static void afterInsert(List<Daily_Log__c> newList) {
        Set<Id> logIds = new Set<Id>();

        for (Daily_Log__c log : newList) {
            logIds.add(log.Id);
        }

        if (!logIds.isEmpty()) {
            AttendanceSharingService.handleDailyLogSharing(logIds);
        }
    }

    /*-------------------------------------------------------
     * AFTER UPDATE
     *------------------------------------------------------*/
    public static void afterUpdate(List<Daily_Log__c> newList, Map<Id, Daily_Log__c> oldMap) {
        Set<Id> logIds = new Set<Id>();

        for (Daily_Log__c log : newList) {
            if (log.OwnerId != oldMap.get(log.Id).OwnerId) {
                logIds.add(log.Id);
            }
        }

        if (!logIds.isEmpty()) {
            AttendanceSharingService.handleDailyLogSharing(logIds);
        }
    }

    /*-------------------------------------------------------
     * KM CALCULATION LOGIC
     *------------------------------------------------------*/
    private static void calculateUpdatedTotalKM(List<Daily_Log__c> newList, Map<Id, Daily_Log__c> oldMap) {

        Set<Id> approvedLogIds = new Set<Id>();

        for (Daily_Log__c log : newList) {
            Daily_Log__c oldLog = oldMap.get(log.Id);
            if (log.Approval_Status__c == 'Approved' && oldLog.Approval_Status__c != 'Approved') {
                approvedLogIds.add(log.Id);
            }
        }

        Map<Id, List<CheckIn_CMV__Visit__c>> logIdToVisitsMap = new Map<Id, List<CheckIn_CMV__Visit__c>>();

        if (!approvedLogIds.isEmpty()) {
            for (CheckIn_CMV__Visit__c v : [
                SELECT Id, Daily_Log__c, Adjusted_KM__c, CheckIn_Distance_KM__c, Type__c
                FROM CheckIn_CMV__Visit__c
                WHERE Daily_Log__c IN :approvedLogIds
            ]) {
                if (!logIdToVisitsMap.containsKey(v.Daily_Log__c)) {
                    logIdToVisitsMap.put(v.Daily_Log__c, new List<CheckIn_CMV__Visit__c>());
                }
                logIdToVisitsMap.get(v.Daily_Log__c).add(v);
            }
        }

        for (Daily_Log__c log : newList) {
            if (approvedLogIds.contains(log.Id)) {

                Decimal totalEffectiveKm = 0;

                // --- PROCESS DAY OUT KM (With Unit Conversion) ---
                if (String.isNotBlank(log.Day_Out_KM__c)) {
                    String lowerVal = log.Day_Out_KM__c.toLowerCase();
                    String numStr = lowerVal.replaceAll('[^0-9\\.]', '');

                    if (String.isNotBlank(numStr)) {
                        Decimal num = Decimal.valueOf(numStr);
                        // Convert to KM if the text indicates meters
                        if (lowerVal.contains('m') && !lowerVal.contains('km')) {
                            num = num / 1000.0;
                        }
                        totalEffectiveKm += num;
                    }
                }

                // --- PROCESS VISITS ---
                if (logIdToVisitsMap.containsKey(log.Id)) {
                    for (CheckIn_CMV__Visit__c v : logIdToVisitsMap.get(log.Id)) {

                        if (v.Type__c == 'Office Visit') {
                            continue;
                        }

                        Decimal adjusted = (v.Adjusted_KM__c != null) ? v.Adjusted_KM__c : 0;

                        if (adjusted > 0) {
                            totalEffectiveKm += adjusted;
                        } else if (String.isNotBlank(v.CheckIn_Distance_KM__c)) {
                            // CheckIn is a Text field, requires parsing and unit conversion
                            String lowerVal = v.CheckIn_Distance_KM__c.toLowerCase();
                            String checkInNumStr = lowerVal.replaceAll('[^0-9\\.]', '');

                            if (String.isNotBlank(checkInNumStr)) {
                                Decimal num = Decimal.valueOf(checkInNumStr);
                                // Convert to KM if the text indicates meters
                                if (lowerVal.contains('m') && !lowerVal.contains('km')) {
                                    num = num / 1000.0;
                                }
                                totalEffectiveKm += num;
                            }
                        }
                    }
                }

                log.Updated_Total_KM__c = totalEffectiveKm;
            }
        }
    }
}