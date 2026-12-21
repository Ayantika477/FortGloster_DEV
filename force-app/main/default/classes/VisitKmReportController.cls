/**
 * Usecase :
 * This class is used to manage the Visit Checkout process in a field visit application.
 * It allows users to create Account and Contact during checkout, fetch related contacts,
 * update visit details, capture checkout location, calculate travel distance,
 * and ensure proper visit flow by validating active visits before check-in.
 
 * Created By - Ayantika Chakraborty
 * Date - 19-03-2026
 */
public with sharing class VisitKmReportController {
    
    @AuraEnabled(cacheable=true)
    public static List<VisitWrapper> getVisitData(Date startDate, Date endDate){
        
        List<CheckIn_CMV__Visit__c> visits = [
            SELECT Id,
            Name,OwnerId,Owner.Name,Visit_Date__c,
            Distance__c,Adjusted_KM__c,CheckIn_CMV__Check_In_Date_Time__c,
            CheckIn_CMV__Check_out_Date_Time__c
            FROM CheckIn_CMV__Visit__c
            WHERE Visit_Date__c >= :startDate
            AND Visit_Date__c <= :endDate
            ORDER BY Visit_Date__c DESC
        ];
        
        List<VisitWrapper> result = new List<VisitWrapper>();
        
        for(CheckIn_CMV__Visit__c v : visits){
            
            VisitWrapper w = new VisitWrapper();
            w.visitId = v.Id;
            w.visitName = v.Name;
            w.userId = v.OwnerId;
            w.userName = v.Owner.Name;
            w.checkIn = v.CheckIn_CMV__Check_In_Date_Time__c;
            w.checkOut = v.CheckIn_CMV__Check_out_Date_Time__c;
            w.actualKm = v.Distance__c;
            w.adjustedKm = v.Adjusted_KM__c;
            
            result.add(w);
        }
        
        return result;
    }
    
    
    @AuraEnabled
    public static void saveAdjustedKm(List<Map<String,Object>> visits){
        
        System.debug('Received visits from LWC: ' + visits);
        
        List<CheckIn_CMV__Visit__c> updateList = new List<CheckIn_CMV__Visit__c>();
        
        for(Map<String,Object> v : visits){
            
            Id visitId = (Id)v.get('visitId');
            Decimal adjustedKm;
            
            if(v.get('adjustedKm') != null){
                adjustedKm = Decimal.valueOf(String.valueOf(v.get('adjustedKm')));
            }
            
            System.debug('Processing visitId: ' + visitId + ' KM: ' + adjustedKm);
            
            if(visitId == null){
                continue;
            }
            
            updateList.add(new CheckIn_CMV__Visit__c(
                Id = visitId,
            Adjusted_KM__c = adjustedKm
                ));
        }
        
        System.debug('Records to update: ' + updateList);
        
        if(!updateList.isEmpty()){
            update updateList;
        }
    }
    
    
    public class VisitWrapper{
        
        @AuraEnabled public Id visitId;
        @AuraEnabled public String visitName;
        
        @AuraEnabled public String userId;
        @AuraEnabled public String userName;
        
        @AuraEnabled public Datetime checkIn;
        @AuraEnabled public Datetime checkOut;
        
        @AuraEnabled public Decimal actualKm;
        @AuraEnabled public Decimal adjustedKm;
        
    }
}