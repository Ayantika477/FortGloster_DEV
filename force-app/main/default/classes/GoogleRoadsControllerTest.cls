@isTest
public class GoogleRoadsControllerTest {

    // ================= MOCK SUCCESS =================
    class GoogleMockSuccess implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{' +
                '"destination_addresses":["Kolkata"],' +
                '"origin_addresses":["Howrah"],' +
                '"rows":[{' +
                    '"elements":[{' +
                        '"status":"OK",' +
                        '"distance":{"text":"10 km","value":10000},' +
                        '"duration":{"text":"20 mins","value":1200}' +
                    '}]' +
                '}]' +
            '}');
            return res;
        }
    }

    // ================= MOCK ERROR =================
    class GoogleMockError implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(500);
            res.setBody('Error');
            return res;
        }
    }

    // ================= MOCK EMPTY =================
    class GoogleMockEmpty implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{}');
            return res;
        }
    }

    // ================= MOCK BLANK =================
    class GoogleMockBlank implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('');
            return res;
        }
    }

    // ================= MOCK NO ROWS =================
    class GoogleMockNoRows implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"destination_addresses":[],"origin_addresses":[]}');
            return res;
        }
    }

    // ================= MOCK NO ELEMENTS =================
    class GoogleMockNoElements implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"rows":[{}]}');
            return res;
        }
    }

    // ================= MOCK INVALID STATUS =================
    class GoogleMockInvalidStatus implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('{"rows":[{"elements":[{"status":"ZERO_RESULTS"}]}]}');
            return res;
        }
    }

    // ================= TEST SETUP =================
    @testSetup
    static void setupData() {
        insert new Daily_Log__c(
            Sales_User__c = UserInfo.getUserId(),
            Date__c = Date.today(),
            Day_In_Latitude__c = 22.57,
            Day_In_Longitude__c = 88.36
        );
    }

    // ================= SNAP SUCCESS =================
    @isTest
    static void testSnapToRoad_Success() {
        Test.setMock(HttpCalloutMock.class, new GoogleMockSuccess());

        Test.startTest();
        String res = GoogleRoadsController.snapToRoad('22,88','23,89');
        Test.stopTest();

        System.assertNotEquals(null, res);
    }

    // ================= SNAP ERROR =================
    @isTest
    static void testSnapToRoad_Error() {
        Test.setMock(HttpCalloutMock.class, new GoogleMockError());

        Boolean isException = false;

        Test.startTest();
        try {
            GoogleRoadsController.snapToRoad('22','88');
        } catch (Exception e) {
            isException = true;
        }
        Test.stopTest();

        System.assertEquals(true, isException);
    }

    // ================= CHECKOUT SUCCESS =================
    @isTest
    static void testCheckoutDistance() {
        Test.setMock(HttpCalloutMock.class, new GoogleMockSuccess());

        Test.startTest();
        Map<String,Object> res =
            GoogleRoadsController.getCheckoutDistance(22,88,23,89);
        Test.stopTest();

        System.assert(res.size() > 0);
    }

    // ================= EMPTY RESPONSE =================
    @isTest
    static void testEmptyResponse() {
        Test.setMock(HttpCalloutMock.class, new GoogleMockEmpty());

        Test.startTest();
        Map<String,Object> res =
            GoogleRoadsController.getCheckoutDistance(22,88,23,89);
        Test.stopTest();

        System.assertEquals(0, res.size());
    }

    // ================= BLANK RESPONSE =================
    @isTest
    static void testBlankResponse() {
        Test.setMock(HttpCalloutMock.class, new GoogleMockBlank());

        Test.startTest();
        Map<String,Object> res =
            GoogleRoadsController.getCheckoutDistance(22,88,23,89);
        Test.stopTest();

        System.assertEquals(0, res.size());
    }

    // ================= NO ROWS =================
    @isTest
    static void testNoRows() {
        Test.setMock(HttpCalloutMock.class, new GoogleMockNoRows());

        Test.startTest();
        Map<String,Object> res =
            GoogleRoadsController.getCheckoutDistance(22,88,23,89);
        Test.stopTest();

        System.assertEquals(0, res.size());
    }

    // ================= NO ELEMENTS =================
    @isTest
    static void testNoElements() {
        Test.setMock(HttpCalloutMock.class, new GoogleMockNoElements());

        Test.startTest();
        Map<String,Object> res =
            GoogleRoadsController.getCheckoutDistance(22,88,23,89);
        Test.stopTest();

        System.assertEquals(0, res.size());
    }

    // ================= INVALID STATUS =================
    @isTest
    static void testInvalidStatus() {
        Test.setMock(HttpCalloutMock.class, new GoogleMockInvalidStatus());

        Test.startTest();
        Map<String,Object> res =
            GoogleRoadsController.getCheckoutDistance(22,88,23,89);
        Test.stopTest();

        System.assertEquals(0, res.size());
    }

    // ================= FIRST VISIT =================
    @isTest
    static void testFirstVisit() {
        Test.setMock(HttpCalloutMock.class, new GoogleMockSuccess());

        Test.startTest();
        Map<String,Object> res =
            GoogleRoadsController.getDistanceFromLastVisit(null,22.6,88.4);
        Test.stopTest();

        System.assert(res.size() > 0);
    }

    // ================= PREVIOUS VISIT =================
    @isTest
    static void testPreviousVisit() {

        insert new CheckIn_CMV__Visit__c(
            OwnerId = UserInfo.getUserId(),
            Type__c = 'Customer Visit',
            CheckIn_CMV__Check_in_Date_Time__c = System.now(),
            CheckIn_CMV__Check_in_Coordinates__Latitude__s = 22.5,
            CheckIn_CMV__Check_in_Coordinates__Longitude__s = 88.3
        );

        Test.setMock(HttpCalloutMock.class, new GoogleMockSuccess());

        Test.startTest();
        Map<String,Object> res =
            GoogleRoadsController.getDistanceFromLastVisit(null,22.6,88.4);
        Test.stopTest();

        System.assert(res.size() > 0);
    }

    // ================= OFFICE IGNORED =================
    @isTest
    static void testOfficeVisitIgnored() {

        insert new CheckIn_CMV__Visit__c(
            OwnerId = UserInfo.getUserId(),
            Type__c = 'Office Visit',
            CheckIn_CMV__Check_in_Date_Time__c = System.now()
        );

        insert new CheckIn_CMV__Visit__c(
            OwnerId = UserInfo.getUserId(),
            Type__c = 'Customer Visit',
            CheckIn_CMV__Check_in_Date_Time__c = System.now().addMinutes(-10),
            CheckIn_CMV__Check_in_Coordinates__Latitude__s = 22.5,
            CheckIn_CMV__Check_in_Coordinates__Longitude__s = 88.3
        );

        Test.setMock(HttpCalloutMock.class, new GoogleMockSuccess());

        Test.startTest();
        Map<String,Object> res =
            GoogleRoadsController.getDistanceFromLastVisit(null,22.6,88.4);
        Test.stopTest();

        System.assert(res.size() > 0);
    }

    // ================= ONLY OFFICE =================
    @isTest
    static void testOnlyOfficeVisit_FallbackToDayIn() {

        insert new CheckIn_CMV__Visit__c(
            OwnerId = UserInfo.getUserId(),
            Type__c = 'Office Visit',
            CheckIn_CMV__Check_in_Date_Time__c = System.now()
        );

        Test.setMock(HttpCalloutMock.class, new GoogleMockSuccess());

        Test.startTest();
        Map<String,Object> res =
            GoogleRoadsController.getDistanceFromLastVisit(null,22.6,88.4);
        Test.stopTest();

        System.assert(res.size() > 0);
    }

    // ================= NO DAILY LOG =================
    @isTest
    static void testNoLog() {

        delete [SELECT Id FROM Daily_Log__c];

        Test.startTest();
        Map<String,Object> res =
            GoogleRoadsController.getDistanceFromLastVisit(null,22.6,88.4);
        Test.stopTest();

        System.assertEquals(0, res.size());
    }

    // ================= DAYIN NULL =================
    @isTest
    static void testDayInLatLongNull() {

        delete [SELECT Id FROM Daily_Log__c];

        insert new Daily_Log__c(
            Sales_User__c = UserInfo.getUserId(),
            Date__c = Date.today()
        );

        Test.startTest();
        Map<String,Object> res =
            GoogleRoadsController.getDistanceFromLastVisit(null,22.6,88.4);
        Test.stopTest();

        System.assertEquals(0, res.size());
    }

    // ================= NULL INPUT =================
    @isTest
    static void testNullInput() {

        Test.startTest();
        Map<String,Object> res =
            GoogleRoadsController.getCheckoutDistance(null,null,22,88);
        Test.stopTest();

        System.assertEquals(0, res.size());
    }
}