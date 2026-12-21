/*
Usecase:
    Account validation for Flow (Duplicate Prevention & Suggestion Engine)
    
Business Requirement:
    - Prevent duplicate Account creation.
    - Provide intelligent suggestions when similar Accounts exist.
    - Allow creation only when no duplicates are found.
    
Behavior:
    1. Exact Match:
    - If Account Name exactly matches existing record
    - Block creation
    - Show error message
    
2. Partial Match:
    - If similar Account names exist
    - Show warning message with list of matching Accounts
    - Allow user decision
    
3. No Match:
    - Allow Account creation
    
Security:
    - Enforces Object-level CRUD (Account Read)
    - Enforces Field-level Security (Account.Name)
    
Output:
    - isExactMatch → TRUE/FALSE
    - isPartialMatch → TRUE/FALSE
    - message → User-friendly message
    - matchedAccounts → Comma-separated names
    
Best Practices:
    - Bulk-safe (handles multiple inputs)
    - No SOQL in loop
    - Defensive null checks
    - Secure dynamic query (escaped input)
    
Created By - Ayantika Chakraborty
    Date - 22-03-2026
     */

     /*
public with sharing class AccountFuzzyMatcher {
    
    // ================= INPUT =================
    public class FlowInput {
        @InvocableVariable(required=true)
        public String accountName;
    }
    
    // ================= OUTPUT =================
    public class FlowOutput {
        
        @InvocableVariable
        public Boolean isExactMatch = false;
        
        @InvocableVariable
        public Boolean isPartialMatch = false;
        
        @InvocableVariable
        public String message;
        
        @InvocableVariable
        public String matchedAccounts; // comma separated
    }
    
    // ================= MAIN METHOD =================
    @InvocableMethod(label='Check Account Match')
    public static List<FlowOutput> checkMatch(List<FlowInput> inputs){
        
        List<FlowOutput> outputs = new List<FlowOutput>();
        
        try {
            
            // ================= CRUD CHECK =================
            if (!Schema.sObjectType.Account.isAccessible()) {
                for(FlowInput input : inputs){
                    FlowOutput out = new FlowOutput();
                    out.message = 'You do not have access to Account records.';
                    outputs.add(out);
                }
                return outputs;
            }
            
            // ================= FLS CHECK =================
            if (!Schema.sObjectType.Account.fields.Name.isAccessible()) {
                for(FlowInput input : inputs){
                    FlowOutput out = new FlowOutput();
                    out.message = 'You do not have access to Account Name field.';
                    outputs.add(out);
                }
                return outputs;
            }
            
            // ================= COLLECT INPUT NAMES =================
            Set<String> inputNames = new Set<String>();
            Map<String, FlowInput> inputMap = new Map<String, FlowInput>();
            
            for(FlowInput input : inputs){
                if(String.isNotBlank(input.accountName)){
                    String cleanName = input.accountName.trim();
                    inputNames.add(cleanName);
                    inputMap.put(cleanName, input);
                }
            }
            
            // ================= EXACT MATCH QUERY =================
            Map<String, Account> exactMatchMap = new Map<String, Account>();
            
            if(!inputNames.isEmpty()){
                for(Account acc : [
                    SELECT Id, Name
                    FROM Account
                    WHERE Name IN :inputNames
                ]){
                    exactMatchMap.put(acc.Name, acc);
                }
            }
            
            // ================= PROCESS EACH INPUT =================
            for(FlowInput input : inputs){
                
                FlowOutput out = new FlowOutput();
                
                if(String.isBlank(input.accountName)){
                    out.message = 'Account name is empty.';
                    outputs.add(out);
                    continue;
                }
                
                String inputName = input.accountName.trim();
                
                // ================= EXACT MATCH =================
                if(exactMatchMap.containsKey(inputName)){
                    out.isExactMatch = true;
                    
                    out.message =
                        '❌ Duplicate Account Found.\n\n' +
                        'An account with the same name already exists:\n' +
                        '• ' + exactMatchMap.get(inputName).Name + '\n\n' +
                        'Please use the existing account instead of creating a new one.';
                    
                    outputs.add(out);
                    continue;
                }
                
                // ================= PARTIAL MATCH =================
                List<String> words = inputName.split(' ');
                List<String> conditions = new List<String>();
                
                for(String w : words){
                    if(!String.isBlank(w)){
                        conditions.add('Name LIKE \'%' + String.escapeSingleQuotes(w) + '%\'');
                    }
                }
                
                if(!conditions.isEmpty()){
                    
                    String query =
                        'SELECT Name FROM Account WHERE ' +
                        String.join(conditions, ' OR ') +
                        ' LIMIT 5';
                    
                    List<Account> partialMatches = Database.query(query);
                    
                    if(!partialMatches.isEmpty()){
                        
                        List<String> names = new List<String>();
                        
                        for(Account acc : partialMatches){
                            names.add(acc.Name);
                        }
                        
                        out.isPartialMatch = true;
                        out.matchedAccounts = String.join(names, ', ');
                        
                        out.message =
                            '⚠ Potential duplicate detected.\n\n' +
                            'This account name partially matches existing records.\n' +
                            'If you want to proceed, click "Next".\n' +
                            'Otherwise, click "Previous" to change the account name.\n\n' +
                            'Matching Accounts:\n• ' +
                            String.join(names, '\n• ');
                        
                        outputs.add(out);
                        continue;
                    }
                }
                
                // ================= NO MATCH =================
                out.message =
                    '✅ No similar account found.\n' +
                    'You can safely proceed with account creation.';
                
                outputs.add(out);
            }
            
        } catch(Exception e){
            
            for(FlowInput input : inputs){
                FlowOutput out = new FlowOutput();
                out.message = 'Error: ' + e.getMessage();
                outputs.add(out);
            }
        }
        
        return outputs;
    }
}
*/

