/**
 * Usecase:
 * This service handles automatic completion of Visit and Daily Log records
 * when a user forgets to manually CheckOut or DayOut.
 *
 * Functional Flow:
 * 1. Fetch today's Visits ordered by Check-In (ascending per user)
 * 2. For each Visit:
 *    - If already checked out → skip
 *    - Else:
 *        a. Determine origin:
 *            - Previous Visit CheckOut location (preferred)
 *            - Else current Visit CheckIn location (fallback)
 *        b. Destination = current Visit CheckIn location
 *        c. Calculate distance using Google Distance API
 *        d. Auto-fill CheckOut fields
 *
 * 3. After processing Visits:
 *    - Process Daily Log (DayOut)
 *        a. If last Visit exists → use last Visit CheckOut location
 *        b. Else → use DayIn location
 *        c. Set DayOut time and location
 *
 * Key Features:
 * - Prevents incomplete Visit records
 * - Ensures DayOut is always captured
 * - Uses real road distance (Google API)
 * - Maintains correct travel sequence:
 *      DayIn → Visit → Visit → DayOut
 *
 * Created By - Ayantika Chakraborty
 * Date - 21-03-2026
 */


public with sharing class VisitAutoCheckoutService {
    
    /**
     * Main execution method
     * Processes Visits and then Daily Logs
     */
    public static void processVisitsAndLogs() {
        
        Datetime executionTime = System.now();
        System.debug('=== START processVisitsAndLogs ===');
        System.debug('Execution Time: ' + executionTime);
        
        // FIRST fetch visits
        List<CheckIn_CMV__Visit__c> visitList = getTodayVisits();
        System.debug('Total Visits Fetched: ' + visitList.size());
        
        if (visitList.isEmpty()) {
            System.debug('No visits found for today. Proceeding with Daily Log only.');
            
            List<Daily_Log__c> logsOnly = processDailyLog(null, executionTime, null);
            System.debug('Daily Logs to Update (No Visits Case): ' + (logsOnly != null ? logsOnly.size() : 0));
            
            if (logsOnly != null && !logsOnly.isEmpty()) {
                updateLogs(logsOnly);
                System.debug('Daily Logs updated successfully (No Visits Case)');
            }
            
            System.debug('=== END processVisitsAndLogs ===');
            return;
        }
        
        // Build visitsByUser AFTER fetching visits
        Map<Id, List<CheckIn_CMV__Visit__c>> visitsByUser = new Map<Id, List<CheckIn_CMV__Visit__c>>();
        
        for (CheckIn_CMV__Visit__c v : visitList) {
            if (!visitsByUser.containsKey(v.OwnerId)) {
                visitsByUser.put(v.OwnerId, new List<CheckIn_CMV__Visit__c>());
            }
            visitsByUser.get(v.OwnerId).add(v);
        }
        
        System.debug('Visits grouped by user count: ' + visitsByUser.size());
        
        Map<Id, CheckIn_CMV__Visit__c> lastVisitPerUser = new Map<Id, CheckIn_CMV__Visit__c>();
        
        // Process visits
        List<CheckIn_CMV__Visit__c> visitsToUpdate =
            processVisits(visitList, lastVisitPerUser, executionTime);
        
        System.debug('Visits to Update: ' + (visitsToUpdate != null ? visitsToUpdate.size() : 0));
        System.debug('Last Visit Per User Map Size: ' + lastVisitPerUser.size());
        
        // Process Daily Logs
        List<Daily_Log__c> logsToUpdate =
            processDailyLog(lastVisitPerUser, executionTime, visitsByUser);
        
        System.debug('Daily Logs to Update: ' + (logsToUpdate != null ? logsToUpdate.size() : 0));
        
        // DML Operations
        if (visitsToUpdate != null && !visitsToUpdate.isEmpty()) {
            System.debug('Updating Visits...');
            updateVisits(visitsToUpdate);
            System.debug('Visits updated successfully');
        } else {
            System.debug('No Visits to update');
        }
        
        if (logsToUpdate != null && !logsToUpdate.isEmpty()) {
            System.debug('Updating Daily Logs...');
            updateLogs(logsToUpdate);
            System.debug('Daily Logs updated successfully');
        } else {
            System.debug('No Daily Logs to update');
        }
        
        System.debug('=== END processVisitsAndLogs ===');
    }
    
    /**
     * Fetch today's visits
     */
    private static List<CheckIn_CMV__Visit__c> getTodayVisits() {
        
        if (!Schema.sObjectType.CheckIn_CMV__Visit__c.isAccessible()) {
            return new List<CheckIn_CMV__Visit__c>();
        }
        
        return [
            
            SELECT Id, OwnerId,
                   CheckIn_CMV__Check_in_Date_Time__c,
                   CheckIn_CMV__Check_in_Coordinates__Latitude__s,
                   CheckIn_CMV__Check_in_Coordinates__Longitude__s,
                   CheckIn_CMV__Check_out_Coordinates__Latitude__s,
                   CheckIn_CMV__Check_out_Coordinates__Longitude__s,
                   CheckIn_CMV__Check_out_Date_Time__c,
                   CheckOut_Distance_KM__c,
                   CheckOut_Duration__c,
                   Check_out_Address__c,
                   Check_in_Address__c,
                   CheckIn_Distance_KM__c,
                    Type__c
            FROM CheckIn_CMV__Visit__c
            //WHERE Visit_Date__c = TODAY
            WHERE CreatedDate = TODAY AND Type__c != 'Office Visit'
            ORDER BY OwnerId, CheckIn_CMV__Check_in_Date_Time__c ASC
        ];
    }
    
    /**
     * Process visit checkout logic
     */
    private static List<CheckIn_CMV__Visit__c> processVisits(List<CheckIn_CMV__Visit__c> visitList,Map<Id, CheckIn_CMV__Visit__c> lastVisitPerUser,Datetime executionTime) {
        
        List<CheckIn_CMV__Visit__c> visitsToUpdate = new List<CheckIn_CMV__Visit__c>();
        
        for (CheckIn_CMV__Visit__c visit : visitList) {
            
            if (visit.CheckIn_CMV__Check_out_Date_Time__c != null) {
                visit.Auto_Check_Out__c = false;
                lastVisitPerUser.put(visit.OwnerId, visit);
                continue;
            }
            
            Decimal[] coords = getCoordinates(visit, lastVisitPerUser);
            if (coords == null) continue;
            
            
            String address;
            
            // If previous visit exists → use its checkout address
            // if(lastVisitPerUser.containsKey(visit.OwnerId)){
                
                //     CheckIn_CMV__Visit__c prev = lastVisitPerUser.get(visit.OwnerId);
                
                //     if(prev.Check_out_Address__c != null){
                    //         address = prev.Check_out_Address__c;
                //     }
            // }
            
            // Fallback → current visit check-in address
            if(address == null && visit.Check_in_Address__c != null){
                address = visit.Check_in_Address__c;
            }
            visit.Check_out_Address__c = address;
            
            if (coords == null) continue;
            
            visit.CheckOut_Distance_KM__c = '0 m';
            visit.CheckOut_Duration__c = '0 min';
            
            // Set checkout details
            visit.CheckIn_CMV__Check_out_Coordinates__Latitude__s = limitTo6Decimal(coords[2]);
            visit.CheckIn_CMV__Check_out_Coordinates__Longitude__s = limitTo6Decimal(coords[3]);
            visit.CheckIn_CMV__Check_out_Date_Time__c = executionTime;
            visit.Auto_Check_Out__c = true;
            visitsToUpdate.add(visit);
            
            lastVisitPerUser.put(visit.OwnerId, visit);
        }
        
        return visitsToUpdate;
    }
    
    /**
     * Get origin and destination coordinates
     */
    private static Decimal[] getCoordinates(CheckIn_CMV__Visit__c visit,Map<Id, CheckIn_CMV__Visit__c> lastVisitPerUser) {
        
        Decimal originLat;
        Decimal originLon;
        
        if (lastVisitPerUser.containsKey(visit.OwnerId)) {
            CheckIn_CMV__Visit__c prev = lastVisitPerUser.get(visit.OwnerId);
            originLat = prev.CheckIn_CMV__Check_out_Coordinates__Latitude__s;
            originLon = prev.CheckIn_CMV__Check_out_Coordinates__Longitude__s;
        } else {
            originLat = visit.CheckIn_CMV__Check_in_Coordinates__Latitude__s;
            originLon = visit.CheckIn_CMV__Check_in_Coordinates__Longitude__s;
        }
        
        Decimal destLat = visit.CheckIn_CMV__Check_in_Coordinates__Latitude__s;
        Decimal destLon = visit.CheckIn_CMV__Check_in_Coordinates__Longitude__s;
        
        if (originLat == null || originLon == null || destLat == null || destLon == null) {
            return null;
        }
        
        originLat = limitTo6Decimal(originLat);
        originLon = limitTo6Decimal(originLon);
        destLat   = limitTo6Decimal(destLat);
        destLon   = limitTo6Decimal(destLon);
        
        return new Decimal[]{originLat, originLon, destLat, destLon};
    }
    
    /**
     * Update visit records
     */
    private static void updateVisits(List<CheckIn_CMV__Visit__c> visits) {
        
        if (!visits.isEmpty() &&
        Schema.sObjectType.CheckIn_CMV__Visit__c.isUpdateable()) {
            
            Database.update(visits, false);
        }
    }
    
    /**
     * Process Daily Log (Day Out + KM calculations)
     */
    private static List<Daily_Log__c> processDailyLog(Map<Id, CheckIn_CMV__Visit__c> lastVisitPerUser,Datetime executionTime,Map<Id, List<CheckIn_CMV__Visit__c>> visitsByUser) {
        
        if (!Schema.sObjectType.Daily_Log__c.isAccessible()) {
            return new List<Daily_Log__c>();
        }
        
        List<Daily_Log__c> logs = [
        SELECT Id,
               Sales_User__c,
               Day_In_Latitude__c,
               Day_In_Longitude__c,
               Day_Out_Time__c,
               Total_KM__c,
               Day_Out_KM__c,
            Updated_Total_KM__c,
               Day_In_Address__c,
               Status__c
        FROM Daily_Log__c
        WHERE Date__c = TODAY];
        
        List<Daily_Log__c> logsToUpdate = new List<Daily_Log__c>();
        
        for (Daily_Log__c log : logs) {
            
            if (log.Day_Out_Time__c != null) continue;
            
            Decimal originLat;
            Decimal originLon;
            
            // Get origin coordinates
            CheckIn_CMV__Visit__c validVisit = null;
            
            if (visitsByUser != null && visitsByUser.containsKey(log.Sales_User__c)) {
                
                List<CheckIn_CMV__Visit__c> userVisits = visitsByUser.get(log.Sales_User__c);
                
                // Find last NON-office visit (reverse loop)
                for(Integer i = userVisits.size() - 1; i >= 0; i--) {
                    
                    CheckIn_CMV__Visit__c v = userVisits[i];
                    
                    if(v.Type__c != 'Office Visit' &&
                        v.CheckIn_CMV__Check_in_Coordinates__Latitude__s != null &&
                    v.CheckIn_CMV__Check_in_Coordinates__Longitude__s != null) {
                        
                        validVisit = v;
                        break;
                    }
                }
            }
            
            // FINAL DECISION
            if(validVisit != null) {
                originLat = validVisit.CheckIn_CMV__Check_in_Coordinates__Latitude__s;
                originLon = validVisit.CheckIn_CMV__Check_in_Coordinates__Longitude__s;
            } else {
                originLat = log.Day_In_Latitude__c;
                originLon = log.Day_In_Longitude__c;
            }
            /*if (lastVisitPerUser != null &&
            lastVisitPerUser.containsKey(log.Sales_User__c)) {
                
                CheckIn_CMV__Visit__c lastVisit = lastVisitPerUser.get(log.Sales_User__c);
                
                // originLat = lastVisit.CheckIn_CMV__Check_out_Coordinates__Latitude__s;
                // originLon = lastVisit.CheckIn_CMV__Check_out_Coordinates__Longitude__s;
                originLat = lastVisit.CheckIn_CMV__Check_in_Coordinates__Latitude__s;
                originLon = lastVisit.CheckIn_CMV__Check_in_Coordinates__Longitude__s;
                
            } else {
                originLat = log.Day_In_Latitude__c;
                originLon = log.Day_In_Longitude__c;
            }*/
            
            // Null check
            if (originLat == null || originLon == null) continue;
            
            // Normalize to 6 decimal places
            originLat = limitTo6Decimal(originLat);
            originLon = limitTo6Decimal(originLon);
            
            // Define DayOut coordinates
            Decimal dayOutLat = originLat;
            Decimal dayOutLon = originLon;
            String dayOutAddress;
            
            
            // ================= CASE 1: Last Visit Exists =================
            if(lastVisitPerUser != null && lastVisitPerUser.containsKey(log.Sales_User__c)){
                
                CheckIn_CMV__Visit__c lastVisit = lastVisitPerUser.get(log.Sales_User__c);
                
                // ✅ Priority 1: Checkout Address
                // if(lastVisit.Check_out_Address__c != null){
                    //     dayOutAddress = lastVisit.Check_out_Address__c;
                // }
                if(lastVisit.Check_in_Address__c != null){
                    dayOutAddress = lastVisit.Check_in_Address__c;
                }
                // ✅ Priority 2: Check-in Address
                // else if(lastVisit.Check_in_Address__c != null){
                    //     dayOutAddress = lastVisit.Check_in_Address__c;
                // }
                
                // ================= FINAL FALLBACK =================
                if(dayOutAddress == null){
                    dayOutAddress = 'Address not available';
                }
            }
            
            // ================= CASE 2: Fallback → Day In =================
            if(dayOutAddress == null && log.Day_In_Address__c != null){
                dayOutAddress = log.Day_In_Address__c;
            }
            
            // ================= SET =================
            log.Day_Out_Address__c = dayOutAddress;
            
            // DayOut KM
            String dayOutKm = '0 m';
            
            // Get user visits safely
            List<CheckIn_CMV__Visit__c> userVisits =
                (visitsByUser != null && visitsByUser.containsKey(log.Sales_User__c))
                ? visitsByUser.get(log.Sales_User__c)
                : new List<CheckIn_CMV__Visit__c>();
            
            // Calculate total KM
            String totalKm = calculateTotalKm(
                log,
            userVisits,
            dayOutLat,
            dayOutLon
                );
            
            // Update fields
            log.Day_Out_Latitude__c  = dayOutLat;
            log.Day_Out_Longitude__c = dayOutLon;
            log.Day_Out_Time__c      = executionTime;
            log.Day_Out_KM__c        = dayOutKm;
            log.Total_KM__c          = totalKm;
            log.Status__c            = 'Closed';
            log.Auto_Day_Out__c = true;
            logsToUpdate.add(log);
            
        }
        
        return logsToUpdate;
    }
    /*
    private static List<Daily_Log__c> processDailyLog(Map<Id, CheckIn_CMV__Visit__c> lastVisitPerUser,Datetime executionTime,Map<Id, List<CheckIn_CMV__Visit__c>> visitsByUser) {
        
        if (!Schema.sObjectType.Daily_Log__c.isAccessible()) {
            return new List<Daily_Log__c>();
        }
        
        List<Daily_Log__c> logs = [
        SELECT Id,
               Sales_User__c,
               Day_In_Latitude__c,
               Day_In_Longitude__c,
               Day_Out_Time__c,
               Total_KM__c,
               Day_Out_KM__c,
               Status__c
        FROM Daily_Log__c
        WHERE Date__c = TODAY];
        
        List<Daily_Log__c> logsToUpdate = new List<Daily_Log__c>();
        
        for (Daily_Log__c log : logs) {
            
            if (log.Day_Out_Time__c != null) continue;
            
            Decimal originLat;
            Decimal originLon;
            
            if (lastVisitPerUser != null &&
            lastVisitPerUser.containsKey(log.Sales_User__c)) {
                
                CheckIn_CMV__Visit__c lastVisit = lastVisitPerUser.get(log.Sales_User__c);
                
                originLat = lastVisit.CheckIn_CMV__Check_out_Coordinates__Latitude__s;
                originLon = lastVisit.CheckIn_CMV__Check_out_Coordinates__Longitude__s;
                
            } else {
                originLat = log.Day_In_Latitude__c;
                originLon = log.Day_In_Longitude__c;
            }
            
            if (originLat == null || originLon == null) continue;
            
            Decimal dayOutLat = limitTo6Decimal(originLat);
            Decimal dayOutLon = limitTo6Decimal(originLon);
            
            //  DayOut KM
            String dayOutKm = '0 m';
            
            //  Total KM (using separate function)
            // List<CheckIn_CMV__Visit__c> userVisits =
            //     visitsByUser != null ? visitsByUser.get(log.Sales_User__c) : null;
            
            List<CheckIn_CMV__Visit__c> userVisits =
                visitsByUser != null ? visitsByUser.get(log.Sales_User__c) : new List<CheckIn_CMV__Visit__c>();
            
            String totalKm = calculateTotalKm(
                log,
            userVisits,
            dayOutLat,
            dayOutLon
                );
            
            //  Update fields
            log.Day_Out_Latitude__c = dayOutLat;
            log.Day_Out_Longitude__c = dayOutLon;
            log.Day_Out_Time__c = executionTime;
            log.Day_Out_KM__c = String.valueOf(dayOutKm);
            log.Total_KM__c = String.valueOf(totalKm);
            log.Status__c = 'Closed';
            
            logsToUpdate.add(log);
        }
        
        return logsToUpdate;
    }
     */
    
    
    private static void updateLogs(List<Daily_Log__c> logs) {
        
        if (!logs.isEmpty() &&
        Schema.sObjectType.Daily_Log__c.isUpdateable()) {
            
            Database.update(logs, false);
        }
    }
    
    /*private static String calculateTotalKm(Daily_Log__c log,List<CheckIn_CMV__Visit__c> userVisits,Decimal dayOutLat,Decimal dayOutLon) {
        
        Decimal totalKm = 0;
        
        // Visit distances
        for (CheckIn_CMV__Visit__c v : userVisits) {
            if (v.CheckIn_Distance_KM__c != null) {
                totalKm += convertToKm(v.CheckIn_Distance_KM__c);
            }
        }
        
        // Day Out KM
        if (log.Day_Out_KM__c != null) {
            totalKm += convertToKm(log.Day_Out_KM__c);
        }
        
        // Round to 2 decimal
        totalKm = totalKm.setScale(2);
        
        return String.valueOf(totalKm) + ' km';
    }*/
    private static String calculateTotalKm(Daily_Log__c log,List<CheckIn_CMV__Visit__c> userVisits,Decimal dayOutLat,Decimal dayOutLon) {
        
        Decimal totalKm = 0;
        
        // ✅ FIX: Null check
        if (userVisits != null) {
            for (CheckIn_CMV__Visit__c v : userVisits) {
                if (v.CheckIn_Distance_KM__c != null) {
                    totalKm += convertToKm(v.CheckIn_Distance_KM__c);
                }
            }
        }
        
        // Day Out KM
        // if (log.Day_Out_KM__c != null) {
            //     totalKm += convertToKm(log.Day_Out_KM__c);
        // }
        
        totalKm = totalKm.setScale(2);
        
        return String.valueOf(totalKm) + ' km';
    }
    
    private static Decimal convertToKm(String value) {
        
        if (String.isBlank(value)) return 0;
        
        value = value.trim().toLowerCase();
        
        Decimal num = Decimal.valueOf(value.replaceAll('[^0-9.]', ''));
        
        if (value.contains('km')) {
            return num;
        } else if (value.contains('m')) {
            return num / 1000;
        }
        
        return 0;
    }
    
    private static Decimal limitTo6Decimal(Decimal value) {
        if (value == null) return null;
        return value.setScale(6);
    }
}