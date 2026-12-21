/**
 * @description This service class manages Apex Managed Sharing for Daily_Log__c
 *              and related CheckIn_CMV__Visit__c records. It ensures that each
 *              record is shared with the record owner's Manager (ManagerId) and
 *              L2 Manager (L2_Manager__c), granting Edit access.
 *
 *              The class provides methods to:
 *              • Share Daily Logs and automatically propagate sharing to related Visits.
 *              • Share Visit records independently when they are created or updated.
 *              • Insert new share records and remove obsolete ones to keep access in sync
 *                when ownership or managerial hierarchy changes.
 *
 *              The implementation is bulk-safe, avoids SOQL/DML inside loops, and is
 *              designed to be production-ready using Apex Managed Sharing.
 *
 * @author Pratik Mondal
 */

public without sharing class AttendanceSharingService {

    /*-------------------------------------------------------
     * Share Daily Logs with Manager and L2 Manager
     *------------------------------------------------------*/
    public static void handleDailyLogSharing(Set<Id> dailyLogIds) {
        System.debug('=== handleDailyLogSharing START ===');
        System.debug('Daily Log Ids Received: ' + dailyLogIds);

        if (dailyLogIds == null || dailyLogIds.isEmpty()) {
            System.debug('No Daily Log Ids provided. Exiting method.');
            return;
        }

        // Step 1: Fetch Daily Logs to get OwnerIds
        List<Daily_Log__c> logs = [
            SELECT Id, Name, OwnerId
            FROM Daily_Log__c
            WHERE Id IN :dailyLogIds
        ];
        System.debug('Fetched Daily Logs: ' + logs);

        Set<Id> ownerIds = new Set<Id>();
        for (Daily_Log__c log : logs) {
            ownerIds.add(log.OwnerId);
            System.debug('Log Id: ' + log.Id + ' | Owner Id: ' + log.OwnerId);
        }

        // Step 2: Fetch User details (Manager and L2 Manager)
        Map<Id, User> userMap = new Map<Id, User>(
            [SELECT Id, Name, ManagerId, Manager.Name, L2_Manager__c, L2_Manager__r.Name
             FROM User
             WHERE Id IN :ownerIds]
        );
        System.debug('User Map (Owner -> User Details): ' + userMap);

        // Map of Daily Log to Users for sharing
        Map<Id, Set<Id>> logToUsersMap = new Map<Id, Set<Id>>();

        for (Daily_Log__c log : logs) {
            Set<Id> userIds = new Set<Id>();
            User owner = userMap.get(log.OwnerId);

            if (owner != null) {
                System.debug('Processing Log: ' + log.Id +
                             ' | Owner: ' + owner.Name +
                             ' | Manager: ' + owner.ManagerId +
                             ' | Manager Name: ' + owner.Manager.Name +
                             ' | L2 Manager: ' + owner.L2_Manager__c +
                             ' | L2 Manager Name: ' + owner.L2_Manager__r.Name);

                if (owner.ManagerId != null) {
                    userIds.add(owner.ManagerId);
                } else {
                    System.debug('No Manager found for Owner: ' + owner.Name);
                }

                if (owner.L2_Manager__c != null) {
                    userIds.add(owner.L2_Manager__c);
                } else {
                    System.debug('No L2 Manager found for Owner: ' + owner.Name);
                }
            } else {
                System.debug('Owner not found in userMap for Log Id: ' + log.Id);
            }

            if (!userIds.isEmpty()) {
                logToUsersMap.put(log.Id, userIds);
                System.debug('Users to share for Log ' + log.Id + ': ' + userIds);
            } else {
                System.debug('No users identified for sharing for Log Id: ' + log.Id);
            }
        }

        System.debug('Final Log to Users Map: ' + logToUsersMap);

        // Apply sharing to Daily Logs
        upsertDailyLogShares(logToUsersMap);

        // Step 3: Share related Visits
        List<CheckIn_CMV__Visit__c> visits = [
            SELECT Id, Name, Daily_Log__c
            FROM CheckIn_CMV__Visit__c
            WHERE Daily_Log__c IN :dailyLogIds
        ];
        System.debug('Related Visits Found: ' + visits);

        Map<Id, Set<Id>> visitToUsersMap = new Map<Id, Set<Id>>();
        for (CheckIn_CMV__Visit__c visit : visits) {
            if (logToUsersMap.containsKey(visit.Daily_Log__c)) {
                visitToUsersMap.put(
                    visit.Id,
                    logToUsersMap.get(visit.Daily_Log__c)
                );
                System.debug('Visit ' + visit.Id + ' will be shared with: ' +
                             logToUsersMap.get(visit.Daily_Log__c));
            }
        }

        upsertVisitShares(visitToUsersMap);
        System.debug('=== handleDailyLogSharing END ===');
    }

    /*-------------------------------------------------------
     * Share Visits Created Independently
     *------------------------------------------------------*/
    public static void handleVisitSharing(Set<Id> visitIds) {
        System.debug('=== handleVisitSharing START ===');
        System.debug('Visit Ids Received: ' + visitIds);

        if (visitIds == null || visitIds.isEmpty()) {
            System.debug('No Visit Ids provided. Exiting method.');
            return;
        }

        // Fetch Visits with Daily Log Owner
        List<CheckIn_CMV__Visit__c> visits = [
            SELECT Id, Name, Daily_Log__c, Daily_Log__r.OwnerId
            FROM CheckIn_CMV__Visit__c
            WHERE Id IN :visitIds
        ];
        System.debug('Fetched Visits: ' + visits);

        Set<Id> ownerIds = new Set<Id>();
        for (CheckIn_CMV__Visit__c visit : visits) {
            if (visit.Daily_Log__r.OwnerId != null) {
                ownerIds.add(visit.Daily_Log__r.OwnerId);
            }
        }

        // Fetch User details
        Map<Id, User> userMap = new Map<Id, User>(
            [SELECT Id, Name, ManagerId, Manager.Name, L2_Manager__c, L2_Manager__r.Name
             FROM User
             WHERE Id IN :ownerIds]
        );
        System.debug('User Map for Visits: ' + userMap);

        Map<Id, Set<Id>> visitToUsersMap = new Map<Id, Set<Id>>();

        for (CheckIn_CMV__Visit__c visit : visits) {
            Set<Id> userIds = new Set<Id>();
            User owner = userMap.get(visit.Daily_Log__r.OwnerId);

            if (owner != null) {
                System.debug('Processing Visit: ' + visit.Id +
                             ' | Owner: ' + owner.Name +
                             ' | Manager: ' + owner.ManagerId +
                             ' | Manager Name: ' + owner.Manager.Name +
                             ' | L2 Manager: ' + owner.L2_Manager__c +
                             ' | L2 Manager Name: ' + owner.L2_Manager__r.Name);

                if (owner.ManagerId != null) {
                    userIds.add(owner.ManagerId);
                }
                if (owner.L2_Manager__c != null) {
                    userIds.add(owner.L2_Manager__c);
                }
            }

            if (!userIds.isEmpty()) {
                visitToUsersMap.put(visit.Id, userIds);
                System.debug('Users to share for Visit ' + visit.Id + ': ' + userIds);
            }
        }

        System.debug('Final Visit to Users Map: ' + visitToUsersMap);
        upsertVisitShares(visitToUsersMap);
        System.debug('=== handleVisitSharing END ===');
    }

    /*-------------------------------------------------------
     * Helper Method: Upsert Daily Log Shares
     *------------------------------------------------------*/
    private static void upsertDailyLogShares(Map<Id, Set<Id>> logToUsersMap) {
        System.debug('=== upsertDailyLogShares START ===');
        System.debug('Input Map: ' + logToUsersMap);

        if (logToUsersMap.isEmpty()) {
            System.debug('No sharing required for Daily Logs.');
            return;
        }

        Set<Id> logIds = logToUsersMap.keySet();

        List<Daily_Log__Share> existingShares = [
            SELECT Id, ParentId, UserOrGroupId, AccessLevel, RowCause
            FROM Daily_Log__Share
            WHERE ParentId IN :logIds
            AND RowCause = 'Manual'
        ];
        System.debug('Existing Daily Log Shares: ' + existingShares);

        Map<String, Daily_Log__Share> existingShareMap = new Map<String, Daily_Log__Share>();
        for (Daily_Log__Share share : existingShares) {
            existingShareMap.put(
                share.ParentId + '-' + share.UserOrGroupId,
                share
            );
        }

        List<Daily_Log__Share> sharesToInsert = new List<Daily_Log__Share>();
        List<Daily_Log__Share> sharesToDelete = new List<Daily_Log__Share>();

        for (Id logId : logIds) {
            Set<Id> newUsers = logToUsersMap.get(logId);

            for (Id userId : newUsers) {
                String key = logId + '-' + userId;
                if (!existingShareMap.containsKey(key)) {
                    Daily_Log__Share shareRec = new Daily_Log__Share(
                        ParentId = logId,
                        UserOrGroupId = userId,
                        AccessLevel = 'Edit',
                        RowCause = Schema.Daily_Log__Share.RowCause.Manual
                    );
                    sharesToInsert.add(shareRec);
                    System.debug('Preparing to INSERT Daily Log Share: ' + shareRec);
                }
            }

            for (String key : existingShareMap.keySet()) {
                if (key.startsWith(logId + '-')) {
                    Id existingUserId = key.split('-')[1];
                    if (!newUsers.contains(existingUserId)) {
                        sharesToDelete.add(existingShareMap.get(key));
                        System.debug('Preparing to DELETE Daily Log Share: ' +
                                     existingShareMap.get(key));
                    }
                }
            }
        }

        if (!sharesToInsert.isEmpty()) {
            Database.SaveResult[] insertResults = Database.insert(sharesToInsert, false);
            for (Integer i = 0; i < insertResults.size(); i++) {
                if (insertResults[i].isSuccess()) {
                    System.debug('SUCCESS: Share inserted for Daily Log -> ' +
                                 sharesToInsert[i]);
                } else {
                    for (Database.Error err : insertResults[i].getErrors()) {
                        System.debug('ERROR inserting Daily Log Share: ' +
                                     err.getStatusCode() + ' - ' + err.getMessage());
                    }
                }
            }
        }

        if (!sharesToDelete.isEmpty()) {
            Database.DeleteResult[] deleteResults = Database.delete(sharesToDelete, false);
            for (Integer i = 0; i < deleteResults.size(); i++) {
                if (deleteResults[i].isSuccess()) {
                    System.debug('SUCCESS: Share deleted -> ' + sharesToDelete[i]);
                } else {
                    for (Database.Error err : deleteResults[i].getErrors()) {
                        System.debug('ERROR deleting Daily Log Share: ' +
                                     err.getStatusCode() + ' - ' + err.getMessage());
                    }
                }
            }
        }

        System.debug('=== upsertDailyLogShares END ===');
    }

    /*-------------------------------------------------------
     * Helper Method: Upsert Visit Shares
     *------------------------------------------------------*/
    private static void upsertVisitShares(Map<Id, Set<Id>> visitToUsersMap) {
        System.debug('=== upsertVisitShares START ===');
        System.debug('Input Map: ' + visitToUsersMap);

        if (visitToUsersMap.isEmpty()) {
            System.debug('No sharing required for Visits.');
            return;
        }

        Set<Id> visitIds = visitToUsersMap.keySet();

        List<CheckIn_CMV__Visit__Share> existingShares = [
            SELECT Id, ParentId, UserOrGroupId, AccessLevel, RowCause
            FROM CheckIn_CMV__Visit__Share
            WHERE ParentId IN :visitIds
            AND RowCause = 'Manual'
        ];
        System.debug('Existing Visit Shares: ' + existingShares);

        Map<String, CheckIn_CMV__Visit__Share> existingShareMap =
            new Map<String, CheckIn_CMV__Visit__Share>();

        for (CheckIn_CMV__Visit__Share share : existingShares) {
            existingShareMap.put(
                share.ParentId + '-' + share.UserOrGroupId,
                share
            );
        }

        List<CheckIn_CMV__Visit__Share> sharesToInsert =
            new List<CheckIn_CMV__Visit__Share>();
        List<CheckIn_CMV__Visit__Share> sharesToDelete =
            new List<CheckIn_CMV__Visit__Share>();

        for (Id visitId : visitIds) {
            Set<Id> newUsers = visitToUsersMap.get(visitId);

            for (Id userId : newUsers) {
                String key = visitId + '-' + userId;
                if (!existingShareMap.containsKey(key)) {
                    CheckIn_CMV__Visit__Share shareRec =
                        new CheckIn_CMV__Visit__Share(
                            ParentId = visitId,
                            UserOrGroupId = userId,
                            AccessLevel = 'Edit',
                            RowCause = Schema.CheckIn_CMV__Visit__Share.RowCause.Manual
                        );
                    sharesToInsert.add(shareRec);
                    System.debug('Preparing to INSERT Visit Share: ' + shareRec);
                }
            }

            for (String key : existingShareMap.keySet()) {
                if (key.startsWith(visitId + '-')) {
                    Id existingUserId = key.split('-')[1];
                    if (!newUsers.contains(existingUserId)) {
                        sharesToDelete.add(existingShareMap.get(key));
                        System.debug('Preparing to DELETE Visit Share: ' +
                                     existingShareMap.get(key));
                    }
                }
            }
        }

        if (!sharesToInsert.isEmpty()) {
            Database.SaveResult[] insertResults =
                Database.insert(sharesToInsert, false);
            for (Integer i = 0; i < insertResults.size(); i++) {
                if (insertResults[i].isSuccess()) {
                    System.debug('SUCCESS: Visit Share inserted -> ' +
                                 sharesToInsert[i]);
                } else {
                    for (Database.Error err : insertResults[i].getErrors()) {
                        System.debug('ERROR inserting Visit Share: ' +
                                     err.getStatusCode() + ' - ' + err.getMessage());
                    }
                }
            }
        }

        if (!sharesToDelete.isEmpty()) {
            Database.DeleteResult[] deleteResults =
                Database.delete(sharesToDelete, false);
            for (Integer i = 0; i < deleteResults.size(); i++) {
                if (deleteResults[i].isSuccess()) {
                    System.debug('SUCCESS: Visit Share deleted -> ' +
                                 sharesToDelete[i]);
                } else {
                    for (Database.Error err : deleteResults[i].getErrors()) {
                        System.debug('ERROR deleting Visit Share: ' +
                                     err.getStatusCode() + ' - ' + err.getMessage());
                    }
                }
            }
        }

        System.debug('=== upsertVisitShares END ===');
    }
}