public with sharing class VisitCreateWithCheckInController {
    
    @AuraEnabled(cacheable=true)
    public static List<Account> getAccounts(String typeValue) {
        
        String recordTypeName;
        
        if(typeValue == 'Customer Visit') {
            recordTypeName = 'Customer';
        } else if(typeValue == 'Dealer_Distributor' || typeValue == 'Dealer/Distributor' || typeValue == 'Dealer') {
            recordTypeName = 'Dealer/Distributor';
        }
        
        // CRUD Check (Object Level)
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new AuraHandledException('You do not have access to Account records');
        }
        
        List<Account> accList = [
            SELECT Id, Name 
            FROM Account 
            WHERE RecordType.Name = :recordTypeName
        ];
        
        // FLS Check (Field Level)
        return (List<Account>) Security.stripInaccessible(
            AccessType.READABLE,
        accList
            ).getRecords();
    }
    
    /*
    @AuraEnabled
    public static Id createVisit(Map<String, Object> visitData) {
        
        CheckIn_CMV__Visit__c visit = new CheckIn_CMV__Visit__c();
        
        visit.Type__c = (String) visitData.get('type');
        visit.Customer_Status__c = (String) visitData.get('status');
        visit.CheckIn_CMV__Account__c = (Id) visitData.get('accountId');
        visit.Remarks__c = (String) visitData.get('remarks');
        
        visit.CheckIn_CMV__Check_in_Date_Time__c = System.now();
        visit.Visit_Date__c = Date.today();
        
        // 📍 Location
        // visit.CheckIn_CMV__Check_in_Coordinates__Latitude__s =
        //     (Decimal) visitData.get('latitude');
        
        // visit.CheckIn_CMV__Check_in_Coordinates__Longitude__s =
        //     (Decimal) visitData.get('longitude'); // 88.42865990015208
        Decimal lat = (Decimal) visitData.get('latitude');
        Decimal lon = (Decimal) visitData.get('longitude');
        
        if (lat != null) {
            visit.CheckIn_CMV__Check_in_Coordinates__Latitude__s = lat.setScale(6);
        }
        
        if (lon != null) {
            visit.CheckIn_CMV__Check_in_Coordinates__Longitude__s = lon.setScale(6);
        }
        
        // Insert attendance Id
        visit.Daily_Log__c = (Id) visitData.get('attendanceId');
        
        // 📏 Distance & Duration
        visit.CheckIn_Distance_KM__c =
            (String) visitData.get('distanceKm');
        
        visit.CheckIn_Duration__c =
            (String) visitData.get('duration');
        
        insert visit;
        
        return visit.Id;
    }
     */
    
    @AuraEnabled
    public static Id createVisit(Map<String, Object> visitData) {
        
        // Object-level check
        if (!Schema.sObjectType.CheckIn_CMV__Visit__c.isCreateable()) {
            throw new AuraHandledException('No permission to create Visit.');
        }
        
        CheckIn_CMV__Visit__c visit = new CheckIn_CMV__Visit__c();
        
        visit.Type__c = (String) visitData.get('type');
        visit.Customer_Status__c = (String) visitData.get('status');
        visit.CheckIn_CMV__Account__c = (Id) visitData.get('accountId');
        visit.Remarks__c = (String) visitData.get('remarks');
        visit.Description__c = (String) visitData.get('description');
        
        visit.CheckIn_CMV__Check_in_Date_Time__c = System.now();
        visit.Visit_Date__c = Date.today();
        visit.Check_in_Address__c = (String) visitData.get('checkInAddress');
        
        Decimal lat = (Decimal) visitData.get('latitude');
        Decimal lon = (Decimal) visitData.get('longitude');
        
        if (lat != null) {
            visit.CheckIn_CMV__Check_in_Coordinates__Latitude__s = lat.setScale(6);
        }
        if (lon != null) {
            visit.CheckIn_CMV__Check_in_Coordinates__Longitude__s = lon.setScale(6);
        }
        
        // Attendance link
        visit.Daily_Log__c = (Id) visitData.get('attendanceId');
        
        visit.CheckIn_Distance_KM__c = (String) visitData.get('distanceKm');
        visit.CheckIn_Duration__c = (String) visitData.get('duration');
        
        //  Secure insert
        SObjectAccessDecision decision = Security.stripInaccessible(
            AccessType.CREATABLE,
        new List<CheckIn_CMV__Visit__c>{ visit }
        );
        
        insert decision.getRecords();
        
        return decision.getRecords()[0].Id;
    }
    
    // @AuraEnabled(cacheable=true)
    // public static Map<String,Object> checkPreviousVisitOrTodayAttendance(){
        
        //     Map<String,Object> result = new Map<String,Object>();
        
        //     Id userId = UserInfo.getUserId();
        
        //     // ===== CHECK DAILY LOG =====
        //     List<Daily_Log__c> logs = [
        //     SELECT Id
        //     FROM Daily_Log__c
        //     WHERE Sales_User__c = :userId
        //     AND DAY_ONLY(CreatedDate) = TODAY
        //     LIMIT 1];
        //     System.debug('Logs: ' + logs);
        
        //     if(logs.isEmpty()){
            //         result.put('allowCheckIn', false);
            //         result.put('noAttendance', true);
            //         System.debug('No logs found for today. User has not marked attendance.');
            //         return result;
        //     }
        
        //     System.debug('Logs found: ' + logs.size());
        
        //     // ===== CHECK ACTIVE VISIT =====
        //     List<CheckIn_CMV__Visit__c> visits = [
        //     SELECT Id, Name,
        //            CheckIn_CMV__Check_in_Date_Time__c,
        //            CheckIn_CMV__Check_out_Date_Time__c
        //     FROM CheckIn_CMV__Visit__c
        //     WHERE OwnerId = :userId
        //     AND DAY_ONLY(CreatedDate) = TODAY
        //     ORDER BY CheckIn_CMV__Check_in_Date_Time__c DESC];
        
        //     System.debug('Visits found: ' + visits.size());
        
        //     for(CheckIn_CMV__Visit__c visit : visits){
            
            //         if(visit.CheckIn_CMV__Check_in_Date_Time__c != null &&
            //         visit.CheckIn_CMV__Check_out_Date_Time__c == null){
                
                //             result.put('allowCheckIn', false);
                //             result.put('visitId', visit.Id);
                //             result.put('visitName', visit.Name);
                //             return result;
            //         }
        //     }
        
        //     result.put('allowCheckIn', true);
        //     return result;
    // }
    
    @AuraEnabled(cacheable=true)
    public static Map<String,Object> checkPreviousVisitOrTodayAttendance(){
        
        Map<String,Object> result = new Map<String,Object>();
        Id userId = UserInfo.getUserId();
        
        try {
            
            // ✅ DAILY LOG SECURITY
            if (!Schema.sObjectType.Daily_Log__c.isAccessible()) {
                throw new AuraHandledException('No access to Daily Log.');
            }
            
            // ===== CHECK DAILY LOG =====
        //     List<Daily_Log__c> logs = [
        //     SELECT Id , Day_Out_Time__c, Day_In_Time__c
        //     FROM Daily_Log__c
        //     WHERE Sales_User__c = :userId
        //     AND DAY_ONLY(CreatedDate) = TODAY
        //     WITH SECURITY_ENFORCED
        //     LIMIT 1
        // ];
            List<Daily_Log__c> logs = [
    SELECT Id, Day_Out_Time__c, Day_In_Time__c, Date__c, CreatedDate
    FROM Daily_Log__c
    WHERE Sales_User__c = :userId
    AND (Date__c = TODAY OR DAY_ONLY(CreatedDate) = TODAY)
    ORDER BY Date__c DESC, CreatedDate DESC LIMIT 1];
            
            if (logs.isEmpty()) {
                result.put('allowCheckIn', false);
                result.put('noAttendance', true);
                return result;
            }
            
            // ✅ IMPORTANT: SEND ATTENDANCE ID
            result.put('attendanceId', logs[0].Id);
            
            // Day Out check
            if (logs[0].Day_Out_Time__c != null) {
                result.put('isDayOutDone', true);
                result.put('allowCheckIn', false);
                return result;
            } else {
                result.put('isDayOutDone', false);
            }
            
            // ===== VISIT SECURITY =====
            if (!Schema.sObjectType.CheckIn_CMV__Visit__c.isAccessible()) {
                throw new AuraHandledException('No access to Visit.');
            }
            
            // ===== CHECK ACTIVE VISIT =====
            List<CheckIn_CMV__Visit__c> visits = [
            SELECT Id, Name,
                   CheckIn_CMV__Check_in_Date_Time__c,
                   CheckIn_CMV__Check_out_Date_Time__c
            FROM CheckIn_CMV__Visit__c
            WHERE OwnerId = :userId
            AND DAY_ONLY(CreatedDate) = TODAY
            WITH SECURITY_ENFORCED
            ORDER BY CheckIn_CMV__Check_in_Date_Time__c DESC
        ];
            
            for (CheckIn_CMV__Visit__c visit : visits) {
                
                if (visit.CheckIn_CMV__Check_in_Date_Time__c != null &&
                visit.CheckIn_CMV__Check_out_Date_Time__c == null) {
                    
                    result.put('allowCheckIn', false);
                    result.put('visitId', visit.Id);
                    result.put('visitName', visit.Name);
                    return result;
                }
            }
            
            // ✅ FINAL ALLOW
            result.put('allowCheckIn', true);
            
        } catch (Exception e) {
            result.put('allowCheckIn', false);
            result.put('error', e.getMessage());
        }
        
        return result;
    }
}