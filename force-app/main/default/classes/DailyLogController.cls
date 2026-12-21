/**
 * Usecase:
 * This class manages the daily attendance and travel tracking of a sales user.
 * It handles Day In and Day Out operations with geo-location capture and distance calculation.

 * Functional Flow:
 * 1. User starts the day using "Day In"
 *    → Captures current geo location
 *    → Creates a Daily Log record with status = Open

 * 2. During the day, user performs multiple visits (handled in Visit module)

 * 3. At the end of the day, user clicks "Day Out"
 *    → Captures current geo location
 *    → Determines travel origin:
 *         - If visits exist → last Visit CheckOut location
 *         - Else → Day In location
 *    → Calls Google Distance Matrix API to calculate road distance
 *    → Converts meters to KM
 *    → Updates Daily Log with:
 *         - Day Out Time
 *         - Day Out Coordinates
 *         - Travel Distance (KM)
 *         - Status = Closed

 * 4. Provides today's log and last 30 days logs for reporting

 * Key Features:
 * - Prevents duplicate Day In
 * - Ensures single log per user per day
 * - Uses real road distance (Google API, not straight-line)
 * - Supports complete journey tracking:
 *      DayIn → Visits → DayOut

 * Created By - Ayantika Chakraborty
 * Date - 20-03-2026
 */
