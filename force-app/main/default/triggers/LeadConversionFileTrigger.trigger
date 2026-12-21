trigger LeadConversionFileTrigger on Lead (after update) {

    Trigger_Switch_for_Lead__mdt triggerSwitch =
        Trigger_Switch_for_Lead__mdt.getInstance('Lead_Trigger_Button');

    // Kill switch: if the record is missing or unchecked, do nothing
    if (triggerSwitch == null || triggerSwitch.Lead_Trigger__c != true) {
        return;
    }

    LeadConversionHandler.shareOpportunityWithManager(
        Trigger.new,
        Trigger.oldMap
    );
}




// trigger LeadConversionFileTrigger on Lead (after update) {
    

//     Map<Id, Id> leadToOppMap = new Map<Id, Id>();

//     // Detect conversion
//     for (Lead ld : Trigger.new) {
//         Lead oldLd = Trigger.oldMap.get(ld.Id);

//         if (ld.IsConverted && !oldLd.IsConverted && ld.ConvertedOpportunityId != null) {
//             leadToOppMap.put(ld.Id, ld.ConvertedOpportunityId);
//         }
//     }

//     if (!leadToOppMap.isEmpty()) {

//         // Get Public Group Id
//         Id groupId;
//         try {
//             groupId = [SELECT Id FROM Group WHERE Name = 'FG_Costing_Team' LIMIT 1].Id;
//         } catch (Exception e) {
//             System.debug('FG_Costing_Team group not found');
//         }

//         List<ContentDocumentLink> newLinksToInsert = new List<ContentDocumentLink>();
//         List<ContentDocumentLink> groupLinksToInsert = new List<ContentDocumentLink>();

//         // Fetch files from Lead
//         List<ContentDocumentLink> existingLinks = [
//             SELECT ContentDocumentId, LinkedEntityId
//             FROM ContentDocumentLink
//             WHERE LinkedEntityId IN :leadToOppMap.keySet()
//         ];

//         for (ContentDocumentLink cdl : existingLinks) {

//             Id oppId = leadToOppMap.get(cdl.LinkedEntityId);

//             // Link to Opportunity
//             newLinksToInsert.add(new ContentDocumentLink(
//                 ContentDocumentId = cdl.ContentDocumentId,
//                 LinkedEntityId = oppId,
//                 ShareType = 'V',
//                 Visibility = 'AllUsers'
//             ));

//             // Share with Public Group
//             if (groupId != null) {
//                 groupLinksToInsert.add(new ContentDocumentLink(
//                     ContentDocumentId = cdl.ContentDocumentId,
//                     LinkedEntityId = groupId,
//                     ShareType = 'V',
//                     Visibility = 'AllUsers'
//                 ));
//             }
//         }

//         if (!newLinksToInsert.isEmpty()) {
//             Database.insert(newLinksToInsert, false);
//         }

//         if (!groupLinksToInsert.isEmpty()) {
//             Database.insert(groupLinksToInsert, false);
//         }
//     }
// }