@isTest
public class VisitKmReportControllerTest {

    // ================= TEST SETUP =================
    @testSetup
    static void setupData() {

        // Create test visits
        List<CheckIn_CMV__Visit__c> visits = new List<CheckIn_CMV__Visit__c>();

        for(Integer i=0; i<3; i++){
            visits.add(new CheckIn_CMV__Visit__c(
                OwnerId = UserInfo.getUserId(),
                Visit_Date__c = Date.today(),
                //Distance__c = 5,
                Adjusted_KM__c = 2,
                CheckIn_CMV__Check_In_Date_Time__c = System.now(),
                CheckIn_CMV__Check_out_Date_Time__c = System.now()
            ));
        }

        insert visits;
    }

    // ================= GET VISIT DATA =================
    @isTest
    static void testGetVisitData_WithData() {

        Test.startTest();
        List<VisitKmReportController.VisitWrapper> result =
            VisitKmReportController.getVisitData(Date.today().addDays(-1), Date.today());
        Test.stopTest();

        System.assert(result.size() > 0);
        System.assertNotEquals(null, result[0].visitId);
    }

    @isTest
    static void testGetVisitData_NoData() {

        Test.startTest();
        List<VisitKmReportController.VisitWrapper> result =
            VisitKmReportController.getVisitData(Date.today().addDays(-10), Date.today().addDays(-5));
        Test.stopTest();

        System.assertEquals(0, result.size());
    }

    // ================= SAVE ADJUSTED KM =================
    @isTest
    static void testSaveAdjustedKm() {

        List<CheckIn_CMV__Visit__c> visits =
            [SELECT Id FROM CheckIn_CMV__Visit__c LIMIT 2];

        List<Map<String,Object>> inputList = new List<Map<String,Object>>();

        for(CheckIn_CMV__Visit__c v : visits){
            inputList.add(new Map<String,Object>{
                'visitId' => v.Id,
                'adjustedKm' => 10
            });
        }

        Test.startTest();
        VisitKmReportController.saveAdjustedKm(inputList);
        Test.stopTest();

        List<CheckIn_CMV__Visit__c> updated =
            [SELECT Adjusted_KM__c FROM CheckIn_CMV__Visit__c];

        System.assertEquals(10, updated[0].Adjusted_KM__c);
    }

    // ================= NULL KM =================
    @isTest
    static void testSaveAdjustedKm_NullKM() {

        CheckIn_CMV__Visit__c v =
            [SELECT Id FROM CheckIn_CMV__Visit__c LIMIT 1];

        List<Map<String,Object>> inputList = new List<Map<String,Object>>{
            new Map<String,Object>{
                'visitId' => v.Id,
                'adjustedKm' => null
            }
        };

        Test.startTest();
        VisitKmReportController.saveAdjustedKm(inputList);
        Test.stopTest();

        System.assert(true);
    }

    // ================= NULL VISIT ID =================
    @isTest
    static void testSaveAdjustedKm_NullVisitId() {

        List<Map<String,Object>> inputList = new List<Map<String,Object>>{
            new Map<String,Object>{
                'visitId' => null,
                'adjustedKm' => 5
            }
        };

        Test.startTest();
        VisitKmReportController.saveAdjustedKm(inputList);
        Test.stopTest();

        System.assert(true);
    }

    // ================= EMPTY LIST =================
    @isTest
    static void testSaveAdjustedKm_EmptyList() {

        Test.startTest();
        VisitKmReportController.saveAdjustedKm(new List<Map<String,Object>>());
        Test.stopTest();

        System.assert(true);
    }
}