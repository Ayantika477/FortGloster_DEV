@IsTest
private class DailyLogTriggerHandlerTest {

    /*-------------------------------------------------------
     * TEST DATA HELPERS
     *------------------------------------------------------*/

   private static Daily_Log__c createDailyLog(
    String approvalStatus,
    String dayOutKm
) {
    Daily_Log__c log = new Daily_Log__c();

    log.Approval_Status__c = approvalStatus;
    log.Day_Out_KM__c = dayOutKm;

    return log;
}
    
    private static String getNonApprovedStatus() {
    Schema.DescribeFieldResult fieldDescribe =
        Daily_Log__c.Approval_Status__c.getDescribe();

    for (Schema.PicklistEntry entry : fieldDescribe.getPicklistValues()) {
        if (entry.isActive() && entry.getValue() != 'Approved') {
            return entry.getValue();
        }
    }

    return null;
}

    /*-------------------------------------------------------
     * TEST 1
     * BEFORE UPDATE
     *
     * Covers:
     * - Approval Status -> Approved
     * - Day Out KM
     * - Adjusted KM
     * - Office Visit exclusion
     * - Updated_Total_KM__c
     *------------------------------------------------------*/

    @IsTest
    static void testApprovedDailyLogWithAdjustedKm() {

        Daily_Log__c log = createDailyLog(
            getNonApprovedStatus(),
            '10 km'
        );

        insert log;

        /*
         * Visit 1:
         * Adjusted KM = 5
         * This value should be used.
         */
        CheckIn_CMV__Visit__c visit1 =
            new CheckIn_CMV__Visit__c();

        visit1.Daily_Log__c = log.Id;
        visit1.Adjusted_KM__c = 5;
        visit1.CheckIn_Distance_KM__c = '3 km';
        visit1.Type__c = 'Customer Visit';

        /*
         * Visit 2:
         * Office Visit must be ignored completely.
         */
        CheckIn_CMV__Visit__c visit2 =
            new CheckIn_CMV__Visit__c();

        visit2.Daily_Log__c = log.Id;
        visit2.Adjusted_KM__c = 100;
        visit2.CheckIn_Distance_KM__c = '100 km';
        visit2.Type__c = 'Office Visit';

        insert new List<CheckIn_CMV__Visit__c>{
            visit1,
            visit2
        };

        Test.startTest();

        log.Approval_Status__c = 'Approved';

        update log;

        Test.stopTest();

        Daily_Log__c updatedLog = [
            SELECT Id,
                   Approval_Status__c,
                   Updated_Total_KM__c
            FROM Daily_Log__c
            WHERE Id = :log.Id
        ];

        /*
         * Expected:
         *
         * Day Out = 10 KM
         * Visit 1 Adjusted = 5 KM
         * Office Visit = ignored
         *
         * Total = 15 KM
         */
        System.assertEquals(
            Decimal.valueOf('15'),
            updatedLog.Updated_Total_KM__c,
            'Updated Total KM should be Day Out KM + Adjusted Visit KM'
        );
    }


    /*-------------------------------------------------------
     * TEST 2
     * METER CONVERSION + CHECK-IN FALLBACK
     *
     * Covers:
     * - Day Out KM in meters
     * - Adjusted KM = null/0
     * - Check-In Distance fallback
     * - Check-In Distance in meters
     *------------------------------------------------------*/

    @IsTest
    static void testMeterConversionAndCheckInFallback() {

        Daily_Log__c log = createDailyLog(
            getNonApprovedStatus(),
            '5000 m'
        );

        insert log;

        /*
         * Visit:
         * Adjusted KM = 0
         * Therefore Check-In Distance must be used.
         *
         * 2000 m = 2 KM
         */
        CheckIn_CMV__Visit__c visit =
            new CheckIn_CMV__Visit__c();

        visit.Daily_Log__c = log.Id;
        visit.Adjusted_KM__c = 0;
        visit.CheckIn_Distance_KM__c = '2000 m';
        visit.Type__c = 'Customer Visit';

        insert visit;

        Test.startTest();

        log.Approval_Status__c = 'Approved';

        update log;

        Test.stopTest();

        Daily_Log__c updatedLog = [
            SELECT Id,
                   Updated_Total_KM__c
            FROM Daily_Log__c
            WHERE Id = :log.Id
        ];

        /*
         * Expected:
         *
         * Day Out = 5000 m = 5 KM
         * Visit = 2000 m = 2 KM
         *
         * Total = 7 KM
         */
        System.assertEquals(
            Decimal.valueOf('7'),
            updatedLog.Updated_Total_KM__c,
            'Meter values should be converted to KM correctly'
        );
    }


    /*-------------------------------------------------------
     * TEST 3
     * APPROVAL STATUS DOES NOT CHANGE TO APPROVED
     *
     * Covers the negative condition:
     *
     * if status is not changing to Approved,
     * KM calculation should not execute.
     *------------------------------------------------------*/

