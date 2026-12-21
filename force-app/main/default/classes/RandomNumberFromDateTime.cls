/**
 * Usecase :
 * This class is used to generate a unique, human-readable code using the current Date and Time
 * along with a random component. The generated code is designed to be unique across records
 * and is primarily used for mapping related records in the system.
 *
 * Key Purpose:
 * - Generate a unique reference code that can be shared between multiple objects
 *   (e.g., Visit and Account) to establish a logical relationship.
 *
 * Functional Behavior:
 * 1. The method is invoked from Flow without requiring any meaningful input.
 * 2. It generates a unique code in the format:
 *      MAP-YYYYMMDD-HHMMSS-RANDOM
 *
 * 3. Components of the code:
 *      • Prefix (MAP) → Indicates mapping reference
 *      • Date (YYYYMMDD) → Record creation date
 *      • Time (HHMMSS) → Record creation time
 *      • Random (4 digits) → Ensures uniqueness for concurrent transactions
 *
 * Usage:
 * - Called from Flow during record creation (Visit or Account).
 * - The generated code is stored in a custom field (e.g., Unique_Code__c).
 * - The same code can be reused across related records to link them without a direct lookup.
 *
 * Example Output:
 *      MAP-20260320-162530-4821
 *
 * Best Practice:
 * - Store this value in a Text field marked as:
 *      • Unique = TRUE
 *      • External ID = TRUE
 *
 * Created By - Ayantika Chakraborty
 * Date - 20-03-2026
 */
public class RandomNumberFromDateTime {
    
    public class OutputWrapper {
        @InvocableVariable
        public String uniqueCode;
    }
    
    @InvocableMethod(label='Generate Unique Code')
    public static List<OutputWrapper> generateCode(List<String> inputs){
        
        List<OutputWrapper> result = new List<OutputWrapper>();
        
        // 👉 We IGNORE input completely
        
        OutputWrapper out = new OutputWrapper();
        
        // 🔹 DATE + TIME
        DateTime nowDT = System.now();
        String datePart = nowDT.format('yyyyMMdd');
        String timePart = nowDT.format('HHmmss');

        // Collect length of Account & Visit
        Integer accountLength = [SELECT COUNT() FROM Account];
        Integer visitLength = [SELECT COUNT() FROM CheckIn_CMV__Visit__c];

        // 🔹 RANDOM
        Integer rand = Math.abs(Crypto.getRandomInteger());
        String randomPart = String.valueOf(rand).substring(0, 4) + '-' + String.valueOf(accountLength) + String.valueOf(visitLength);
        
        // 🔹 FINAL UNIQUE CODE
        out.uniqueCode = 'MAP-' + datePart + '-' + timePart + '-' + randomPart;
        
        result.add(out);
        
        return result;
    }
}