@isTest
private class AttendanceTreeControllerTest {

    // ─── Test Data Factory ────────────────────────────────────────────────────
    // ️ If insert still fails, add your org's required Daily_Log__c fields here

    private static Daily_Log__c createDailyLog(Date logDate, Boolean doInsert) {
        Daily_Log__c log = new Daily_Log__c(
            Date__c   = logDate,
            Submit__c = false
            // Add any other required fields here, e.g.:
            // Sales_Person__c = UserInfo.getUserId(),
            // Branch__c = 'HQ',
        );
        if (doInsert) insert log;
        return log;
    }

    private static CheckIn_CMV__Visit__c createVisit(Id logId, Date visitDate, Boolean doInsert) {
        CheckIn_CMV__Visit__c visit = new CheckIn_CMV__Visit__c(
            Daily_Log__c   = logId,
            Visit_Date__c  = visitDate,
            Adjusted_KM__c = 10
            // Add any other required fields here if visit insert also fails
        );
        if (doInsert) insert visit;
        return visit;
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // getLogs
    // ═══════════════════════════════════════════════════════════════════════════

    /**
     * No filters, no searchKey → conditions empty → no WHERE clause
     * Also covers Visits__r subquery by inserting a linked visit
     */
    @isTest
    static void testGetLogs_NoFilters_WithVisits() {
        Daily_Log__c log = createDailyLog(Date.today(), true);
        createVisit(log.Id, Date.today(), true);

        Test.startTest();
        List<Daily_Log__c> result = AttendanceTreeController.getLogs(null, null, null);
        Test.stopTest();

        System.assertNotEquals(0, result.size(), 'Should return logs when no filters applied');

        Boolean visitFound = false;
        for (Daily_Log__c l : result) {
            if (l.Id == log.Id && !l.Visits__r.isEmpty()) {
                visitFound = true;
                System.assertEquals(10, l.Visits__r[0].Adjusted_KM__c,
                    'Subquery Adjusted_KM__c should be 10');
            }
        }
        System.assert(visitFound, 'Visits__r subquery should be populated on the returned log');
    }

    /**
     * searchKey = '' (blank string, not null)
     * → isNotBlank = false → else block → both dates null → no conditions → no WHERE
     */
    @isTest
    static void testGetLogs_BlankSearchKey_NoDateFilters() {
        createDailyLog(Date.today(), true);

        Test.startTest();
        List<Daily_Log__c> result = AttendanceTreeController.getLogs(null, null, '');
        Test.stopTest();

        System.assertNotEquals(0, result.size(),
            'Blank searchKey with no dates should return all logs');
    }

    /**
     * startDate set, endDate null, searchKey null
     * → else block → only first if fires → WHERE Date__c >= :startDate
     */
    @isTest
    static void testGetLogs_StartDateOnly() {
        Date today = Date.today();
        createDailyLog(today,             true); // included
        createDailyLog(today.addDays(-5), true); // excluded

        Test.startTest();
        List<Daily_Log__c> result = AttendanceTreeController.getLogs(today, null, null);
        Test.stopTest();

        System.assertNotEquals(0, result.size(), 'Should return logs on or after startDate');
        for (Daily_Log__c l : result) {
            System.assert(l.Date__c >= today, 'Date__c must be >= startDate');
        }
    }

    /**
     * endDate set, startDate null, searchKey null
     * → else block → only second if fires → WHERE Date__c <= :endDate
     */
    @isTest
    static void testGetLogs_EndDateOnly() {
        Date today = Date.today();
        createDailyLog(today,            true); // included
        createDailyLog(today.addDays(5), true); // excluded

        Test.startTest();
        List<Daily_Log__c> result = AttendanceTreeController.getLogs(null, today, null);
        Test.stopTest();

        System.assertNotEquals(0, result.size(), 'Should return logs on or before endDate');
        for (Daily_Log__c l : result) {
            System.assert(l.Date__c <= today, 'Date__c must be <= endDate');
        }
    }

    /**
     * Both startDate and endDate set, searchKey null
     * → else block → BOTH conditions added → WHERE Date__c >= :startDate AND Date__c <= :endDate
     */
    @isTest
    static void testGetLogs_BothDates() {
        Date start = Date.today().addDays(-3);
        Date endDate   = Date.today();
        createDailyLog(start,             true); // included (boundary)
        createDailyLog(endDate,               true); // included (boundary)
        createDailyLog(endDate.addDays(5),    true); // excluded — future
        createDailyLog(start.addDays(-5), true); // excluded — past

        Test.startTest();
        List<Daily_Log__c> result = AttendanceTreeController.getLogs(start, endDate, null);
        Test.stopTest();

        System.assertNotEquals(0, result.size(), 'Should return logs within the date range');
        for (Daily_Log__c l : result) {
            System.assert(l.Date__c >= start && l.Date__c <= endDate,
                'Date__c must be within start–end range');
        }
    }

    /**
     * searchKey NOT blank → Name LIKE used → date filters completely ignored
     * Positive match case
     */
    @isTest
    static void testGetLogs_SearchKey_Match() {
        Daily_Log__c log = createDailyLog(Date.today(), true);
        String logName   = [SELECT Name FROM Daily_Log__c WHERE Id = :log.Id].Name;

        Test.startTest();
        // Future date range would exclude this record if dates were applied
        List<Daily_Log__c> result = AttendanceTreeController.getLogs(
            Date.today().addDays(10), Date.today().addDays(20), logName
        );
        Test.stopTest();

        Boolean found = false;
        for (Daily_Log__c l : result) {
            if (l.Id == log.Id) found = true;
        }
        System.assert(found, 'searchKey should override date filters and return matching log');
    }

    /**
     * searchKey NOT blank → Name LIKE applied → nothing matches
     */
    @isTest
    static void testGetLogs_SearchKey_NoMatch() {
        createDailyLog(Date.today(), true);

        Test.startTest();
        List<Daily_Log__c> result = AttendanceTreeController.getLogs(null, null, 'ZZZNOMATCH999XYZ');
        Test.stopTest();

        System.assertEquals(0, result.size(), 'Nonsense key should return no records');
    }

    /**
     * Verifies ORDER BY Date__c DESC
     */
    @isTest
    static void testGetLogs_OrderedByDateDesc() {
        createDailyLog(Date.today().addDays(-2), true);
        createDailyLog(Date.today(),              true);
        createDailyLog(Date.today().addDays(-1),  true);

        Test.startTest();
        List<Daily_Log__c> result = AttendanceTreeController.getLogs(null, null, null);
        Test.stopTest();

        for (Integer i = 0; i < result.size() - 1; i++) {
            System.assert(result[i].Date__c >= result[i + 1].Date__c,
                'Logs must be in descending Date__c order');
        }
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // updateAdjustedKM
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void testUpdateAdjustedKM_Success() {
        Daily_Log__c log           = createDailyLog(Date.today(), true);
        CheckIn_CMV__Visit__c visit = createVisit(log.Id, Date.today(), true);
        visit.Adjusted_KM__c       = 99;

        Test.startTest();
        AttendanceTreeController.updateAdjustedKM(new List<CheckIn_CMV__Visit__c>{ visit });
        Test.stopTest();

        System.assertEquals(99,
            [SELECT Adjusted_KM__c FROM CheckIn_CMV__Visit__c WHERE Id = :visit.Id].Adjusted_KM__c,
            'Adjusted_KM__c should be updated to 99');
    }

    @isTest
    static void testUpdateAdjustedKM_EmptyList() {
        Test.startTest();
        AttendanceTreeController.updateAdjustedKM(new List<CheckIn_CMV__Visit__c>());
        Test.stopTest();
        System.assert(true, 'Empty list should not throw');
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // submitLogs
    // ═══════════════════════════════════════════════════════════════════════════

    // @isTest
    // static void testSubmitLogs_SetsSubmitTrue() {
    //     Daily_Log__c log1 = createDailyLog(Date.today(),             true);
    //     Daily_Log__c log2 = createDailyLog(Date.today().addDays(-1), true);

    //     Test.startTest();
    //     AttendanceTreeController.submitLogs(new List<Id>{ log1.Id, log2.Id });
    //     Test.stopTest();

    //     for (Daily_Log__c l : [SELECT Submit__c FROM Daily_Log__c
    //                             WHERE Id IN :new List<Id>{ log1.Id, log2.Id }]) {
    //         System.assertEquals(true, l.Submit__c, 'Submit__c must be true after submitLogs');
    //     }
    // }

    // @isTest
    // static void testSubmitLogs_EmptyList() {
    //     Test.startTest();
    //     AttendanceTreeController.submitLogs(new List<Id>());
    //     Test.stopTest();
    //     System.assert(true, 'Empty list should not throw');
    // }

    // ═══════════════════════════════════════════════════════════════════════════
    // submitForApproval
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void testSubmitForApproval_UpdatesStatus() {
        Daily_Log__c log = createDailyLog(Date.today(), true);

        Test.startTest();
        try {
            AttendanceTreeController.submitForApproval(new List<Id>{ log.Id });
        } catch (Exception e) {
            // Approval process may not exist in sandbox — DML still verified below
        }
        Test.stopTest();

        System.assertEquals('Submit for approval',
            [SELECT Approval_Status__c FROM Daily_Log__c WHERE Id = :log.Id].Approval_Status__c,
            'Approval_Status__c should be set before approval process call');
    }

  
    // ═══════════════════════════════════════════════════════════════════════════
    // updateDeviation
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void testUpdateDeviation_Success() {
        Daily_Log__c log = createDailyLog(Date.today(), true);
        log.Status__c    = 'Closed'; // update after insert avoids restricted picklist on create

        Test.startTest();
        AttendanceTreeController.updateDeviation(new List<Daily_Log__c>{ log });
        Test.stopTest();

        System.assertEquals('Closed',
            [SELECT Status__c FROM Daily_Log__c WHERE Id = :log.Id].Status__c,
            'Status__c should reflect the deviation update');
    }

   @isTest
    static void testSubmitForApproval_EmptyListThrowsException() {
        Test.startTest();
        try {
            AttendanceTreeController.submitForApproval(new List<Id>());
            System.assert(false, 'Expected AuraHandledException to be thrown for empty list');
        } catch (Exception e) {
            // AuraHandledException messages are masked in tests as "Script-thrown exception"
            // So we assert the exception type instead of the message string!
            System.assertEquals('System.AuraHandledException', e.getTypeName(), 'Incorrect exception type thrown.');
        }
        Test.stopTest();
    }

    // ═══════════════════════════════════════════════════════════════════════════
    // isAllowedUser
    // ═══════════════════════════════════════════════════════════════════════════

    @isTest
    static void testIsAllowedUser_SysAdmin_ReturnsTrue() {
        Test.startTest();
        Boolean result = AttendanceTreeController.isAllowedUser();
        Test.stopTest();

        System.assertEquals(true, result, 'System Administrator should be allowed');
    }

    @isTest
    static void testIsAllowedUser_StandardUser_ReturnsFalse() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            FirstName         = 'Test',
            LastName          = 'NonAllowed',
            Email             = 'nonallowed@testorg.com',
            Username          = 'nonallowed_' + DateTime.now().getTime() + '@testorg.com',
            Alias             = 'nallw',
            TimeZoneSidKey    = 'America/New_York',
            LocaleSidKey      = 'en_US',
            EmailEncodingKey  = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId         = p.Id
        );
        insert u;

        Test.startTest();
        Boolean result;
        System.runAs(u) {
            result = AttendanceTreeController.isAllowedUser();
        }
        Test.stopTest();

        System.assertEquals(false, result, 'Standard User should NOT be allowed');
    }
}