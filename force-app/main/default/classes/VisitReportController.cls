public with sharing class VisitReportController {
    
    @AuraEnabled(cacheable=true)
    public static List<VisitReportWrapper> getUserVisitData(Date fromDate, Date toDate) {
        
        Id userId = UserInfo.getUserId();
        
        // Default last 7 days
        if(fromDate == null || toDate == null){
            toDate = System.today();
            fromDate = toDate.addDays(-7);
        }
        
        // 🔹 Get logged-in user (for profile check only)
        User loggedInUser = [
            SELECT Id, Name, Profile.Name
            FROM User
            WHERE Id = :userId
            LIMIT 1
        ];
        
        // 🔹 Admin check
        Boolean isAdmin = loggedInUser.Profile.Name == 'System Administrator' ||
                          loggedInUser.Profile.Name == 'FG Admin' ||
                          loggedInUser.Profile.Name == 'FG Super Admin';
        
        // 🔹 Fetch Visits
        List<CheckIn_CMV__Visit__c> visits;
        
        if(isAdmin){
            visits = [
                SELECT Id, Name,
                    Visit_Date__c,
                    Type__c,
                    Customer_Status__c,
                    Purpose_Of_Visit__c,
                    CheckIn_CMV__Check_in_Date_Time__c,
                    CheckIn_CMV__Check_out_Date_Time__c,
                    Check_in_Address__c,
                    Check_out_Address__c,

                    CheckIn_CMV__Account__r.Name,
                    CheckIn_CMV__Account__r.Type,
                    CheckIn_CMV__Account__r.Subject__c,
                    CheckIn_CMV__Account__r.Contact_Person__c,
                    CheckIn_CMV__Account__r.BillingState,

                    Adjusted_KM__c,

                    Daily_Log__r.Id,
                    Daily_Log__r.Name,
                    Daily_Log__r.Total_KM__c,

                    OwnerId,
                    Owner.Name,
                    Owner.Profile.Name

                FROM CheckIn_CMV__Visit__c
                WHERE Visit_Date__c >= :fromDate
                AND Visit_Date__c <= :toDate
                ORDER BY Visit_Date__c DESC
            ];
        } else {
            visits = [
                SELECT Id, Name,
                    Visit_Date__c,
                    Type__c,
                    Customer_Status__c,
                    Purpose_Of_Visit__c,
                    CheckIn_CMV__Check_in_Date_Time__c,
                    CheckIn_CMV__Check_out_Date_Time__c,
                    Check_in_Address__c,
                    Check_out_Address__c,

                    CheckIn_CMV__Account__r.Name,
                    CheckIn_CMV__Account__r.Type,
                    CheckIn_CMV__Account__r.Subject__c,
                    CheckIn_CMV__Account__r.Contact_Person__c,
                    CheckIn_CMV__Account__r.BillingState,

                    Adjusted_KM__c,

                    Daily_Log__r.Id,
                    Daily_Log__r.Name,
                    Daily_Log__r.Total_KM__c,

                    OwnerId,
                    Owner.Name,
                    Owner.Profile.Name

                FROM CheckIn_CMV__Visit__c
                WHERE OwnerId = :userId
                AND Visit_Date__c >= :fromDate
                AND Visit_Date__c <= :toDate
                ORDER BY Visit_Date__c DESC
            ];
        }
        
        // 🔹 Collect OwnerIds
        Set<Id> ownerIds = new Set<Id>();
        for(CheckIn_CMV__Visit__c v : visits){
            if(v.OwnerId != null){
                ownerIds.add(v.OwnerId);
            }
        }
        
        // 🔹 Fetch Users (IMPORTANT FIX)
        Map<Id, User> userMap = new Map<Id, User>(
            [SELECT Id, Name, Profile.Name, State__c, Region__c 
             FROM User 
             WHERE Id IN :ownerIds]
        );
        
        // 🔹 Prepare Result
        List<VisitReportWrapper> result = new List<VisitReportWrapper>();
        
        for(CheckIn_CMV__Visit__c v : visits){
            result.add(new VisitReportWrapper(v, userMap));
        }
        
        return result;
    }
    
    
    // ================= WRAPPER =================
    
    public class VisitReportWrapper {
        
        @AuraEnabled public String fullName;
        @AuraEnabled public String profileName;
        @AuraEnabled public String userState;
        @AuraEnabled public String region;
        
        @AuraEnabled public String bpName;
        @AuraEnabled public String accType;
        @AuraEnabled public String subject;
        @AuraEnabled public String contactPerson;
        @AuraEnabled public String billToState;
        
        @AuraEnabled public String visitNumber;
        @AuraEnabled public String visitType;
        @AuraEnabled public String customerStatus;
        @AuraEnabled public String purpose;
        @AuraEnabled public Datetime checkIn;
        @AuraEnabled public Datetime checkOut;
        @AuraEnabled public String checkInAddress;
        @AuraEnabled public String checkOutAddress;
        
        @AuraEnabled public String dailyLogName;
        @AuraEnabled public String totalKM;
        @AuraEnabled public Decimal adjustKM;
        
        @AuraEnabled public String visitUrl;
        @AuraEnabled public String dailyLogUrl;
        
        
        public VisitReportWrapper(CheckIn_CMV__Visit__c v, Map<Id, User> userMap){
            
            // 🔹 Correct Owner User
            User ownerUser = userMap.get(v.OwnerId);
            
            fullName = ownerUser != null ? ownerUser.Name : '';
            profileName = ownerUser != null ? ownerUser.Profile.Name : '';
            userState = ownerUser != null ? ownerUser.State__c : '';
            region = ownerUser != null ? ownerUser.Region__c : '';
            
            // 🔹 Account
            bpName = v.CheckIn_CMV__Account__r != null ? v.CheckIn_CMV__Account__r.Name : '';
            accType = v.CheckIn_CMV__Account__r != null ? v.CheckIn_CMV__Account__r.Type : '';
            subject = v.CheckIn_CMV__Account__r != null ? (String)v.CheckIn_CMV__Account__r.get('Subject__c') : '';
            contactPerson = v.CheckIn_CMV__Account__r != null ? (String)v.CheckIn_CMV__Account__r.get('Contact_Person__c') : '';
            billToState = v.CheckIn_CMV__Account__r != null ? v.CheckIn_CMV__Account__r.BillingState : '';
            
            // 🔹 Visit
            visitNumber = v.Name;
            visitType = v.Type__c;
            customerStatus = v.Customer_Status__c;
            purpose = v.Purpose_Of_Visit__c;
            checkIn = v.CheckIn_CMV__Check_in_Date_Time__c;
            checkOut = v.CheckIn_CMV__Check_out_Date_Time__c;
            checkInAddress = v.Check_in_Address__c;
            checkOutAddress = v.Check_out_Address__c;
            
            // 🔹 KM
            totalKM = v.Daily_Log__r != null ? v.Daily_Log__r.Total_KM__c : '0.0 km';
            adjustKM = v.Adjusted_KM__c != null ? v.Adjusted_KM__c : 0.0;
            
            // 🔹 Daily Log
            dailyLogName = v.Daily_Log__r != null ? v.Daily_Log__r.Name : '';
            
            // 🔹 Links
            visitUrl = '/' + v.Id;
            dailyLogUrl = v.Daily_Log__r != null ? '/' + v.Daily_Log__r.Id : '';
        }
    }
}