public with sharing class lazyLoadingTabel {
    @auraEnabled(cacheable=true)
    public static List<Account> load500Data() {
        return [SELECT Id, Name, Industry, Phone FROM Account ORDER BY Name LIMIT 10];   
    }

    @auraEnabled(cacheable=true)
    public static List<Account> loadMoreData(String lastName, String lastId) {
        return [SELECT Id, Name, Industry, Phone FROM Account where Name > :lastName OR (Name = :lastName AND Id > :lastId)
        ORDER BY Name,Id LIMIT 10];   
    }

    @auraEnabled(cacheable=true)
    public static Integer getTotalAccounts() {
        AggregateResult result = [SELECT COUNT(Id) totalAccount FROM Account];
        return (Integer) result.get('totalAccount');
    }

    
}