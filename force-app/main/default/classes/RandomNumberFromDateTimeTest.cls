@IsTest
private class RandomNumberFromDateTimeTest {

    @IsTest
    static void testGenerateCode() {

        // Create test Accounts
        List<Account> accList = new List<Account>();
        for(Integer i = 0; i < 3; i++){
            accList.add(new Account(Name = 'Test Account ' + i));
        }
        insert accList;

        // Create test Visit records
        List<CheckIn_CMV__Visit__c> visitList = new List<CheckIn_CMV__Visit__c>();

        for(Integer i = 0; i < 2; i++){
           visitList.add(new CheckIn_CMV__Visit__c());
        }
        insert visitList;

        Test.startTest();

        List<String> inputs = new List<String>{'Dummy Input'};

        List<RandomNumberFromDateTime.OutputWrapper> result =
            RandomNumberFromDateTime.generateCode(inputs);

        Test.stopTest();

        // Assertions
        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'One wrapper should be returned');

        String generatedCode = result[0].uniqueCode;

        System.assertNotEquals(null, generatedCode, 'Generated code should not be null');
        System.assert(generatedCode.startsWith('MAP-'),
            'Generated code should start with MAP-');

        // Verify account and visit counts are appended
        System.assert(
            generatedCode.contains('-32'),
            'Code should contain Account count (3) and Visit count (2)'
        );
    }

    @IsTest
    static void testGenerateCodeWithEmptyInput() {

        Test.startTest();

        List<RandomNumberFromDateTime.OutputWrapper> result =
            RandomNumberFromDateTime.generateCode(new List<String>());

        Test.stopTest();

        System.assertEquals(1, result.size());
        System.assertNotEquals(null, result[0].uniqueCode);
        System.assert(result[0].uniqueCode.startsWith('MAP-'));
    }
}