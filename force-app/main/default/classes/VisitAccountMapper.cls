/**
 * Usecase :
 * This class is responsible for creating Visit records and automatically
 * associating them with Account records using a shared Unique Number.
 *
 * Business Requirement:
 * - Visits are submitted from Flow without being saved.
 * - Each Visit contains a Unique_Number__c.
 * - System must:
 *      1. Match Account using Unique_Number__c
 *      2. Create Visit record
 *      3. Auto-populate Account lookup (CheckIn_CMV__Account__c)
 *
 * Functional Behavior:
 * 1. Accepts Visit records (without Id) from Flow.
 * 2. Extracts Unique_Number__c from each Visit.
 * 3. Queries Account records using these Unique Numbers.
 * 4. Maps Visit → Account (if match found).
 * 5. Creates Visit records with mapped Account.
 * 6. Returns summary:
 *      • Matched (Account linked)
 *      • Not Matched (no Account found)
 *
 * Security (IMPORTANT):
 * - Enforces Object-level CRUD:
 *      • Read access on Account
 *      • Create access on Visit
 * - Enforces Field-level Security (FLS):
 *      • Only allowed fields are set
 *
 * Output:
 * - "✅ Created & Matched: X | ❌ Created without Match: Y"
 *
 * Example:
 *      Input:
 *          Visit → Unique_Number__c = ABC123
 *
 *      Account:
 *          Account → Unique_Number__c = ABC123
 *
 *      Result:
 *          Visit created and linked to Account
 *
 * Best Practices Followed:
 * - Bulk-safe (handles multiple records)
 * - No DML inside loop
 * - Defensive null checks
 * - Security enforced (CRUD + FLS)
 *
 * Created By - Ayantika Chakraborty
 * Date - 22-03-2026
 */