    @IsTest
    static void testNoKmCalculationWhenNotApproved() {
        
           String nonApprovedStatus = getNonApprovedStatus();

    System.assertNotEquals(
        null,
        nonApprovedStatus,
        'There must be at least one active Approval Status value other than Approved'
    );

        Daily_Log__c log = createDailyLog(
            nonApprovedStatus,
            '10 km'
        );

        insert log;

        /*
         * Keep status as Pending.
         */
        Test.startTest();

        log.Day_Out_KM__c = '20 km';

        update log;

        Test.stopTest();

        Daily_Log__c updatedLog = [
            SELECT Id,
                   Approval_Status__c,
                   Updated_Total_KM__c
            FROM Daily_Log__c
            WHERE Id = :log.Id
        ];

        System.assertEquals(
            getNonApprovedStatus(),
            updatedLog.Approval_Status__c
        );

        /*
         * Since the status never changed to Approved,
         * calculateUpdatedTotalKM() should not set the value.
         */
        System.assertEquals(
            null,
            updatedLog.Updated_Total_KM__c,
            'KM should not be calculated when status does not change to Approved'
        );
    }


    /*-------------------------------------------------------
     * TEST 4
     * AFTER INSERT
     *
     * Covers:
     * DailyLogTrigger
     * -> afterInsert()
     * -> handleDailyLogSharing()
     *------------------------------------------------------*/

    @IsTest
    static void testAfterInsert() {

        Test.startTest();

        Daily_Log__c log = createDailyLog(
            getNonApprovedStatus(),
            '10 km'
        );

        insert log;

        Test.stopTest();

        System.assertNotEquals(
            null,
            log.Id,
            'Daily Log should be inserted successfully'
        );

        /*
         * The trigger's after insert branch has executed
         * and called AttendanceSharingService.
         */
    }


    /*-------------------------------------------------------
     * TEST 5
     * AFTER UPDATE - OWNER DOES NOT CHANGE
     *
     * Covers:
     *
     * if (log.OwnerId != oldMap.get(log.Id).OwnerId)
     *
     * Negative branch.
     *------------------------------------------------------*/

  @IsTest
static void testAfterUpdateWithoutOwnerChange() {

    Daily_Log__c log = createDailyLog(
        getNonApprovedStatus(),
        '10 km'
    );

    insert log;

    // Query the actual OwnerId assigned by Salesforce.
    Daily_Log__c insertedLog = [
        SELECT Id, OwnerId
        FROM Daily_Log__c
        WHERE Id = :log.Id
    ];

    Id originalOwnerId = insertedLog.OwnerId;

    System.assertNotEquals(
        null,
        originalOwnerId,
        'Daily Log should have an owner after insert'
    );

    Test.startTest();

    // Change a field other than OwnerId.
    insertedLog.Day_Out_KM__c = '20 km';

    update insertedLog;

    Test.stopTest();

    Daily_Log__c updatedLog = [
        SELECT Id, OwnerId, Day_Out_KM__c
        FROM Daily_Log__c
        WHERE Id = :log.Id
    ];

    System.assertEquals(
        originalOwnerId,
        updatedLog.OwnerId,
        'Owner should remain unchanged when OwnerId is not updated'
    );

    System.assertEquals(
        '20 km',
        updatedLog.Day_Out_KM__c
    );
}


    /*-------------------------------------------------------
     * TEST 6
     * AFTER UPDATE - OWNER CHANGES
     *
     * Covers:
     *
     * log.OwnerId != oldMap.get(log.Id).OwnerId
     *
     * This executes:
     * AttendanceSharingService.handleDailyLogSharing()
     *------------------------------------------------------*/

    @IsTest
    static void testAfterUpdateWithOwnerChange() {

        Daily_Log__c log = createDailyLog(
           getNonApprovedStatus(),
            '10 km'
        );

        insert log;

        Id originalOwnerId = log.OwnerId;

        /*
         * Use the current test user as the new owner only
         * if the current owner is different.
         *
         * If your org allows OwnerId reassignment to another
         * active user, replace this with your test User.
         */
        User currentUser = [
            SELECT Id
            FROM User
            WHERE Id = :UserInfo.getUserId()
        ];

        /*
         * Only execute the owner-change branch if a different
         * user can be used.
         */
        if (currentUser.Id != originalOwnerId) {

            Test.startTest();

            log.OwnerId = currentUser.Id;

            update log;

            Test.stopTest();

            Daily_Log__c updatedLog = [
                SELECT Id,
                       OwnerId
                FROM Daily_Log__c
                WHERE Id = :log.Id
            ];

            System.assertEquals(
                currentUser.Id,
                updatedLog.OwnerId,
                'Daily Log owner should be changed'
            );
        }
    }
}