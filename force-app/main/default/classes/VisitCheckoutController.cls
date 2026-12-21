/**
 * Usecase :
 * This class is used to manage the Visit Checkout process in a field visit application.
 * It allows users to create Account and Contact during checkout, fetch related contacts,
 * update visit details, capture checkout location, calculate travel distance,
 * and ensure proper visit flow by validating active visits before check-in.

 * Created By - Ayantika Chakraborty
 * Date - 19-03-2026
 */
public with sharing class VisitCheckoutController {
    
    /*
    This method loads contacts for the selected account.
        Used when Visit already has an Account and we need to show existing contacts.
         */
    @AuraEnabled
    public static List<Contact> getAccountContacts(Id accountId){
        
        if(accountId == null){
            return new List<Contact>();
        }
        
        return [
            SELECT Id, Name, Phone, Department
            FROM Contact
            WHERE AccountId = :accountId
            ORDER BY Name
        ];
    }
    
    
    /*
    This method creates a new Account from the Account Modal.
        After creating the Account we return the Id so LWC can link it with Visit.
         */
    @AuraEnabled
    public static Id createAccount(Map<String,Object> accountData){
        
        Account acc = new Account();
        
        acc.Name = (String)accountData.get('accountName');
        
        insert acc;
        
        return acc.Id;
    }
    
    
    /*
    This method creates a Contact and links it with Account.
        Contact fields from your UI:
        - Name
        - Department
        - Phone
         */
    @AuraEnabled
    public static Contact createContact(Map<String,Object> contactData, Id accountId){
        
        Contact con = new Contact();
        
        con.LastName = (String)contactData.get('contactName');
        con.Department = (String)contactData.get('department');
        con.Phone = (String)contactData.get('phone');
        con.AccountId = accountId;
        
        insert con;
        
        return con;
    }
    
    @AuraEnabled
    public static void checkoutVisit(Map<String,Object> visitData){
        
        if(visitData == null || !visitData.containsKey('recordId')){
            throw new AuraHandledException('Visit Id is missing.');
        }
        
        Id visitId = (Id) visitData.get('recordId');
        
        // Validate latitude & longitude
        if(visitData.get('latitude') == null || visitData.get('longitude') == null){
            throw new AuraHandledException('Checkout location is missing.');
        }
        
        Decimal lat = (Decimal) visitData.get('latitude');
        Decimal lon = (Decimal) visitData.get('longitude');
        
        // Fetch Visit record with check-in coordinates
        CheckIn_CMV__Visit__c visit = [
        SELECT
            Subject__c,
                Purpose_Of_Visit__c,
            Follow_Up_Date__c,
            CheckIn_CMV__Check_in_Coordinates__Latitude__s,
            CheckIn_CMV__Check_in_Coordinates__Longitude__s
        FROM CheckIn_CMV__Visit__c
        WHERE Id = :visitId
        LIMIT 1
    ];
        
        // Update standard checkout fields
        visit.Subject__c = (String)visitData.get('Subject__c');
        // Purpose of Visit FIX
        if(visitData.containsKey('Purpose_Of_Visit__c')){
            visit.Purpose_Of_Visit__c = (String)visitData.get('Purpose_Of_Visit__c');
        }
        
        if(visitData.get('Follow_Up_Date__c') != null){
            visit.Follow_Up_Date__c =
                Date.valueOf((String)visitData.get('Follow_Up_Date__c'));
        }
        
        visit.CheckIn_CMV__Check_out_Comments__c =
            (String)visitData.get('CheckIn_CMV__Check_out_Comments__c');
        
        if(visitData.get('accountId') != null){
            visit.CheckIn_CMV__Account__c = (Id)visitData.get('accountId');
        }
        
        if(visitData.get('contactId') != null){
            visit.CheckIn_CMV__Contact__c = (Id)visitData.get('contactId');
        }
        
        // Set checkout coordinates
        visit.CheckIn_CMV__Check_out_Coordinates__Latitude__s = lat;
        visit.CheckIn_CMV__Check_out_Coordinates__Longitude__s = lon;
        
        visit.CheckIn_CMV__Check_out_Date_Time__c = System.now();
        
        // Distance calculation only if check-in location exists
        if(
            visit.CheckIn_CMV__Check_in_Coordinates__Latitude__s != null &&
            visit.CheckIn_CMV__Check_in_Coordinates__Longitude__s != null
        ){
            Map<String, Object> result = GoogleRoadsController.getCheckoutDistance(
                visit.CheckIn_CMV__Check_in_Coordinates__Latitude__s,
            visit.CheckIn_CMV__Check_in_Coordinates__Longitude__s,
            lat,
            lon
                );
            
            // DEBUG
            System.debug('Checkout Distance Result: ' + result);
            
            // SAVE VALUES
            if(result != null && !result.isEmpty()){
                
                visit.CheckOut_Distance_KM__c =
                    (String) result.get('distanceKm');   // "51.2 km"
                
                visit.CheckOut_Duration__c =
                    (String) result.get('durationText'); // "1 hour 23 mins"
                
                // visit.Check_out_Address__c =
                //     (String) result.get('destinationAddress');
                if(result.containsKey('destinationAddress') && result.get('destinationAddress') != null){
                    visit.Check_out_Address__c =
                        (String) result.get('destinationAddress');
                }
            }
        }
        
        try {
            update visit;
        } catch (Exception e) {
            throw new AuraHandledException('Checkout failed: ' + e.getMessage());
        }
    }
    
    @AuraEnabled(cacheable=true)
    public static Map<String,Object> checkPreviousVisit(){
        
        Map<String,Object> result = new Map<String,Object>();
        
        try {
            
            // ===== SECURITY CHECK =====
            if (!Schema.sObjectType.CheckIn_CMV__Visit__c.isAccessible()) {
                throw new AuraHandledException('No access to Visit object.');
            }
            
            // ===== FIELD LEVEL SECURITY =====
            if (
                !Schema.sObjectType.CheckIn_CMV__Visit__c.fields.CheckIn_CMV__Check_in_Date_Time__c.isAccessible() ||
            !Schema.sObjectType.CheckIn_CMV__Visit__c.fields.CheckIn_CMV__Check_out_Date_Time__c.isAccessible()) {
                throw new AuraHandledException('No access to required Visit fields.');
            }
            
            Id userId = UserInfo.getUserId();
            
            // ===== QUERY TODAY'S VISITS =====
            List<CheckIn_CMV__Visit__c> visits = [
            SELECT Id, Name,
                   CheckIn_CMV__Check_in_Date_Time__c,
                   CheckIn_CMV__Check_out_Date_Time__c
            FROM CheckIn_CMV__Visit__c
            WHERE OwnerId = :userId
            AND DAY_ONLY(CreatedDate) = TODAY
            ORDER BY CheckIn_CMV__Check_in_Date_Time__c DESC
        ];
            
            // ===== CHECK ACTIVE VISIT =====
            for(CheckIn_CMV__Visit__c visit : visits){
                
                if(visit.CheckIn_CMV__Check_in_Date_Time__c != null &&
                visit.CheckIn_CMV__Check_out_Date_Time__c == null){
                    
                    result.put('allowCheckIn', false);
                    result.put('visitId', visit.Id);
                    result.put('visitName', visit.Name);
                    
                    return result; // early exit
                }
            }
            
            // ===== NO ACTIVE VISIT =====
            result.put('allowCheckIn', true);
            
        } catch(Exception e){
            result.put('allowCheckIn', false);
            result.put('error', e.getMessage());
        }
        
        return result;
    }
    
    
    @AuraEnabled
    public static List<Account> getAccounts(String recordTypeName) {
        
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new AuraHandledException('No access');
        }
        
        System.debug('Record Type Name in Apex: ' + recordTypeName);
        System.debug('Is Record Type Name Blank? ' + [
            SELECT Id, Name
            FROM Account
            WHERE RecordType.DeveloperName = :recordTypeName
            ORDER BY CreatedDate DESC
        ]);
        
        if (String.isNotBlank(recordTypeName)) {
            return [
            SELECT Id, Name
            FROM Account
            WHERE RecordType.DeveloperName = :recordTypeName
            ORDER BY CreatedDate DESC
        ];
        } else {
            return [
            SELECT Id, Name
            FROM Account
            ORDER BY CreatedDate DESC
        ];
        }
    }
    
    @AuraEnabled
    public static void submitForApproval(Id recordId) {
        Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
        req.setObjectId(recordId);
        Approval.process(req);
    }
    
    // @AuraEnabled
    // public static Id getAccountRecordTypeId(String developerName){
        
        //     if(String.isBlank(developerName)) return null;
        
        //     Account acc = new Account();
        //     acc.RecordTypeId = [ SELECT Id FROM RecordType WHERE SObjectType = 'Account' AND DeveloperName = :developerName LIMIT 1 ].Id;
        //     System.debug('Fetched Record Type Id: ' + acc.RecordTypeId);
        //     return acc.RecordTypeId;
    // }
    
    @AuraEnabled
    public static Id getAccountRecordTypeId(String developerName) {
        
        List<RecordType> rtList = [
        SELECT Id 
        FROM RecordType 
        WHERE SObjectType = 'Account' 
        AND DeveloperName = :developerName
        LIMIT 1
    ];
        
        if (rtList.isEmpty()) {
            throw new AuraHandledException('RecordType not found: ' + developerName);
        }
        
        return rtList[0].Id;
    }
    
    
    // ===== ACCOUNT FUZZY MATCHING LOGIC =====
    
    // ===== OUTPUT OBJECT =====
    public class MatchResult {
        @AuraEnabled public Boolean isFullyMatched = false;
        @AuraEnabled public Boolean isFuzzyMatched = false;
        @AuraEnabled public String message;
    }
    
    // ===== MAIN METHOD =====
    @AuraEnabled
    public static MatchResult checkAccount(String accountName) {
        
        MatchResult result = new MatchResult();
        
        try {
            
            // ===== VALIDATION =====
            if (String.isBlank(accountName)) {
                result.message = 'Account name is empty.';
                return result;
            }
            
            String name = accountName.trim();
            
            // ===== SECURITY (OPTIONAL BUT GOOD) =====
            if (!Schema.sObjectType.Account.isAccessible()) {
                result.message = 'No access to Account.';
                return result;
            }
            
            // ===== EXACT MATCH =====
            List<Account> exact = [
                SELECT Name
                FROM Account
                WHERE Name = :name
                LIMIT 1
            ];
            
            if (!exact.isEmpty()) {
                result.isFullyMatched = true;
                result.message = '❌ Exact match found: ' + exact[0].Name;
                return result;
            }
            
            // ===== FUZZY MATCH =====
            List<Account> candidates = [
                SELECT Name
                FROM Account
                WHERE Name LIKE :('%' + name + '%')
                LIMIT 5
            ];
            
            List<String> matches = new List<String>();
            
            for (Account acc : candidates) {
                
                if (isFuzzy(name, acc.Name)) {
                    matches.add(acc.Name);
                }
            }
            
            if (!matches.isEmpty()) {
                result.isFuzzyMatched = true;
                result.message =
                    '⚠ Similar accounts found:\n• ' +
                    String.join(matches, '\n• ');
                return result;
            }
            
            // ===== NO MATCH =====
            result.message = '✅ No match found. Safe to create.';
            return result;
            
        } catch (Exception e) {
            result.message = 'Error: ' + e.getMessage();
            return result;
        }
    }
    
    // ===== SIMPLE FUZZY LOGIC =====
    private static Boolean isFuzzy(String input, String dbName) {
        
        List<String> words = input.split(' ');
        
        for (String w : words) {
            if (String.isNotBlank(w) &&
            dbName.toLowerCase().contains(w.toLowerCase())) {
                return true;
            }
        }
        return false;
    }
    
    
}