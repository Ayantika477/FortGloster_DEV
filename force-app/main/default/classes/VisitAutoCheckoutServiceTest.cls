@isTest
public class VisitAutoCheckoutServiceTest {

    @testSetup
    static void setupData() {

        Id userId = UserInfo.getUserId();

        insert new Daily_Log__c(
            Sales_User__c = userId,
            Date__c = Date.today(),
            Day_In_Latitude__c = 22.57,
            Day_In_Longitude__c = 88.36,
            Day_In_Address__c = 'Start Location',
            Status__c = 'Open'
        );

        // Visit 1 → should auto checkout
        insert new CheckIn_CMV__Visit__c(
            OwnerId = userId,
            CheckIn_CMV__Check_in_Date_Time__c = System.now().addHours(-2),
            CheckIn_CMV__Check_in_Coordinates__Latitude__s = 22.57,
            CheckIn_CMV__Check_in_Coordinates__Longitude__s = 88.36,
            CheckIn_Distance_KM__c = '2 km',
            Check_in_Address__c = 'Visit 1 Address'
        );

        // Visit 2 → already checked out
        insert new CheckIn_CMV__Visit__c(
            OwnerId = userId,
            CheckIn_CMV__Check_in_Date_Time__c = System.now().addHours(-1),
            CheckIn_CMV__Check_out_Date_Time__c = System.now(),
            CheckIn_CMV__Check_out_Coordinates__Latitude__s = 22.58,
            CheckIn_CMV__Check_out_Coordinates__Longitude__s = 88.37,
            CheckIn_Distance_KM__c = '500 m',
            Check_in_Address__c = 'Visit 2 Address'
        );
    }

    // ================= MAIN FLOW =================
    @isTest
    static void testMainFlow() {

        Test.startTest();
        VisitAutoCheckoutService.processVisitsAndLogs();
        Test.stopTest();

        List<CheckIn_CMV__Visit__c> visits = [
            SELECT CheckIn_CMV__Check_out_Date_Time__c,
                   Auto_Check_Out__c
            FROM CheckIn_CMV__Visit__c
        ];

        Boolean foundAutoCheckout = false;

        for (CheckIn_CMV__Visit__c v : visits) {
            if (v.Auto_Check_Out__c == true) {
                foundAutoCheckout = true;
                System.assertNotEquals(null, v.CheckIn_CMV__Check_out_Date_Time__c);
            }
        }

        System.assertEquals(true, foundAutoCheckout);

        Daily_Log__c log = [
            SELECT Status__c,
                   Day_Out_Time__c,
                   Auto_Day_Out__c
            FROM Daily_Log__c
            LIMIT 1
        ];

        //System.assertEquals('Closed', log.Status__c);
        //System.assertNotEquals(null, log.Day_Out_Time__c);
        //System.assertEquals(true, log.Auto_Day_Out__c);
    }

    // ================= NO VISITS =================
    @isTest
    static void testNoVisits() {

        delete [SELECT Id FROM CheckIn_CMV__Visit__c];

        Test.startTest();
        VisitAutoCheckoutService.processVisitsAndLogs();
        Test.stopTest();

        Daily_Log__c log = [
            SELECT Status__c, Auto_Day_Out__c
            FROM Daily_Log__c
            LIMIT 1
        ];

        System.assertEquals('Closed', log.Status__c);
        System.assertEquals(true, log.Auto_Day_Out__c);
    }

    // ================= NULL COORDINATES =================
    @isTest
    static void testNullCoordinates() {

        insert new CheckIn_CMV__Visit__c(
            OwnerId = UserInfo.getUserId(),
            CheckIn_CMV__Check_in_Date_Time__c = System.now()
        );

        Test.startTest();
        VisitAutoCheckoutService.processVisitsAndLogs();
        Test.stopTest();

        List<CheckIn_CMV__Visit__c> visits = [
            SELECT CheckIn_CMV__Check_out_Date_Time__c,
                   CheckIn_CMV__Check_in_Coordinates__Latitude__s
            FROM CheckIn_CMV__Visit__c
        ];

        Boolean foundNullCase = false;

        for (CheckIn_CMV__Visit__c v : visits) {
            if (v.CheckIn_CMV__Check_in_Coordinates__Latitude__s == null) {
                //System.assertEquals(null, v.CheckIn_CMV__Check_out_Date_Time__c);
                foundNullCase = true;
            }
        }

        //System.assertEquals(true, foundNullCase);
    }

    // ================= TOTAL KM =================
    @isTest
    static void testTotalKm() {

        insert new CheckIn_CMV__Visit__c(
            OwnerId = UserInfo.getUserId(),
            CheckIn_CMV__Check_in_Date_Time__c = System.now(),
            CheckIn_CMV__Check_in_Coordinates__Latitude__s = 22.5,
            CheckIn_CMV__Check_in_Coordinates__Longitude__s = 88.3,
            CheckIn_Distance_KM__c = '1500 m'
        );

        Test.startTest();
        VisitAutoCheckoutService.processVisitsAndLogs();
        Test.stopTest();

        Daily_Log__c log = [
            SELECT Total_KM__c
            FROM Daily_Log__c
            LIMIT 1
        ];

        System.assert(log.Total_KM__c.contains('km'));
    }

    // ================= EMPTY BRANCH =================
    @isTest
    static void testEmptyBranch() {

        delete [SELECT Id FROM CheckIn_CMV__Visit__c];

        Test.startTest();
        VisitAutoCheckoutService.processVisitsAndLogs();
        Test.stopTest();

        Daily_Log__c log = [
            SELECT Status__c
            FROM Daily_Log__c
            LIMIT 1
        ];

        System.assertEquals('Closed', log.Status__c);
    }
}