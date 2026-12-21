@isTest
public class VisitReportControllerTest {

    @testSetup
    static void setupData() {

        // 🔹 Get Profiles
        Profile adminProfile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        // 🔹 Create Admin User
        User adminUser = new User(
            FirstName = 'Admin',
            LastName = 'User',
            Email = 'admin@test.com',
            Username = 'admin' + System.currentTimeMillis() + '@test.com',
            Alias = 'adusr',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = adminProfile.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert adminUser;

        // 🔹 Create Normal User
        User normalUser = new User(
            FirstName = 'Normal',
            LastName = 'User',
            Email = 'normal@test.com',
            Username = 'normal' + System.currentTimeMillis() + '@test.com',
            Alias = 'nrusr',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = standardProfile.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert normalUser;

        // 🔹 Create Account
        Account acc = new Account(
            Name = 'Test Account',
            Type = 'Customer',
            BillingState = 'WB'
        );
        acc.put('Subject__c', 'Test Subject');
        acc.put('Contact_Person__c', 'Test Contact');
        insert acc;

        // 🔹 Create Visit Records (NO Name field, NO Daily Log)
        List<CheckIn_CMV__Visit__c> visits = new List<CheckIn_CMV__Visit__c>();

        for(Integer i = 0; i < 5; i++){
            visits.add(new CheckIn_CMV__Visit__c(
                Visit_Date__c = System.today().addDays(-i),
                //Type__c = 'Customer',
                //Customer_Status__c = 'Active',
                Purpose_Of_Visit__c = 'Meeting',
                CheckIn_CMV__Check_in_Date_Time__c = System.now(),
                CheckIn_CMV__Check_out_Date_Time__c = System.now().addHours(1),
                Check_in_Address__c = 'Address In',
                Check_out_Address__c = 'Address Out',
                CheckIn_CMV__Account__c = acc.Id,
                Adjusted_KM__c = 10,
                OwnerId = normalUser.Id
            ));
        }

        insert visits;
    }

    // ✅ NON-ADMIN TEST
    @isTest
    static void testNonAdminFlow() {

        User normalUser = [SELECT Id FROM User WHERE Alias = 'nrusr' LIMIT 1];

        System.runAs(normalUser){
            Test.startTest();

            List<VisitReportController.VisitReportWrapper> result =
                VisitReportController.getUserVisitData(System.today().addDays(-5), System.today());

            Test.stopTest();

            System.assertNotEquals(null, result);
            System.assert(result.size() > 0, 'Non-admin should see own records');

            // Wrapper validation
            VisitReportController.VisitReportWrapper wrap = result[0];
            System.assertNotEquals(null, wrap.visitNumber);
        }
    }

    // ✅ ADMIN TEST
    @isTest
    static void testAdminFlow() {

        User adminUser = [SELECT Id FROM User WHERE Alias = 'adusr' LIMIT 1];

        System.runAs(adminUser){
            Test.startTest();

            List<VisitReportController.VisitReportWrapper> result =
                VisitReportController.getUserVisitData(System.today().addDays(-10), System.today());

            Test.stopTest();

            System.assert(result.size() > 0, 'Admin should see all records');
        }
    }

    // ✅ NULL DATE TEST (DEFAULT 7 DAYS)
    @isTest
    static void testDefaultDateLogic() {

        User normalUser = [SELECT Id FROM User WHERE Alias = 'nrusr' LIMIT 1];

        System.runAs(normalUser){
            Test.startTest();

            List<VisitReportController.VisitReportWrapper> result =
                VisitReportController.getUserVisitData(null, null);

            Test.stopTest();

            System.assert(result.size() > 0, 'Default date logic failed');
        }
    }

    // ✅ NO DATA TEST
    @isTest
    static void testNoDataScenario() {

        User adminUser = [SELECT Id FROM User WHERE Alias = 'adusr' LIMIT 1];

        System.runAs(adminUser){
            Test.startTest();

            List<VisitReportController.VisitReportWrapper> result =
                VisitReportController.getUserVisitData(
                    System.today().addYears(-5),
                    System.today().addYears(-4)
                );

            Test.stopTest();

            System.assertEquals(0, result.size(), 'Should return empty list');
        }
    }
}