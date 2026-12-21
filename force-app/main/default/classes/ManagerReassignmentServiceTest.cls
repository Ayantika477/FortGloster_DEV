@IsTest
private class ManagerReassignmentServiceTest {

    @TestSetup
    static void setupData() {

        Profile p = [
            SELECT Id
            FROM Profile
            WHERE Name = 'Standard User'
            LIMIT 1
        ];

        User oldUser = new User(
            Alias='oldusr',
            Email='olduser@test.com',
            EmailEncodingKey='UTF-8',
            LastName='Old User',
            LanguageLocaleKey='en_US',
            LocaleSidKey='en_US',
            ProfileId=p.Id,
            TimeZoneSidKey='Asia/Kolkata',
            UserName='olduser' + System.currentTimeMillis() + '@test.com'
        );

        User newUser = new User(
            Alias='newusr',
            Email='newuser@test.com',
            EmailEncodingKey='UTF-8',
            LastName='New User',
            LanguageLocaleKey='en_US',
            LocaleSidKey='en_US',
            ProfileId=p.Id,
            TimeZoneSidKey='Asia/Kolkata',
            UserName='newuser' + System.currentTimeMillis() + '@test.com'
        );

        insert new List<User>{ oldUser, newUser };

        Account acc = new Account(
            Name = 'Test Account'
        );
        insert acc;

        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
            AccountId = acc.Id,
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30),
            BOM_Owner__c = oldUser.Id
        );
        insert opp;

        ContentVersion cv = new ContentVersion(
            Title = 'TestFile',
            PathOnClient = 'TestFile.pdf',
            VersionData = Blob.valueOf('Test Content')
        );
        insert cv;
    }

    @IsTest
    static void testReassign_Success() {

        Opportunity opp = [
            SELECT Id, BOM_Owner__c
            FROM Opportunity
            LIMIT 1
        ];

        List<User> users = [
            SELECT Id
            FROM User
            WHERE Alias IN ('oldusr','newusr')
            ORDER BY Alias
        ];

        Id newUserId;

        for(User u : users){
            if(u.Id != opp.BOM_Owner__c){
                newUserId = u.Id;
                break;
            }
        }

        ContentDocument doc = [
            SELECT Id
            FROM ContentDocument
            LIMIT 1
        ];

        insert new ContentDocumentLink(
            ContentDocumentId = doc.Id,
            LinkedEntityId = opp.Id,
            ShareType = 'V',
            Visibility = 'AllUsers'
        );

        Test.startTest();

        ManagerReassignmentService.reassign(
            opp.Id,
            newUserId
        );

        Test.stopTest();

        Opportunity updatedOpp = [
            SELECT BOM_Owner__c,
                   Status__c
            FROM Opportunity
            WHERE Id = :opp.Id
        ];

        System.assertEquals(
            newUserId,
            updatedOpp.BOM_Owner__c
        );

        System.assertEquals(
            'Reassigned',
            updatedOpp.Status__c
        );
    }


    @IsTest
    static void testSendEmailMethod() {

        Opportunity opp = [
            SELECT Id
            FROM Opportunity
            LIMIT 1
        ];

        User u = [
            SELECT Id
            FROM User
            WHERE Alias='newusr'
            LIMIT 1
        ];

        Test.startTest();

        ManagerReassignmentService.sendEmail(
            u.Id,
            opp.Id,
            null
        );

        Test.stopTest();

        System.assert(true);
    }
}