public with sharing class AccountFuzzyMatcher {

    public class FlowInput {
        @InvocableVariable(required=true)
        public String accountName;
    }

    public class FlowOutput {
        @InvocableVariable public Boolean isExactMatch = false;
        @InvocableVariable public Boolean isPartialMatch = false;
        @InvocableVariable public String message;
        @InvocableVariable public String matchedAccounts;
    }

    // ===== MAIN METHOD =====
    @InvocableMethod(label='Check Account Match')
    public static List<FlowOutput> checkMatch(List<FlowInput> inputs){

        try {

            validateSecurity();

            Set<String> inputNames = collectInputNames(inputs);
            Map<String, Account> exactMatchMap = fetchExactMatches(inputNames);
            List<Account> partialCandidates = fetchPartialCandidates(inputs);

            return processInputs(inputs, exactMatchMap, partialCandidates);

        } catch(Exception e){
            return buildErrorOutputs(inputs, 'Error: ' + e.getMessage());
        }
    }

    // ===== SECURITY =====
    private static void validateSecurity(){

        if (!Schema.sObjectType.Account.isAccessible()) {
            throw new AuraHandledException('No access to Account.');
        }

        if (!Schema.sObjectType.Account.fields.Name.isAccessible()) {
            throw new AuraHandledException('No access to Account Name.');
        }
    }

    // ===== INPUT COLLECTION =====
    private static Set<String> collectInputNames(List<FlowInput> inputs){

        Set<String> names = new Set<String>();

        for(FlowInput input : inputs){
            if(String.isNotBlank(input.accountName)){
                names.add(input.accountName.trim());
            }
        }
        return names;
    }

    // ===== EXACT MATCH =====
    private static Map<String, Account> fetchExactMatches(Set<String> names){

        Map<String, Account> mapAcc = new Map<String, Account>();

        if(names.isEmpty()) {
            return mapAcc;
        }

        for(Account acc : [
            SELECT Id, Name FROM Account WHERE Name IN :names
        ]){
            mapAcc.put(acc.Name, acc);
        }

        return mapAcc;
    }

    // ===== PARTIAL MATCH BASE DATA =====
    private static List<Account> fetchPartialCandidates(List<FlowInput> inputs){

        Set<String> words = new Set<String>();

        for(FlowInput input : inputs){
            if(String.isNotBlank(input.accountName)){
                for(String w : input.accountName.split(' ')){
                    if(String.isNotBlank(w)){
                        words.add(w);
                    }
                }
            }
        }

        if(words.isEmpty()) {
            return new List<Account>();
        }

        // safe static query
        return [
            SELECT Name FROM Account
            WHERE Name LIKE :('%' + words.iterator().next() + '%')
            LIMIT 50
        ];
    }

    // ===== PROCESS =====
    private static List<FlowOutput> processInputs(
        List<FlowInput> inputs,
        Map<String, Account> exactMatchMap,
        List<Account> candidates
    ){

        List<FlowOutput> outputs = new List<FlowOutput>();

        for(FlowInput input : inputs){

            FlowOutput out = new FlowOutput();

            if(String.isBlank(input.accountName)){
                out.message = 'Account name is empty.';
                outputs.add(out);
                continue;
            }

            String name = input.accountName.trim();

            if(exactMatchMap.containsKey(name)){
                outputs.add(buildExactMatchOutput(name, exactMatchMap.get(name)));
                continue;
            }

            List<String> partialMatches = findPartialMatches(name, candidates);

            if(!partialMatches.isEmpty()){
                outputs.add(buildPartialMatchOutput(partialMatches));
                continue;
            }

            out.message = '✅ No similar account found.\nYou can safely proceed.';
            outputs.add(out);
        }

        return outputs;
    }

    // ===== PARTIAL MATCH LOGIC =====
    private static List<String> findPartialMatches(String inputName, List<Account> candidates){

        List<String> matches = new List<String>();

        for(Account acc : candidates){

            if(isPartialMatch(inputName, acc.Name)){
                matches.add(acc.Name);
            }

            if(matches.size() == 5) 
            {
                break;
            }
        }

        return matches;
    }

    private static Boolean isPartialMatch(String inputName, String dbName){

        for(String w : inputName.split(' ')){
            if(String.isNotBlank(w) && dbName.toLowerCase().contains(w.toLowerCase())){
                return true;
            }
        }
        return false;
    }

    // ===== OUTPUT BUILDERS =====
    private static FlowOutput buildExactMatchOutput(String inputName, Account acc){

        FlowOutput out = new FlowOutput();
        out.isExactMatch = true;

        out.message =
            '❌ Duplicate Account Found.\n\n' +
            'An account already exists:\n• ' + acc.Name;

        return out;
    }

    private static FlowOutput buildPartialMatchOutput(List<String> names){

        FlowOutput out = new FlowOutput();
        out.isPartialMatch = true;
        out.matchedAccounts = String.join(names, ', ');

        out.message =
            '⚠ Potential duplicate detected.\n\n' +
            'This account name partially matches existing records.\n' +
            'Click "Next" to continue or "Previous" to modify.\n\n' +
            'Matching Accounts:\n• ' +
            String.join(names, '\n• ');

        return out;
    }

    private static List<FlowOutput> buildErrorOutputs(List<FlowInput> inputs, String msg){

        List<FlowOutput> outputs = new List<FlowOutput>();

        for(FlowInput input : inputs){
            FlowOutput out = new FlowOutput();
            out.message = msg;
            outputs.add(out);
        }

        return outputs;
    }
}