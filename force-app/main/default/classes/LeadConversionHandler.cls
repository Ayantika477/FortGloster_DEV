public without sharing class LeadConversionHandler {
    
        public static void shareOpportunityWithManager(
            List<Lead> newList,
            Map<Id, Lead> oldMap
        ) {
            Map<Id, Id> oppIdToLeadOwner = new Map<Id, Id>();
    
            for (Lead ld : newList) {
                Lead oldLd = oldMap.get(ld.Id);
    
                Boolean justConverted =
                    oldLd.IsConverted == false &&
                    ld.IsConverted == true &&
                    ld.ConvertedOpportunityId != null;
    
                if (justConverted) {
                    oppIdToLeadOwner.put(ld.ConvertedOpportunityId, ld.OwnerId);
                }
            }
    
            if (oppIdToLeadOwner.isEmpty()) {
                return;
            }
    
            Set<Id> ownerIds = new Set<Id>(oppIdToLeadOwner.values());
    
            // Find each owner's manager, including manager's active status
            Map<Id, Id> userIdToManagerId = new Map<Id, Id>();
            Map<Id, Boolean> managerIsActive = new Map<Id, Boolean>();
    
            for (User u : [
                SELECT Id, ManagerId, Manager.IsActive
                FROM User
                WHERE Id IN :ownerIds
            ]) {
                if (u.ManagerId != null) {
                    userIdToManagerId.put(u.Id, u.ManagerId);
                    managerIsActive.put(u.ManagerId, u.Manager.IsActive);
                }
            }
    
            Map<String, OpportunityShare> existingShares = new Map<String, OpportunityShare>();
            for (OpportunityShare os : [
                SELECT Id, OpportunityId, UserOrGroupId
                FROM OpportunityShare
                WHERE OpportunityId IN :oppIdToLeadOwner.keySet()
                AND RowCause = 'Manual'
            ]) {
                existingShares.put(os.OpportunityId + '-' + os.UserOrGroupId, os);
            }
    
            List<OpportunityShare> sharesToInsert = new List<OpportunityShare>();
            List<String> errorMessages = new List<String>();
    
            for (Id oppId : oppIdToLeadOwner.keySet()) {
                Id leadOwnerId = oppIdToLeadOwner.get(oppId);
                Id managerId = userIdToManagerId.get(leadOwnerId);
    
                if (managerId == null) {
                    errorMessages.add(
                        'Opportunity ' + oppId +
                        ': Manager not found for owner ' + leadOwnerId
                    );
                    continue;
                }
    
                if (managerIsActive.get(managerId) != true) {
                    errorMessages.add(
                        'Opportunity ' + oppId +
                        ': Manager ' + managerId +
                        ' is deactivated. Sharing skipped.'
                    );
                    continue;
                }
    
                if (managerId == leadOwnerId) {
                    continue; // manager is the owner, nothing to share
                }
    
                String key = oppId + '-' + managerId;
                if (existingShares.containsKey(key)) {
                    continue; // already shared
                }
    
                OpportunityShare share = new OpportunityShare();
                share.OpportunityId = oppId;
                share.UserOrGroupId = managerId;
                share.OpportunityAccessLevel = 'Edit';
                share.RowCause = Schema.OpportunityShare.RowCause.Manual;
    
                sharesToInsert.add(share);
            }
    
            if (!sharesToInsert.isEmpty()) {
                Database.SaveResult[] results =
                    Database.insert(sharesToInsert, false);
    
                for (Integer i = 0; i < results.size(); i++) {
                    if (!results[i].isSuccess()) {
                        for (Database.Error err : results[i].getErrors()) {
                            errorMessages.add(
                                'Opportunity ' + sharesToInsert[i].OpportunityId +
                                ': Share insert failed - ' + err.getMessage()
                            );
                        }
                    }
                }
            }
    
            if (!errorMessages.isEmpty()) {
                for (String msg : errorMessages) {
                    System.debug(LoggingLevel.ERROR, msg);
                }
            }
        }
    }