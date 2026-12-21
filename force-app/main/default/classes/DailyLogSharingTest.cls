@isTest
public class DailyLogSharingTest {

    @isTest
    static void testSharing() {

        // ✅ Get any profile
        Profile p = [SELECT Id FROM Profile LIMIT 1];

        // ✅ Unique value to avoid duplicate username error
        String unique = String.valueOf(System.currentTimeMillis());

        // ✅ Create Nitish user
        User nitish = new User(
            FirstName = 'Nitish',
            LastName = 'Achariya',
            Email = 'nitish@test.com',
            Username = 'nitish' + unique + '@test.com',
            Alias = 'nit',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = p.Id,
            LanguageLocaleKey = 'en_US'
        );

        // ✅ Create Antoni user
        User antoni = new User(
            FirstName = 'Antoni',
            LastName = 'Rinesh',
            Email = 'antoni@test.com',
            Username = 'antoni' + unique + '@test.com',
            Alias = 'ant',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = p.Id,
            LanguageLocaleKey = 'en_US'
        );

        insert new List<User>{ nitish, antoni };

        Daily_Log__c log;

        // ✅ Create Daily Log as Nitish
        System.runAs(nitish) {
            log = new Daily_Log__c(
                Date__c = Date.today()
            );
            insert log;
        }

        // ✅ Execute Queueable
        Test.startTest();

        System.enqueueJob(
            new DailyLogSharingQueueable(
                new Set<Id>{log.Id},
                nitish.Id,
                antoni.Id
            )
        );

        Test.stopTest();

        // ✅ Verify sharing
        List<Daily_Log__Share> shares = [
            SELECT UserOrGroupId, AccessLevel
            FROM Daily_Log__Share
            WHERE ParentId = :log.Id
        ];

        System.assert(shares.size() > 0, 'Share should be created');

        Boolean found = false;

        for (Daily_Log__Share s : shares) {
            if (s.UserOrGroupId == antoni.Id) {
                found = true;
                System.assertEquals('Edit', s.AccessLevel);
            }
        }

        System.assert(found, 'Antoni should have access');
    }
}