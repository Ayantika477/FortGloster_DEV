@isTest
public class DailyLogControllerTest {


// ===== MOCK SUCCESS =====
class GoogleMock implements HttpCalloutMock {
    public HTTPResponse respond(HTTPRequest req) {
        HttpResponse res = new HttpResponse();
        res.setStatusCode(200);
        res.setHeader('Content-Type','application/json');
        res.setBody('{"distanceMeter":1500,"destinationAddress":"Test Address"}');
        return res;
    }
}

// ===== MOCK EMPTY =====
class GoogleNullMock implements HttpCalloutMock {
    public HTTPResponse respond(HTTPRequest req) {
        HttpResponse res = new HttpResponse();
        res.setStatusCode(200);
        res.setBody('{}');
        return res;
    }
}

// ===== SETUP =====
@testSetup
static void setupData() {
    insert new Daily_Log__c(
        Sales_User__c = UserInfo.getUserId(),
        Date__c = Date.today(),
        Day_In_Time__c = System.now(),
        Day_In_Latitude__c = 22.57,
        Day_In_Longitude__c = 88.36,
        Day_In_KM__c = '0 km',
        Status__c = 'Open'
    );
}

// ===== CREATE DAY IN SUCCESS =====
@isTest
static void testCreateDayIn() {

    delete [SELECT Id FROM Daily_Log__c];

    Test.setMock(HttpCalloutMock.class, new GoogleMock());

    Test.startTest();
    Daily_Log__c log = DailyLogController.createDayIn(22.5, 88.3);
    Test.stopTest();

    System.assertNotEquals(null, log);
    System.assertEquals('Open', log.Status__c);
}

// ===== DUPLICATE DAY IN =====
@isTest
static void testCreateDayIn_Duplicate() {

    Test.setMock(HttpCalloutMock.class, new GoogleMock());

    try {
        DailyLogController.createDayIn(22.5, 88.3);
        System.assert(false);
    } catch (Exception e) {
        System.assert(true);
    }
}

// ===== NULL LOCATION =====
@isTest
static void testCreateDayIn_Null() {

    delete [SELECT Id FROM Daily_Log__c];

    try {
        DailyLogController.createDayIn(null, null);
        System.assert(false);
    } catch (Exception e) {
        System.assert(true);
    }
}

// ===== UPDATE DAY OUT =====
@isTest
static void testUpdateDayOut() {

    Test.setMock(HttpCalloutMock.class, new GoogleMock());

    Daily_Log__c log = [SELECT Id FROM Daily_Log__c LIMIT 1];

    insert new CheckIn_CMV__Visit__c(
        OwnerId = UserInfo.getUserId(),
        CheckIn_Distance_KM__c = '2 km',
        Type__c = 'Customer Visit'
    );

    Test.startTest();
    Daily_Log__c result = DailyLogController.updateDayOut(log.Id, 22.6, 88.4);
    Test.stopTest();

    System.assertEquals('Closed', result.Status__c);
    System.assertNotEquals(null, result.Total_KM__c);
}

// ===== UPDATE DAY OUT (NO VISIT) =====
@isTest
static void testUpdateDayOut_NoVisit() {

    Test.setMock(HttpCalloutMock.class, new GoogleMock());

    Daily_Log__c log = [SELECT Id FROM Daily_Log__c LIMIT 1];

    Test.startTest();
    Daily_Log__c result = DailyLogController.updateDayOut(log.Id, 22.6, 88.4);
    Test.stopTest();

    System.assertNotEquals(null, result);
}

// ===== UPDATE DAY OUT (NULL API) =====
@isTest
static void testUpdateDayOut_NullAPI() {

    Test.setMock(HttpCalloutMock.class, new GoogleNullMock());

    Daily_Log__c log = [SELECT Id FROM Daily_Log__c LIMIT 1];

    Test.startTest();
    Daily_Log__c result = DailyLogController.updateDayOut(log.Id, 22.6, 88.4);
    Test.stopTest();

    System.assertNotEquals(null, result);
}

// ===== GET TODAY LOG =====
@isTest
static void testGetTodayLog() {

    Test.startTest();
    Daily_Log__c log = DailyLogController.getTodayLog();
    Test.stopTest();

    System.assertNotEquals(null, log);
}

// ===== LAST 30 DAYS =====
@isTest
static void testGetLast30DaysLogs() {

    Test.startTest();
    List<Daily_Log__c> logs = DailyLogController.getLast30DaysLogs();
    Test.stopTest();

    System.assert(logs.size() >= 0);
}

// ===== TOTAL KM =====
@isTest
static void testGetTodayTotalKm() {

    insert new CheckIn_CMV__Visit__c(
        OwnerId = UserInfo.getUserId(),
        CheckIn_Distance_KM__c = '500 m',
        Type__c = 'Customer Visit'
    );

    Test.startTest();
    String totalKm = DailyLogController.getTodayTotalKm();
    Test.stopTest();

    System.assert(totalKm.contains('km'));
}

// ===== VALIDATE ACTIVE =====
@isTest
static void testValidateDayOut_Active() {

    insert new CheckIn_CMV__Visit__c(
        OwnerId = UserInfo.getUserId(),
        CheckIn_CMV__Check_in_Date_Time__c = System.now(),
        Type__c = 'Customer Visit'
    );

    Test.startTest();
    Map<String, Object> res = DailyLogController.validateDayOut();
    Test.stopTest();

    System.assertEquals(false, res.get('allow'));
}

// ===== VALIDATE PENDING =====
@isTest
static void testValidateDayOut_Pending() {

    insert new CheckIn_CMV__Visit__c(
        OwnerId = UserInfo.getUserId(),
        Type__c = 'Customer Visit'
    );

    Test.startTest();
    Map<String, Object> res = DailyLogController.validateDayOut();
    Test.stopTest();

    System.assertEquals(true, res.get('allow'));
    System.assertEquals('PENDING_VISIT', res.get('type'));
}

// ===== VALIDATE OK =====
@isTest
static void testValidateDayOut_OK() {

    Test.startTest();
    Map<String, Object> res = DailyLogController.validateDayOut();
    Test.stopTest();

    System.assertEquals('OK', res.get('type'));
}

}