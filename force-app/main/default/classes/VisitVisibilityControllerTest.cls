@isTest
public class VisitVisibilityControllerTest {

    // ================= TEST SETUP =================
    @testSetup
    static void setupData() {

        // Closed Visit (should NOT be counted)
        insert new CheckIn_CMV__Visit__c(
            OwnerId = UserInfo.getUserId(),
            CheckIn_CMV__Check_in_Date_Time__c = System.now(),
            CheckIn_CMV__Check_out_Date_Time__c = System.now()
        );
    }

    // ================= OPEN VISIT EXISTS =================
    @isTest
    static void testHasOpenVisit_True() {

        // Create open visit
        insert new CheckIn_CMV__Visit__c(
            OwnerId = UserInfo.getUserId(),
            CheckIn_CMV__Check_in_Date_Time__c = System.now()
        );

        Test.startTest();
        Boolean result = VisitVisibilityController.hasOpenVisit();
        Test.stopTest();

        System.assertEquals(true, result);
    }

    // ================= NO OPEN VISIT =================
    @isTest
    static void testHasOpenVisit_False() {

        // Ensure no open visit
        delete [
            SELECT Id FROM CheckIn_CMV__Visit__c
            WHERE CheckIn_CMV__Check_out_Date_Time__c = null
        ];

        Test.startTest();
        Boolean result = VisitVisibilityController.hasOpenVisit();
        Test.stopTest();

        System.assertEquals(false, result);
    }

    // ================= ONLY CLOSED VISIT =================
    @isTest
    static void testHasOpenVisit_ClosedOnly() {

        // Only closed visit exists from setup

        Test.startTest();
        Boolean result = VisitVisibilityController.hasOpenVisit();
        Test.stopTest();

        System.assertEquals(false, result);
    }
}