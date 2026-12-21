@IsTest
private class LeadConversionHandlerTest {

    // ============================================================
    // Helper: Create User
    // ============================================================
    private static User createUser(
        String firstName,
        String lastName,
        Id managerId
    ) {
        Profile p = [
            SELECT Id
            FROM Profile
            WHERE UserType = 'Standard'
            LIMIT 1
        ];

        String uniqueValue =
            firstName +
            lastName +
            String.valueOf(DateTime.now().getTime());

        User u = new User(
            FirstName = firstName,
            LastName = lastName,
            Alias = (firstName.substring(0, 1) + lastName.substring(0, 2))
                .toLowerCase(),
            Email = uniqueValue + '@test.com',
            Username = uniqueValue + '@test.com',
            ProfileId = p.Id,
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ManagerId = managerId
        );

        insert u;
        return u;
    }


    // ============================================================
    // Test 1
    // Lead converted
    // Owner has active manager
    // Opportunity should be shared with manager
    // ============================================================
    @IsTest
    static void testManagerSharingAfterLeadConversion() {

        // --------------------------------------------------------
        // Verify trigger switch exists and is enabled
        // --------------------------------------------------------
        Trigger_Switch_for_Lead__mdt triggerSwitch =
            Trigger_Switch_for_Lead__mdt.getInstance(
                'Lead_Trigger_Button'
            );

        System.assertNotEquals(
            null,
            triggerSwitch,
            'Custom Metadata Lead_Trigger_Button must exist'
        );

        System.assertEquals(
            true,
            triggerSwitch.Lead_Trigger__c,
            'Lead trigger switch must be enabled for this test'
        );


        // --------------------------------------------------------
        // Create manager
        // --------------------------------------------------------
        User manager = createUser(
            'Test',
            'Manager',
            null
        );


        // --------------------------------------------------------
        // Create Lead Owner whose manager is above user
        // --------------------------------------------------------
        User leadOwner = createUser(
            'Test',
            'Owner',
            manager.Id
        );


        // --------------------------------------------------------
        // Create Lead
        // --------------------------------------------------------
        Lead leadRecord = new Lead(
            FirstName = 'Test',
            LastName = 'Lead',
            Company = 'Test Company',
            Email = 'testlead@test.com',
             Project_Name__c = 'Test Project',
            OwnerId = leadOwner.Id
        );

        insert leadRecord;


        // --------------------------------------------------------
        // Convert Lead
        // This causes Lead after-update trigger to fire.
        // --------------------------------------------------------
        Test.startTest();

      LeadStatus convertedStatus = [
    SELECT MasterLabel
    FROM LeadStatus
    WHERE IsConverted = true
    LIMIT 1
];

Database.LeadConvert leadConvert =
    new Database.LeadConvert();

leadConvert.setLeadId(leadRecord.Id);
leadConvert.setDoNotCreateOpportunity(false);
leadConvert.setOpportunityName('Test Opportunity');
leadConvert.setConvertedStatus(convertedStatus.MasterLabel);

Database.LeadConvertResult conversionResult =
    Database.convertLead(leadConvert);

        Test.stopTest();


        // --------------------------------------------------------
        // Verify conversion succeeded
        // --------------------------------------------------------
        System.assertEquals(
            true,
            conversionResult.isSuccess(),
            'Lead conversion should be successful'
        );

        System.assertNotEquals(
            null,
            conversionResult.getOpportunityId(),
            'Opportunity should be created'
        );


        Id opportunityId =
            conversionResult.getOpportunityId();


        // --------------------------------------------------------
        // Verify Lead is converted
        // --------------------------------------------------------
        Lead convertedLead = [
            SELECT Id,
                   IsConverted,
                   ConvertedOpportunityId,
                   OwnerId
            FROM Lead
            WHERE Id = :leadRecord.Id
        ];

        System.assertEquals(
            true,
            convertedLead.IsConverted,
            'Lead should be converted'
        );

        System.assertEquals(
            opportunityId,
            convertedLead.ConvertedOpportunityId,
            'Converted Opportunity should match'
        );


        // --------------------------------------------------------
        // Verify Opportunity Share
        // --------------------------------------------------------
        List<OpportunityShare> shares = [
            SELECT Id,
                   OpportunityId,
                   UserOrGroupId,
                   OpportunityAccessLevel,
                   RowCause
            FROM OpportunityShare
            WHERE OpportunityId = :opportunityId
            AND UserOrGroupId = :manager.Id
            AND RowCause = 'Manual'
        ];


        System.assertEquals(
            1,
            shares.size(),
            'Opportunity should be shared with the manager'
        );


        OpportunityShare managerShare = shares[0];


        System.assertEquals(
            opportunityId,
            managerShare.OpportunityId
        );

        System.assertEquals(
            manager.Id,
            managerShare.UserOrGroupId
        );

        System.assertEquals(
            'Edit',
            managerShare.OpportunityAccessLevel
        );

        System.assertEquals(
            Schema.OpportunityShare.RowCause.Manual,
            managerShare.RowCause
        );
    }


