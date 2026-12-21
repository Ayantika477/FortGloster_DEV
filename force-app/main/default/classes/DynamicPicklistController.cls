public with sharing class DynamicPicklistController {

    @AuraEnabled(cacheable=true)
    public static Map<String, List<Map<String, String>>> getPicklistValues(
        String objectApiName,
        List<String> fieldApiNames
    ) {
        Map<String, List<Map<String, String>>> result = new Map<String, List<Map<String, String>>>();

        if (String.isBlank(objectApiName) || fieldApiNames == null || fieldApiNames.isEmpty()) {
            return result;
        }

        Schema.SObjectType objType = Schema.getGlobalDescribe().get(objectApiName);

        if (objType == null) {
            throw new AuraHandledException('Invalid Object Name');
        }

        Map<String, Schema.SObjectField> fieldMap = objType.getDescribe().fields.getMap();

        for (String fieldName : fieldApiNames) {
            if (!fieldMap.containsKey(fieldName)) continue;

            Schema.DescribeFieldResult fieldDesc = fieldMap.get(fieldName).getDescribe();

            if (fieldDesc.getType() != Schema.DisplayType.Picklist) continue;

            List<Map<String, String>> options = new List<Map<String, String>>();

            for (Schema.PicklistEntry entry : fieldDesc.getPicklistValues()) {
                if (entry.isActive()) {
                    options.add(new Map<String, String>{
                        'label' => entry.getLabel(),
                        'value' => entry.getValue()
                    });
                }
            }

            result.put(fieldName, options);
        }

        return result;
    }
}