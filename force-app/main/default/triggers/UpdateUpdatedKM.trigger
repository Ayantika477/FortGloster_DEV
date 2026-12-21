/**
 * Trigger: UpdateUpdatedKM on Daily_Log__c
 * Purpose: Automatically calculates and stores the "Effective Adjusted KM" the moment a Daily Log is Approved.
 * Logic: Sums the Day Out KM + all Visit KMs (Skipping 'Office Visit' types, prioritizing Adjusted KM, falling back to Check-In KM).
 * Conversion: Safely parses Text fields, converting 'm' into 'km' by dividing by 1000.
 * Execution: Runs in 'before update' to safely populate Updated_Total_KM__c without causing recursive DML loops.
 * author - Pratik Mondal
 */
trigger UpdateUpdatedKM on Daily_Log__c (before update) {

    Set<Id> approvedLogIds = new Set<Id>();
    
    for(Daily_Log__c log : Trigger.new){
        Daily_Log__c oldLog = Trigger.oldMap.get(log.Id);
        if(log.Approval_Status__c == 'Approved' && oldLog.Approval_Status__c != 'Approved'){
            approvedLogIds.add(log.Id);
        }
    }

    Map<Id, List<CheckIn_CMV__Visit__c>> logIdToVisitsMap = new Map<Id, List<CheckIn_CMV__Visit__c>>();
    
    if(!approvedLogIds.isEmpty()){
        for(CheckIn_CMV__Visit__c v : [
            SELECT Id, Daily_Log__c, Adjusted_KM__c, CheckIn_Distance_KM__c, Type__c
            FROM CheckIn_CMV__Visit__c
            WHERE Daily_Log__c IN :approvedLogIds
        ]){
            if(!logIdToVisitsMap.containsKey(v.Daily_Log__c)){
                logIdToVisitsMap.put(v.Daily_Log__c, new List<CheckIn_CMV__Visit__c>());
            }
            logIdToVisitsMap.get(v.Daily_Log__c).add(v);
        }
    }

    for(Daily_Log__c log : Trigger.new){
        if(approvedLogIds.contains(log.Id)){
            
            Decimal totalEffectiveKm = 0;

            // --- PROCESS DAY OUT KM (With Unit Conversion) ---
            if(String.isNotBlank(log.Day_Out_KM__c)){
                String lowerVal = log.Day_Out_KM__c.toLowerCase();
                String numStr = lowerVal.replaceAll('[^0-9\\.]', '');
                
                if(String.isNotBlank(numStr)){
                    Decimal num = Decimal.valueOf(numStr);
                    // Convert to KM if the text indicates meters
                    if(lowerVal.contains('m') && !lowerVal.contains('km')){
                        num = num / 1000.0;
                    }
                    totalEffectiveKm += num;
                }
            }

            // --- PROCESS VISITS ---
            if(logIdToVisitsMap.containsKey(log.Id)){
                for(CheckIn_CMV__Visit__c v : logIdToVisitsMap.get(log.Id)){
                    
                    if(v.Type__c == 'Office Visit') {
                        continue; 
                    }

                    Decimal adjusted = (v.Adjusted_KM__c != null) ? v.Adjusted_KM__c : 0;

                    if(adjusted > 0){
                       
                        totalEffectiveKm += adjusted;
                    } 
                    else if(String.isNotBlank(v.CheckIn_Distance_KM__c)){
                        // CheckIn is a Text field, requires parsing and unit conversion
                        String lowerVal = v.CheckIn_Distance_KM__c.toLowerCase();
                        String checkInNumStr = lowerVal.replaceAll('[^0-9\\.]', '');
                        
                        if(String.isNotBlank(checkInNumStr)){
                            Decimal num = Decimal.valueOf(checkInNumStr);
                            // Convert to KM if the text indicates meters
                            if(lowerVal.contains('m') && !lowerVal.contains('km')){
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