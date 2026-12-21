/**
 * UserTriggerHandler
 * USE CASE: When a user's Manager (ManagerId) changes:
 *
 *   Opportunities owned by that user
 *     - the NEW manager is added to the Opportunity Team
 *     - the OLD manager is removed from the Opportunity Team
 *       (and their leftover manual share is removed)
 *
 *   Daily Logs owned by that user, and their related Visits
 *     - the NEW manager gets a manual share
 *     - the OLD manager's manual share is removed
 *
 * WHY BATCHES? User is a setup object, while Opportunity Team / share rows are not,
 * so they can't be changed in one transaction (MIXED_DML_OPERATION). Each batch runs in
 * its own transaction and handles thousands of records safely.
 */
public with sharing class UserTriggerHandler {

    private static final Integer BATCH_SIZE           = 200; // Opportunities per execute() chunk
    private static final Integer DAILY_LOG_BATCH_SIZE = 25;  // Daily Logs per execute() chunk
                                                              // (each chunk also shares all visits of those logs)

    // TEST ONLY: Salesforce allows only one Database.executeBatch per test method, so tests
    // that run this handler set this to true to skip the Daily Log batch. Always false in production.
    @TestVisible private static Boolean skipDailyLogBatchInTest = false;

    public static void onAfterUpdate(List<User> newList, Map<Id, User> oldMap) {

        Map<Id, Id> ownerToOldMgr = new Map<Id, Id>(); // ownerId -> old manager
        Map<Id, Id> ownerToNewMgr = new Map<Id, Id>(); // ownerId -> new manager

        // Find only the users whose Manager actually changed
        for (User u : newList) {
            Id oldMgr = oldMap.get(u.Id).ManagerId;
            if (u.ManagerId != oldMgr) {
                ownerToOldMgr.put(u.Id, oldMgr);
                ownerToNewMgr.put(u.Id, u.ManagerId);
            }
        }

        if (!ownerToNewMgr.isEmpty()) {

            // 1) Opportunities -> Opportunity Team (asynchronous, separate transaction)
            Database.executeBatch(
                new ReshareOpportunityBatch(ownerToOldMgr, ownerToNewMgr),
                BATCH_SIZE
            );

            // 2) Daily Logs + related Visits -> Manual shares (asynchronous, separate transaction)
            if (!skipDailyLogBatchInTest) {
                Database.executeBatch(
                    new ReshareDailyLogBatch(new Set<Id>(ownerToNewMgr.keySet())),
                    DAILY_LOG_BATCH_SIZE
                );
            }
        }
    }
}