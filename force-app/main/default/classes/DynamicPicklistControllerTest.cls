@IsTest
private class DynamicPicklistControllerTest {

    @IsTest
    static void testGetPicklistValues_Success() {

        List<String> fields = new List<String>{
            'StageName',          // Picklist
            'Type',               // Picklist
            'Name'                // Non-picklist
        };

        Test.startTest();

        Map<String, List<Map<String, String>>> result =
            DynamicPicklistController.getPicklistValues(
                'Opportunity',
                fields
            );

        Test.stopTest();

        System.assertNotEquals(null, result);

        // Picklist fields should exist
        System.assert(result.containsKey('StageName'));
        System.assert(result.containsKey('Type'));

        // Non-picklist field should be skipped
        System.assert(!result.containsKey('Name'));

        // Verify options are returned
        System.assert(result.get('StageName').size() > 0);
        System.assert(result.get('Type').size() > 0);

        // Verify label/value structure
        Map<String, String> firstOption = result.get('StageName')[0];

        System.assert(firstOption.containsKey('label'));
        System.assert(firstOption.containsKey('value'));
    }



    @IsTest
    static void testGetPicklistValues_BlankObjectName() {

        Test.startTest();

        Map<String, List<Map<String, String>>> result =
            DynamicPicklistController.getPicklistValues(
                '',
                new List<String>{'StageName'}
            );

        Test.stopTest();

        System.assertEquals(0, result.size());
    }

    @IsTest
    static void testGetPicklistValues_NullFieldList() {

        Test.startTest();

        Map<String, List<Map<String, String>>> result =
            DynamicPicklistController.getPicklistValues(
                'Opportunity',
                null
            );

        Test.stopTest();

        System.assertEquals(0, result.size());
    }

    @IsTest
    static void testGetPicklistValues_EmptyFieldList() {

        Test.startTest();

        Map<String, List<Map<String, String>>> result =
            DynamicPicklistController.getPicklistValues(
                'Opportunity',
                new List<String>()
            );

        Test.stopTest();

        System.assertEquals(0, result.size());
    }

    @IsTest
    static void testGetPicklistValues_InvalidFieldName() {

        Test.startTest();

        Map<String, List<Map<String, String>>> result =
            DynamicPicklistController.getPicklistValues(
                'Opportunity',
                new List<String>{'Invalid_Field__c'}
            );

        Test.stopTest();

        System.assertEquals(0, result.size());
    }
}