    // ============================================================
    // Test 2
    // Owner does not have a manager
    // No OpportunityShare should be created
    // ============================================================
    @IsTest
    static void testOwnerWithoutManager() {

        User leadOwner = createUser(
            'No',
            'Manager',
            null
        );


        Lead leadRecord = new Lead(
            FirstName = 'No',
            LastName = 'Manager',
            Company = 'Test Company',
            Email = 'nomanager@test.com',
             Project_Name__c = 'Test Project',
            OwnerId = leadOwner.Id
        );

        insert leadRecord;


        Test.startTest();

       LeadStatus convertedStatus = [
    SELECT MasterLabel
    FROM LeadStatus
    WHERE IsConverted = true
    LIMIT 1
];

Database.LeadConvert leadConvert =
    new Database.LeadConvert();

leadConvert.setLeadId(leadRecord.Id);
leadConvert.setDoNotCreateOpportunity(false);
leadConvert.setOpportunityName('No Manager Opportunity');
leadConvert.setConvertedStatus(convertedStatus.MasterLabel);

Database.LeadConvertResult conversionResult =
    Database.convertLead(leadConvert);

        Test.stopTest();


        System.assertEquals(
            true,
            conversionResult.isSuccess(),
            'Lead conversion should succeed'
        );


        Id opportunityId =
            conversionResult.getOpportunityId();


        // --------------------------------------------------------
        // Verify no manager share exists
        // --------------------------------------------------------
        List<OpportunityShare> shares = [
            SELECT Id
            FROM OpportunityShare
            WHERE OpportunityId = :opportunityId
            AND RowCause = 'Manual'
        ];


        System.assertEquals(
            0,
            shares.size(),
            'No OpportunityShare should be created when owner has no manager'
        );
    }


    // ============================================================
    // Test 4
    // Non-conversion update should do nothing
    // ============================================================
    @IsTest
    static void testNonConversionUpdate() {

        User manager = createUser(
            'Normal',
            'Manager',
            null
        );

        User leadOwner = createUser(
            'Normal',
            'Owner',
            manager.Id
        );


        Lead leadRecord = new Lead(
            FirstName = 'Normal',
            LastName = 'Lead',
            Company = 'Normal Company',
            Email = 'normal@test.com',
             Project_Name__c = 'Test Project',
            OwnerId = leadOwner.Id
        );

        insert leadRecord;


        // --------------------------------------------------------
        // Normal Lead update.
        // IsConverted remains false.
        // --------------------------------------------------------
        Test.startTest();

        leadRecord.LastName = 'Updated';
        update leadRecord;

        Test.stopTest();


        // --------------------------------------------------------
        // Verify Lead is still not converted
        // --------------------------------------------------------
        Lead updatedLead = [
            SELECT Id,
                   IsConverted,
                   ConvertedOpportunityId
            FROM Lead
            WHERE Id = :leadRecord.Id
        ];


        System.assertEquals(
            false,
            updatedLead.IsConverted,
            'Lead should not be converted'
        );

        System.assertEquals(
            null,
            updatedLead.ConvertedOpportunityId,
            'No Opportunity should exist from conversion'
        );
    }
    
    // ============================================================
    // Test: Force OpportunityShare DML failure to cover error handling
    // ============================================================
    @IsTest
    static void testShareOpportunityInsertFailure() {
        // 1. Create a Manager and Owner
        User manager = createUser('Error', 'Manager', null);
        User leadOwner = createUser('Error', 'Owner', manager.Id);

        // 2. Mock Lead records using JSON deserialization (allows setting system fields)
        Id fakeLeadId = '00Q000000000001AAA';
        Id fakeOppId  = '006000000000000AAA'; // Non-existent Opportunity ID

        Lead oldLead = (Lead) JSON.deserialize(
            '{"Id":"' + fakeLeadId + '", "IsConverted":false}', 
            Lead.class
        );

        Lead newLead = (Lead) JSON.deserialize(
            '{"Id":"' + fakeLeadId + '", "IsConverted":true, "ConvertedOpportunityId":"' + fakeOppId + '", "OwnerId":"' + leadOwner.Id + '"}', 
            Lead.class
        );

        Map<Id, Lead> oldMap = new Map<Id, Lead>{ oldLead.Id => oldLead };
        List<Lead> newList = new List<Lead>{ newLead };

        // 3. Invoke handler directly
        Test.startTest();
        LeadConversionHandler.shareOpportunityWithManager(newList, oldMap);
        Test.stopTest();

        // 4. Verify no actual share record was saved in the database
        List<OpportunityShare> shares = [
            SELECT Id 
            FROM OpportunityShare 
            WHERE OpportunityId = :fakeOppId
        ];
        System.assertEquals(0, shares.size(), 'No share record should be saved for a non-existent Opportunity.');
    }

}