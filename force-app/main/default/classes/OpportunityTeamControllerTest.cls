@isTest
private class OpportunityTeamControllerTest {

    @TestSetup
    static void setup() {
        // Create the user in its own context to avoid MIXED_DML_OPERATION
        User u = new User(
            FirstName = 'Team', LastName = 'Member',
            Alias = 'tmem',
            Email = 'teammember@example.com',
            Username = 'teammember' + System.currentTimeMillis() + '@example.com.test',
            ProfileId = UserInfo.getProfileId(),
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'Asia/Kolkata');
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert u;
        }

        Opportunity opp = new Opportunity(
            Name = 'Test Opp', StageName = 'Prospecting',
            CloseDate = Date.today().addDays(10));
        insert opp;

        // Remove any members auto-added by flows/triggers/default teams
        delete [SELECT Id FROM OpportunityTeamMember WHERE OpportunityId = :opp.Id];

        insert new OpportunityTeamMember(
            OpportunityId = opp.Id, UserId = u.Id, TeamMemberRole = 'Manager');
    }

    @isTest
    static void testGetTeamMembers() {
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Test Opp' LIMIT 1];
        User u = [SELECT Id FROM User WHERE LastName = 'Member' AND Alias = 'tmem' LIMIT 1];

        Test.startTest();
        List<OpportunityTeamController.TeamMemberWrapper> rows =
            OpportunityTeamController.getTeamMembers(opp.Id);
        Test.stopTest();

        // Match the DB, not a hardcoded number
        Integer dbCount = [SELECT COUNT() FROM OpportunityTeamMember WHERE OpportunityId = :opp.Id];
        System.assertEquals(dbCount, rows.size());

        OpportunityTeamController.TeamMemberWrapper found;
        for (OpportunityTeamController.TeamMemberWrapper w : rows) {
            if (w.userId == u.Id) {
                found = w;
            }
        }
        System.assertNotEquals(null, found, 'Created team member should be returned');
        System.assertEquals('Manager', found.role);
        System.assertEquals('Team Member', found.userName);
        System.assertEquals('Test Opp', found.opportunityName);
    }

    @isTest
    static void testOpportunityWithoutTeam() {
        Opportunity opp2 = new Opportunity(
            Name = 'Empty Opp', StageName = 'Prospecting',
            CloseDate = Date.today().addDays(10));
        insert opp2;

        // Remove any members auto-added by flows/triggers/default teams
        delete [SELECT Id FROM OpportunityTeamMember WHERE OpportunityId = :opp2.Id];

        List<OpportunityTeamController.TeamMemberWrapper> rows =
            OpportunityTeamController.getTeamMembers(opp2.Id);

        System.assertEquals(0, rows.size());
    }
}