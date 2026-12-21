/**
 * Usecase:
 * Distance calculation for Visit Check-In & Check-Out using Google Distance Matrix API
 *
 * Features:
 * 1. Get distance from last visit
 * 2. Get distance between check-in & check-out
 *
 * Security:
 * - with sharing (record-level security)
 * - Object-level access check
 * - Field-level access check
 *
 * Best Practices:
 * - No SOQL in loops
 * - Reusable methods
 * - Defensive null checks
 * - Centralized API call
 */

public with sharing class GoogleRoadsController {
    
    // ================= COMMON VALIDATION =================
    private static void validateVisitAccess(){
        
        if (!Schema.sObjectType.CheckIn_CMV__Visit__c.isAccessible()) {
            throw new AuraHandledException('No access to Visit object.');
        }
        
        if (
            !Schema.sObjectType.CheckIn_CMV__Visit__c.fields.CheckIn_CMV__Check_out_Date_Time__c.isAccessible()
        ){
            throw new AuraHandledException('No access to required Visit fields.');
        }
    }
    
    private static String getApiKey(){
        
        Google_Config__mdt config = Google_Config__mdt.getInstance('Google');
        
        if(config == null || String.isBlank(config.Google_API_Key__c)){
            throw new AuraHandledException('API Key not configured in Custom Metadata');
        }
        
        return config.Google_API_Key__c;
    }
    
    // ================= API CALL =================
    @AuraEnabled(cacheable=false)
    public static String snapToRoad(String origin, String destination) {
        
        String apiKey = getApiKey();
        
        HttpRequest req = new HttpRequest();
        req.setEndpoint(
            'callout:Google_Map/maps/api/distancematrix/json' +
            '?origins=' + EncodingUtil.urlEncode(origin, 'UTF-8') +
            '&destinations=' + EncodingUtil.urlEncode(destination, 'UTF-8') +
            '&units=metric' +
            '&key=' + apiKey
            );
        req.setMethod('GET');
        
        Http http = new Http();
        HttpResponse res = http.send(req);
        
        if(res.getStatusCode() != 200){
            throw new AuraHandledException('API Error: ' + res.getBody());
        }
        
        System.debug('API Response: ' + res.getBody());
        
        return res.getBody();
    }
    
    // ================= DISTANCE FROM LAST VISIT =================
    /*@AuraEnabled
    public static Map<String, Object> getDistanceFromLastVisit(Id visitId, Decimal lat, Decimal lon) {
        validateVisitAccess();
        
        Id userId = UserInfo.getUserId();
        
        List<CheckIn_CMV__Visit__c> prevVisits = [
            // SELECT CheckIn_CMV__Check_out_Coordinates__Latitude__s,
        //        CheckIn_CMV__Check_out_Coordinates__Longitude__s
        SELECT CheckIn_CMV__Check_in_Coordinates__Latitude__s,
        CheckIn_CMV__Check_in_Coordinates__Longitude__s
            FROM CheckIn_CMV__Visit__c
            WHERE OwnerId = :userId
            AND DAY_ONLY(CheckIn_CMV__Check_in_Date_Time__c) = TODAY
            ORDER BY CheckIn_CMV__Check_in_Date_Time__c DESC
            // AND CheckIn_CMV__Check_out_Date_Time__c != null
        // AND DAY_ONLY(CheckIn_CMV__Check_out_Date_Time__c) = TODAY
        // ORDER BY CheckIn_CMV__Check_out_Date_Time__c DESC
        LIMIT 1
            ];
        
        List<Daily_Log__c> logs = [SELECT Day_In_Latitude__c, Day_In_Longitude__c
        FROM Daily_Log__c WHERE Sales_User__c = :userId AND Date__c = :Date.today() LIMIT 1];
        
        Daily_Log__c todayLog = logs.isEmpty() ? null : logs[0];
        Decimal originLat;
        Decimal originLon;
        
        if (prevVisits.isEmpty()) {
            
            System.debug('===== FIRST VISIT → USING DAILY LOG =====');
            
            if(todayLog != null &&
                todayLog.Day_In_Latitude__c != null &&
            todayLog.Day_In_Longitude__c != null){
                
                originLat = todayLog.Day_In_Latitude__c;
                originLon = todayLog.Day_In_Longitude__c;
                
                System.debug(' Day Log Found → Lat: ' + originLat + ' , Lon: ' + originLon);
                
            } else {
                System.debug('Daily Log not found → returning 0');
                return new Map<String, Object>();
            }
        } else {
            
            System.debug('===== USING PREVIOUS VISIT CHECKOUT =====');
            
            // originLat = prevVisits[0].CheckIn_CMV__Check_out_Coordinates__Latitude__s;
            // originLon = prevVisits[0].CheckIn_CMV__Check_out_Coordinates__Longitude__s;
            originLat = prevVisits[0].CheckIn_CMV__Check_in_Coordinates__Latitude__s;
            originLon = prevVisits[0].CheckIn_CMV__Check_in_Coordinates__Longitude__s;
        }
        
        if(originLat == null || originLon == null){
            return new Map<String, Object>();
        }
        
        String origin = originLat + ',' + originLon;
        String destination = lat + ',' + lon;
        
        System.debug('===== DISTANCE CALCULATION START =====');
        System.debug('Previous Visit Found: ' + prevVisits.size());
        
        if(!prevVisits.isEmpty()){
            System.debug('Previous Visit Checkout Lat: ' + originLat);
            System.debug('Previous Visit Checkout Lon: ' + originLon);
        }
        
        // Current location
        System.debug('Current Location Lat: ' + lat);
        System.debug('Current Location Lon: ' + lon);
        
        //return extractDistance(snapToRoad(origin, destination));
        Map<String, Object> result =
            extractDistanceAndDuration(snapToRoad(origin, destination));
        
        System.debug('Calculated Distance & Duration: ' + result);
        return result;
    }*/
    @AuraEnabled
    public static Map<String, Object> getDistanceFromLastVisit(Id visitId, Decimal lat, Decimal lon) {
        validateVisitAccess();
        
        Id userId = UserInfo.getUserId();
        
        // 🔥 UPDATED: Fetch ALL visits instead of LIMIT 1
        List<CheckIn_CMV__Visit__c> todayVisits = [
        SELECT Type__c,
               CheckIn_CMV__Check_in_Coordinates__Latitude__s,
               CheckIn_CMV__Check_in_Coordinates__Longitude__s
        FROM CheckIn_CMV__Visit__c
        WHERE OwnerId = :userId
        AND DAY_ONLY(CheckIn_CMV__Check_in_Date_Time__c) = TODAY
        ORDER BY CheckIn_CMV__Check_in_Date_Time__c DESC
    ];
        
        List<Daily_Log__c> logs = [
        SELECT Day_In_Latitude__c, Day_In_Longitude__c
        FROM Daily_Log__c
        WHERE Sales_User__c = :userId
        AND Date__c = :Date.today()
        LIMIT 1
    ];
        
        Daily_Log__c todayLog = logs.isEmpty() ? null : logs[0];
        
        Decimal originLat;
        Decimal originLon;
        
        // 🔥 NEW LOGIC: Find last NON-office visit
        CheckIn_CMV__Visit__c validVisit = null;
        
        for (CheckIn_CMV__Visit__c v : todayVisits) {
            if (v.Type__c != 'Office Visit') {
                validVisit = v;
                break;
            }
        }
        
        // ✅ CASE 1 → Valid NON-office visit found
        if (validVisit != null) {
            
            System.debug('===== USING LAST NON-OFFICE VISIT =====');
            
            originLat = validVisit.CheckIn_CMV__Check_in_Coordinates__Latitude__s;
            originLon = validVisit.CheckIn_CMV__Check_in_Coordinates__Longitude__s;
            
        }
        // ✅ CASE 2 → No valid visit → fallback to Day In
        else {
            
            System.debug('===== NO VALID VISIT → USING DAILY LOG =====');
            
            if (todayLog != null &&
                todayLog.Day_In_Latitude__c != null &&
            todayLog.Day_In_Longitude__c != null) {
                
                originLat = todayLog.Day_In_Latitude__c;
                originLon = todayLog.Day_In_Longitude__c;
                
                System.debug(' Day Log Found → Lat: ' + originLat + ' , Lon: ' + originLon);
                
            } else {
                System.debug('Daily Log not found → returning 0');
                return new Map<String, Object>();
            }
        }
        
        // ===== SAFETY CHECK =====
        if (originLat == null || originLon == null) {
            return new Map<String, Object>();
        }
        
        String origin = originLat + ',' + originLon;
        String destination = lat + ',' + lon;
        
        System.debug('===== DISTANCE CALCULATION START =====');
        System.debug('Using Origin Lat: ' + originLat);
        System.debug('Using Origin Lon: ' + originLon);
        
        // Current location
        System.debug('Current Location Lat: ' + lat);
        System.debug('Current Location Lon: ' + lon);
        
        Map<String, Object> result =
            extractDistanceAndDuration(snapToRoad(origin, destination));
        
        System.debug('Calculated Distance & Duration: ' + result);
        return result;
    }
    
    // ================= DISTANCE BETWEEN CHECK-IN & CHECK-OUT =================
    @AuraEnabled
    public static Map<String, Object> getCheckoutDistance(Decimal checkinLat,Decimal checkinLon,Decimal checkoutLat,Decimal checkoutLon){
        
        
        Map<String, Object> output = new Map<String, Object>();
        
        if(checkinLat == null || checkinLon == null){
            return output;
        }
        
        String origin = checkinLat + ',' + checkinLon;
        String destination = checkoutLat + ',' + checkoutLon;
        
        output = extractDistanceAndDuration(
            snapToRoad(origin, destination)
            );
        
        return output;
    }
    
    // ================= COMMON PARSER =================
    private static Decimal extractDistance(String response){
        
        if(String.isBlank(response)){
            return 0;
        }
        
        Map<String, Object> result =
            (Map<String, Object>) JSON.deserializeUntyped(response);
        
        System.debug('Result: ' + result);
        
        List<Object> rows = (List<Object>) result.get('rows');
        if(rows == null || rows.isEmpty()){
            return 0;
        }
        
        Map<String, Object> row = (Map<String, Object>) rows[0];
        List<Object> elements = (List<Object>) row.get('elements');
        if(elements == null || elements.isEmpty()){
            return 0;
        }
        
        Map<String, Object> element = (Map<String, Object>) elements[0];
        
        if(String.valueOf(element.get('status')) != 'OK'){
            return 0;
        }
        
        Map<String, Object> distance =
            (Map<String, Object>) element.get('distance');
        
        if(distance == null || distance.get('value') == null){
            return 0;
        }
        
        return Decimal.valueOf(String.valueOf(distance.get('value')));
    }
    
    // ================= Extract Distance and Duration =================
    private static Map<String, Object> extractDistanceAndDuration(String response){
        
        Map<String, Object> output = new Map<String, Object>();
        
        if(String.isBlank(response)){
            return output;
        }
        
        Map<String, Object> result =
            (Map<String, Object>) JSON.deserializeUntyped(response);
        
        
        // ===== ADDRESS =====
        List<Object> destinationAddresses = (List<Object>) result.get('destination_addresses');
        List<Object> originAddresses = (List<Object>) result.get('origin_addresses');
        
        if(destinationAddresses != null && !destinationAddresses.isEmpty()){
            // output.put('destinationAddress', destinationAddresses[0]);
            output.put('destinationAddress', String.valueOf(destinationAddresses[0]));
        }
        System.debug('Origin Addresses:--------------    ' + originAddresses);
        
        if(originAddresses != null && !originAddresses.isEmpty()){
            //output.put('originAddress', originAddresses[0]);
            output.put('originAddress', String.valueOf(originAddresses[0]));
        }
        System.debug('Destination Addresses:----------------- ' + destinationAddresses);
        
        // ===== DISTANCE & DURATION =====
        List<Object> rows = (List<Object>) result.get('rows');
        if(rows == null || rows.isEmpty())
        {
            return output;
        }
        
        Map<String, Object> row = (Map<String, Object>) rows[0];
        List<Object> elements = (List<Object>) row.get('elements');
        if(elements == null || elements.isEmpty())
        {
            return output;
        }
        
        Map<String, Object> element = (Map<String, Object>) elements[0];
        
        if(String.valueOf(element.get('status')) != 'OK'){
            return output;
        }
        
        // ===== DISTANCE =====
        Map<String, Object> distance =
            (Map<String, Object>) element.get('distance');
        
        // ===== DURATION =====
        Map<String, Object> duration =
            (Map<String, Object>) element.get('duration');
        
        output.put('distanceKm', distance.get('text'));   // "51.2 km"
        output.put('distanceMeter', distance.get('value')); // 51159
        output.put('durationText', duration.get('text')); // "1 hour 23 mins"
        output.put('durationSec', duration.get('value')); // 5000
        
        return output;
    }
}