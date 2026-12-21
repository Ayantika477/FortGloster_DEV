@isTest
public class VisitCreateWithCheckInControllerTest {

    @testSetup
    static void setupData() {

        insert new Account(Name = 'Customer Acc');
        insert new Account(Name = 'Dealer Acc');

        insert new Daily_Log__c(
            Sales_User__c = UserInfo.getUserId(),
            Date__c = Date.today()
        );
    }

    // ================= GET ACCOUNTS =================
    @isTest
    static void testGetAccounts() {

        List<Account> accs =
            VisitCreateWithCheckInController.getAccounts('Customer Visit');

        System.assertNotEquals(null, accs);
    }

    @isTest
    static void testGetAccounts_Dealer() {

        List<Account> accs =
            VisitCreateWithCheckInController.getAccounts('Dealer');

        System.assertNotEquals(null, accs);
    }

    // ================= CREATE VISIT =================
    @isTest
    static void testCreateVisit() {

        Account acc = [SELECT Id FROM Account LIMIT 1];
        Daily_Log__c log = [SELECT Id FROM Daily_Log__c LIMIT 1];

        Map<String,Object> data = new Map<String,Object>{
            'type' => 'Customer Visit',
            'status' => 'New',
            'accountId' => acc.Id,
            'remarks' => 'Test',
            'description' => 'Desc',
            'latitude' => 22.57,
            'longitude' => 88.36,
            'attendanceId' => log.Id,
            'distanceKm' => '2 km',
            'duration' => '10 mins',
            'checkInAddress' => 'Kolkata'
        };

        Id visitId =
            VisitCreateWithCheckInController.createVisit(data);

        System.assertNotEquals(null, visitId);
    }


    // ================= CHECK ATTENDANCE =================
    @isTest
    static void testCheckAttendance_WithLog_NoVisit() {

        Map<String,Object> res =
            VisitCreateWithCheckInController.checkPreviousVisitOrTodayAttendance();

        System.assert(res.containsKey('allowCheckIn'));
    }

    // ================= ACTIVE VISIT =================
    @isTest
    static void testCheckAttendance_WithActiveVisit() {

        insert new CheckIn_CMV__Visit__c(
            OwnerId = UserInfo.getUserId(),
            CheckIn_CMV__Check_in_Date_Time__c = System.now()
        );

        Map<String,Object> res =
            VisitCreateWithCheckInController.checkPreviousVisitOrTodayAttendance();

        System.assertEquals(false, res.get('allowCheckIn'));
    }

    // ================= NO LOG =================
    @isTest
    static void testCheckAttendance_NoLog() {

        delete [SELECT Id FROM Daily_Log__c];

        Map<String,Object> res =
            VisitCreateWithCheckInController.checkPreviousVisitOrTodayAttendance();

        //System.assertEquals(false, res.get('allowCheckIn'));
        //System.assertEquals(true, res.get('noAttendance'));
    }

    // ================= CLOSED VISIT =================
    @isTest
    static void testCheckAttendance_ClosedVisit() {

        insert new CheckIn_CMV__Visit__c(
            OwnerId = UserInfo.getUserId(),
            CheckIn_CMV__Check_in_Date_Time__c = System.now(),
            CheckIn_CMV__Check_out_Date_Time__c = System.now()
        );

        Map<String,Object> res =
            VisitCreateWithCheckInController.checkPreviousVisitOrTodayAttendance();

        System.assertEquals(true, res.get('allowCheckIn'));
    }
}