public with sharing class VisitAccountMapper {
    
    // ===== INPUT =====
    public class FlowInput {
        @InvocableVariable(required=true)
        public List<CheckIn_CMV__Visit__c> visits;
    }
    
    // ===== OUTPUT =====
    public class FlowOutput {
        @InvocableVariable
        public String message;
    }
    
    // ===== WRAPPER =====
    private class ResultWrapper {
        List<CheckIn_CMV__Visit__c> visitsToInsert = new List<CheckIn_CMV__Visit__c>();
        Integer matched = 0;
        Integer notMatched = 0;
    }
    
    // ===== MAIN METHOD =====
    @InvocableMethod(label='Create Visits with Account Mapping')
    public static List<FlowOutput> mapVisits(List<FlowInput> inputs){
        
        List<FlowOutput> outputs = new List<FlowOutput>();
        FlowOutput out = new FlowOutput();
        
        try {
            
            validateSecurity();
            
            List<CheckIn_CMV__Visit__c> inputVisits = collectVisits(inputs);
            
            if(inputVisits.isEmpty()){
                out.message = 'No Visit records provided.';
                outputs.add(out);
                return outputs;
            }
            
            Set<String> uniqueCodes = collectUniqueCodes(inputVisits);
            
            Map<String, Account> accountMap = fetchAccounts(uniqueCodes);
            
            ResultWrapper result = prepareVisits(inputVisits, accountMap);
            
            insertVisits(result.visitsToInsert);
            
            out.message =
                '✅ Created & Matched: ' + result.matched +
                ' | ❌ Created without Match: ' + result.notMatched;
            
        } catch(Exception e){
            out.message = 'Error: ' + e.getMessage();
        }
        
        outputs.add(out);
        return outputs;
    }
    
    // ===== SECURITY CHECK =====
    private static void validateSecurity(){
        
        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new AuraHandledException('No access to Account object.');
        }
        
        if (!Schema.sObjectType.CheckIn_CMV__Visit__c.isCreateable()) {
            throw new AuraHandledException('No permission to create Visit records.');
        }
    }
    
    // ===== COLLECT VISITS =====
    private static List<CheckIn_CMV__Visit__c> collectVisits(List<FlowInput> inputs){
        
        List<CheckIn_CMV__Visit__c> inputVisits = new List<CheckIn_CMV__Visit__c>();
        
        for(FlowInput input : inputs){
            if(input.visits != null){
                inputVisits.addAll(input.visits);
            }
        }
        
        return inputVisits;
    }
    
    // ===== COLLECT UNIQUE CODES =====
    private static Set<String> collectUniqueCodes(List<CheckIn_CMV__Visit__c> visits){
        
        Set<String> uniqueCodes = new Set<String>();
        
        for(CheckIn_CMV__Visit__c v : visits){
            if(String.isNotBlank(v.Unique_Number__c)){
                uniqueCodes.add(v.Unique_Number__c);
            }
        }
        
        return uniqueCodes;
    }
    
    // ===== FETCH ACCOUNTS =====
    private static Map<String, Account> fetchAccounts(Set<String> uniqueCodes){
        
        Map<String, Account> accountMap = new Map<String, Account>();
        
        if(uniqueCodes.isEmpty()){
            return accountMap;
        }
        
        for(Account acc : [
            SELECT Id, Unique_Number__c
            FROM Account
            WHERE Unique_Number__c IN :uniqueCodes
        ]){
            accountMap.put(acc.Unique_Number__c, acc);
        }
        
        return accountMap;
    }
    
    // ===== PREPARE VISITS =====
    private static ResultWrapper prepareVisits(
        List<CheckIn_CMV__Visit__c> visits,
    Map<String, Account> accountMap
    ){
        
        ResultWrapper result = new ResultWrapper();
        
        for(CheckIn_CMV__Visit__c v : visits){
            
            CheckIn_CMV__Visit__c newVisit = buildVisitRecord(v);
            
            handleAccountMapping(v, newVisit, accountMap, result);
            
            result.visitsToInsert.add(newVisit);
        }
        
        return result;
    }
    
    // ===== BUILD VISIT (FLS SAFE) =====
    private static CheckIn_CMV__Visit__c buildVisitRecord(CheckIn_CMV__Visit__c v){
        
        CheckIn_CMV__Visit__c newVisit = new CheckIn_CMV__Visit__c();
        
        if(Schema.sObjectType.CheckIn_CMV__Visit__c.fields.Type__c.isCreateable()){
            newVisit.Type__c = v.Type__c;
        }
        
        if(Schema.sObjectType.CheckIn_CMV__Visit__c.fields.Visit_Date__c.isCreateable()){
            newVisit.Visit_Date__c = v.Visit_Date__c;
        }
        
        if(Schema.sObjectType.CheckIn_CMV__Visit__c.fields.Unique_Number__c.isCreateable()){
            newVisit.Unique_Number__c = v.Unique_Number__c;
        }
        
        if(Schema.sObjectType.CheckIn_CMV__Visit__c.fields.Purpose_Of_Visit__c.isCreateable()){
            newVisit.Purpose_Of_Visit__c = v.Purpose_Of_Visit__c;
        }
        
        if(Schema.sObjectType.CheckIn_CMV__Visit__c.fields.Daily_Log__c.isCreateable()){
            newVisit.Daily_Log__c = v.Daily_Log__c;
        }
        
        return newVisit;
    }
    
    // ===== ACCOUNT MAPPING =====
    private static void handleAccountMapping(
        CheckIn_CMV__Visit__c v,
    CheckIn_CMV__Visit__c newVisit,
    Map<String, Account> accountMap,
    ResultWrapper result
    ){
        
        if(String.isNotBlank(v.Unique_Number__c) && accountMap.containsKey(v.Unique_Number__c)){
            
            if(Schema.sObjectType.CheckIn_CMV__Visit__c.fields.CheckIn_CMV__Account__c.isCreateable()){
                newVisit.CheckIn_CMV__Account__c = accountMap.get(v.Unique_Number__c).Id;
            }
            
            result.matched++;
            
        } else {
            result.notMatched++;
        }
    }
    
    // ===== INSERT =====
    private static void insertVisits(List<CheckIn_CMV__Visit__c> visits){
        
        if(!visits.isEmpty()){
            insert visits;
        }
    }
}