public with sharing class DailyLogController {
    
    // @AuraEnabled(cacheable=true)
    @AuraEnabled
    public static Daily_Log__c getTodayLog() {
        Id userId = UserInfo.getUserId();
        Date todayDate = Date.today();
        
        List<Daily_Log__c> logs = [
        SELECT Id, Day_In_Time__c, Day_Out_Time__c,
               Day_Out_KM__c,
               Total_KM__c,   //  ADD THIS
               Day_In_Latitude__c, Day_In_Longitude__c,
               Day_Out_Latitude__c, Day_Out_Longitude__c,
               Status__c
        FROM Daily_Log__c
        WHERE Sales_User__c = :userId
        AND Date__c = :todayDate
        LIMIT 1
    ];
        System.debug('Today log: ' + logs);
        return logs.isEmpty() ? null : logs[0];
    }
    
    
    @AuraEnabled
    public static Daily_Log__c createDayIn(Decimal lat, Decimal lon) {
        
        Id userId = UserInfo.getUserId();
        Datetime nowDt = System.now();
        Date todayDate = nowDt.date();
        
        // ================= VALIDATION =================
        if (!Schema.sObjectType.Daily_Log__c.isAccessible()) {
            throw new AuraHandledException('No access to Daily Log.');
        }
        
        List<Daily_Log__c> existingLogs = [
        SELECT Id 
        FROM Daily_Log__c 
        WHERE Sales_User__c = :userId 
        AND Date__c = :todayDate 
        LIMIT 1
    ];
        
        if (!existingLogs.isEmpty()) {
            throw new AuraHandledException('Day In already done.');
        }
        
        if (!Schema.sObjectType.Daily_Log__c.isCreateable()) {
            throw new AuraHandledException('No permission to create record.');
        }
        
        if (lat == null || lon == null) {
            throw new AuraHandledException('Day In location not found.');
        }
        
        // ================= CREATE RECORD =================
        Daily_Log__c log = new Daily_Log__c(
            Sales_User__c = userId,
        Date__c = todayDate,
        Day_In_Time__c = nowDt,
        Day_In_Latitude__c = lat,
        Day_In_Longitude__c = lon,
        Day_In_KM__c = '0 m',
        Status__c = 'Open'
            );
        
        // ================= CALL API =================
        Map<String, Object> result =
            GoogleRoadsController.getCheckoutDistance(lat, lon, lat, lon);
        
        // ================= SET ADDRESS =================
        if(result != null && result.containsKey('destinationAddress') && result.get('destinationAddress') != null){
            log.Day_In_Address__c =
                (String) result.get('destinationAddress');
        }
        
        // ================= SAVE =================
        insert log;
        
        return log;
    }
    
    
    @AuraEnabled
    public static Daily_Log__c updateDayOut(Id recordId, Decimal lat, Decimal lon) {
        
        Daily_Log__c log = [
        SELECT Id,
               Day_In_Latitude__c,
               Day_In_Longitude__c,
               Day_In_KM__c,
               Day_Out_KM__c
        FROM Daily_Log__c
        WHERE Id = :recordId
        LIMIT 1
    ];
        
        // 🔥 GET ALL TODAY'S COMPLETED VISITS
        List<CheckIn_CMV__Visit__c> lastVisit = [
        SELECT Type__c,
               CheckIn_CMV__Check_in_Coordinates__Latitude__s,
               CheckIn_CMV__Check_in_Coordinates__Longitude__s
        FROM CheckIn_CMV__Visit__c
        WHERE OwnerId = :UserInfo.getUserId()
        AND CheckIn_CMV__Check_out_Date_Time__c != null
        AND DAY_ONLY(CheckIn_CMV__Check_out_Date_Time__c) = TODAY
        ORDER BY CheckIn_CMV__Check_out_Date_Time__c DESC
    ];
        
        Decimal originLat;
        Decimal originLon;
        
        // 🔥 FIND LAST NON-OFFICE VISIT
        CheckIn_CMV__Visit__c validVisit = null;
        
        for(CheckIn_CMV__Visit__c v : lastVisit){
            if(v.Type__c != 'Office Visit' &&
                v.CheckIn_CMV__Check_in_Coordinates__Latitude__s != null &&
            v.CheckIn_CMV__Check_in_Coordinates__Longitude__s != null){
                
                validVisit = v;
                break;
            }
        }
        
        // ✅ FINAL ORIGIN DECISION
        if(validVisit != null){
            originLat = validVisit.CheckIn_CMV__Check_in_Coordinates__Latitude__s;
            originLon = validVisit.CheckIn_CMV__Check_in_Coordinates__Longitude__s;
        } else {
            originLat = log.Day_In_Latitude__c;
            originLon = log.Day_In_Longitude__c;
        }
        
        // ✅ SAFETY CHECK
        if(originLat == null || originLon == null){
            throw new AuraHandledException('No valid location found for Day Out');
        }
        
        System.debug('Origin: ' + originLat + ',' + originLon);
        System.debug('Destination: ' + lat + ',' + lon);
        
        // 🔥 GOOGLE DISTANCE CALL
        Map<String, Object> result = GoogleRoadsController.getCheckoutDistance(
            originLat,
        originLon,
        lat,
        lon
            );
        
        // ================= SET DAY OUT ADDRESS =================
        if(result != null && result.containsKey('destinationAddress') && result.get('destinationAddress') != null){
            log.Day_Out_Address__c = (String) result.get('destinationAddress');
        }
        
        // ================= EXTRACT DISTANCE =================
        Decimal distanceMeters = 0;
        
        if(result != null && result.containsKey('distanceMeter') && result.get('distanceMeter') != null){
            distanceMeters = (Decimal) result.get('distanceMeter');
        } else {
            System.debug('Distance API returned empty or null');
        }
        
        Decimal distanceKm = distanceMeters / 1000;
        
        log.Day_Out_Time__c = System.now();
        log.Day_Out_Latitude__c = lat;
        log.Day_Out_Longitude__c = lon;
        log.Day_Out_KM__c = formatKm(distanceKm);
        
        // ================= TOTAL KM =================
        Decimal totalKm = 0;
        
        // Day In
        totalKm += parseKm(log.Day_In_KM__c);
        
        // Visits (NON-office only)
        List<CheckIn_CMV__Visit__c> visits = [
        SELECT CheckIn_Distance_KM__c, Type__c
        FROM CheckIn_CMV__Visit__c
        WHERE OwnerId = :UserInfo.getUserId()
        AND DAY_ONLY(CreatedDate) = TODAY
        AND Type__c != 'Office Visit'
    ];
        
        for(CheckIn_CMV__Visit__c v : visits){
            totalKm += parseKm(v.CheckIn_Distance_KM__c);
        }
        
        // Day Out
        totalKm += parseKm(log.Day_Out_KM__c);
        
        log.Total_KM__c = formatKm(totalKm);
        log.Status__c = 'Closed';
        
        update log;
        
        return log;
    }
    
    // GET LAST 30 DAYS LOGS
    @AuraEnabled(cacheable=true)
    public static List<Daily_Log__c> getLast30DaysLogs() {
        
        Id userId = UserInfo.getUserId();
        Date startDate = Date.today().addDays(-30);
        
        List<Daily_Log__c> logs = [
        SELECT Id,
               Date__c,
               Day_In_Time__c,
               Day_Out_Time__c,
               Day_Out_KM__c,
               Total_KM__c,   //  ADD THIS
               Status__c
        FROM Daily_Log__c
        WHERE Sales_User__c = :userId
        AND Date__c >= :startDate
        ORDER BY Date__c DESC];
        System.debug('Last 30 days logs: ' + logs);
        return logs;
    }
    
    
    @AuraEnabled
    public static String getTodayTotalKm(){
        
        Id userId = UserInfo.getUserId();
        Decimal totalKm = 0;
        
        // ================= GET VISITS =================
        //     List<CheckIn_CMV__Visit__c> visits = [
        //     SELECT CheckIn_Distance_KM__c
        //     FROM CheckIn_CMV__Visit__c
        //     WHERE OwnerId = :userId
        //     AND DAY_ONLY(CreatedDate) = TODAY
        // ];
        List<CheckIn_CMV__Visit__c> visits = [
    SELECT CheckIn_Distance_KM__c
    FROM CheckIn_CMV__Visit__c
    WHERE OwnerId = :userId
    AND DAY_ONLY(CreatedDate) = TODAY
    AND Type__c != 'Office Visit'
];
        
        // ================= LOG =================
        //     Daily_Log__c log = [
        //     SELECT Day_In_KM__c, Day_Out_KM__c
        //     FROM Daily_Log__c
        //     WHERE Sales_User__c = :userId
        //     AND Date__c = :Date.today()
        //     LIMIT 1
        // ];
        // Use a List to safely handle empty result
        List<Daily_Log__c> logs = [SELECT Day_In_KM__c, Day_Out_KM__c 
                            FROM Daily_Log__c 
                            WHERE Sales_User__c = :userId 
                            AND Date__c = :Date.today() LIMIT 1];
        Daily_Log__c log = logs.isEmpty() ? null : logs[0];
        
        System.debug('Calculating total KM for today. Initial totalKm: ' + totalKm);
        
        // ✅ 1. ADD DAY IN KM
        if(log != null && log.Day_In_KM__c != null){
            totalKm += parseKm(log.Day_In_KM__c);
            System.debug('Added Day In KM: ' + log.Day_In_KM__c + ' → Total KM: ' + totalKm);
        }
        
        System.debug('After adding Day In KM, totalKm: ' + totalKm);
        
        // ✅ 2. ADD ALL CHECK-IN KM
        for(CheckIn_CMV__Visit__c v : visits){
            if(v.CheckIn_Distance_KM__c != null){
                totalKm += parseKm(v.CheckIn_Distance_KM__c);
                System.debug('Added CheckIn KM: ' + v.CheckIn_Distance_KM__c + ' → Total KM: ' + totalKm);
            }
        }
        System.debug('After adding CheckIn KM, totalKm: ' + totalKm);
        
        // ✅ 3. ADD DAY OUT KM
        if(log != null && log.Day_Out_KM__c != null){
            totalKm += parseKm(log.Day_Out_KM__c);
            System.debug('Added Day Out KM: ' + log.Day_Out_KM__c + ' → Total KM: ' + totalKm);
        }
        
        System.debug('Final total KM: ' + totalKm);
        return formatKm(totalKm);
    }
    
    // private static Decimal parseKm(String value){
        
        //     if(String.isBlank(value)) return 0;
        
        //     value = value.trim().toLowerCase();
        
        //     try {
            //         if(value.contains('km')){
                //             return Decimal.valueOf(value.replace(' km',''));
            //         }
            //         else if(value.contains('m')){
                //             return Decimal.valueOf(value.replace(' m','')) / 1000;
            //         }
        //     } catch(Exception e){
            //         System.debug('Invalid KM value: ' + value);
        //     }
        
        //     return 0;
    // }
    
    private static String formatKm(Decimal km){
        
        if(km == null) return '0 km';
        
        km = km.setScale(2);
        return String.valueOf(km) + ' km';
    }
    private static Decimal parseKm(String value){
        
        if(String.isBlank(value)) return 0;
        
        value = value.trim().toLowerCase();
        
        try {
            // Extract numeric part
            String numStr = value.replaceAll('[^0-9.]', '');
            Decimal num = Decimal.valueOf(numStr);
            
            if(value.contains('km')){
                return num;
            }
            else if(value.contains('m')){
                return num / 1000;
            }
        } catch(Exception e){
            System.debug('Invalid KM value: ' + value);
        }
        
        return 0;
    }
    
    @AuraEnabled
    public static Map<String, Object> validateDayOut(){
        
        Map<String, Object> result = new Map<String, Object>();
        
        Id userId = UserInfo.getUserId();
        
        List<CheckIn_CMV__Visit__c> visits = [
        SELECT Id,
               CheckIn_CMV__Check_in_Date_Time__c,
               CheckIn_CMV__Check_out_Date_Time__c
        FROM CheckIn_CMV__Visit__c
        WHERE OwnerId = :userId
        AND DAY_ONLY(CreatedDate) = TODAY];
        
        System.debug('Visits: ' + visits);
        
        Boolean hasActiveVisit = false;
        Boolean hasPendingVisit = false;
        
        for(CheckIn_CMV__Visit__c v : visits){
            
            Boolean hasCheckIn = v.CheckIn_CMV__Check_in_Date_Time__c != null;
            Boolean hasCheckOut = v.CheckIn_CMV__Check_out_Date_Time__c != null;
            
            //  Active Visit
            if(hasCheckIn && !hasCheckOut){
                hasActiveVisit = true;
            }
            
            //  Created but not started
            if(!hasCheckIn && !hasCheckOut){
                hasPendingVisit = true;
            }
        }
        
        System.debug('hasActiveVisit: ' + hasActiveVisit);
        System.debug('hasPendingVisit: ' + hasPendingVisit);
        
        if(hasActiveVisit){
            result.put('allow', false);
            result.put('type', 'ACTIVE_VISIT');
            result.put('message', 'Please checkout your active visit before Day Out.');
            return result;
        }
        
        System.debug('hasPendingVisit: ' + hasPendingVisit);
        
        if(hasPendingVisit){
            result.put('allow', true);
            result.put('type', 'PENDING_VISIT');
            result.put('message', 'You have an unvisited record. Do you want to proceed with Day Out?');
            return result;
        }
        
        System.debug('hasPendingVisit: ' + hasPendingVisit);
        
        
        result.put('allow', true);
        result.put('type', 'OK');
        
        System.debug('result: ' + result);
        
        return result;
    }
}