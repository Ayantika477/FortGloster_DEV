/*
 Usecase: Validate whether a user already has an active (ongoing) visit 
 to enforce single active visit constraint.

 Functional Logic:
 1. Query Visit records for current user where:
    - Check-In is NOT NULL
    - Check-Out is NULL
 2. If such record exists → return TRUE (active visit present)
 3. If no such record → return FALSE

 Purpose:
 - Prevent multiple visits from being active simultaneously
 - Used in LWC to control Check-In button visibility
 - Ensures proper visit flow:
     DayIn → Visit CheckIn → Visit CheckOut → Next Visit → DayOut

 Integration Context:
 - Supports distance calculation flow:
     • Previous location → Current Check-In
     • Check-In → Check-Out
 - Helps maintain correct travel sequence

 Created By - Ayantika Chakraborty
 Date - 19-03-2026
*/
public with sharing class VisitVisibilityController {

    @AuraEnabled(cacheable=true)
    public static Boolean hasOpenVisit() {
        
        List<CheckIn_CMV__Visit__c> visits = [
            SELECT Id 
            FROM CheckIn_CMV__Visit__c
            WHERE OwnerId = :UserInfo.getUserId()
            AND CheckIn_CMV__Check_in_Date_Time__c != null
            AND CheckIn_CMV__Check_out_Date_Time__c = null
            LIMIT 1
        ];

        return !visits.isEmpty();
    }
}