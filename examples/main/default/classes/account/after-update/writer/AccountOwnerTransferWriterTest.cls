@IsTest(IsParallel=true testFor='ApexClass:AccountOwnerTransferWriter')
private class AccountOwnerTransferWriterTest {
    @IsTest
    static void writeOnAfterUpdateWithoutOpenOpportunities() {
        // Setup
        Id janeId = TriggerTypes.RandomIdGenerator.get(User.SObjectType);
        Id johnId = TriggerTypes.RandomIdGenerator.get(User.SObjectType);
        User jane = (User) JSON.deserialize('{"attributes":{"type":"User"},"Id":"' + janeId + '","Name":"Jane Smith"}', User.class);
        User john = (User) JSON.deserialize('{"attributes":{"type":"User"},"Id":"' + johnId + '","Name":"John Doe"}', User.class);
        Account newAcme = new Account(Name = 'Acme', OwnerId = jane.Id);
        Account oldAcme = new Account(Name = 'Acme', OwnerId = john.Id);

        TriggerOrchestrator.mock().afterUpdateFor(AccountOwnerTransferWriter.class).with(newAcme, oldAcme).withParent(Account.OwnerId, new List<User>{ jane, john });

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountOwnerTransferWriter());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            0,
            TriggerOrchestrator.mock().retrieveResultsFor(AccountOwnerTransferWriter.class).updatesOf(Opportunity.SObjectType).records().size(),
            'No opportunity should be updated.'
        );
    }

    @IsTest
    static void writeOnAfterUpdateWithUnchangedOwner() {
        // Setup
        Id janeId = TriggerTypes.RandomIdGenerator.get(User.SObjectType);
        User jane = (User) JSON.deserialize('{"attributes":{"type":"User"},"Id":"' + janeId + '","Name":"Jane Smith"}', User.class);
        Account newAcme = new Account(Name = 'Acme Corp', OwnerId = jane.Id);
        Account oldAcme = new Account(Name = 'Acme', OwnerId = jane.Id);

        TriggerOrchestrator.mock().afterUpdateFor(AccountOwnerTransferWriter.class).with(newAcme, oldAcme).withParent(Account.OwnerId, jane);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountOwnerTransferWriter());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            0,
            TriggerOrchestrator.mock().retrieveResultsFor(AccountOwnerTransferWriter.class).updatesOf(Opportunity.SObjectType).records().size(),
            'No opportunity should be updated.'
        );
    }

    @IsTest
    static void bypassOnAfterUpdateWhenBypassed() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', OwnerId = TriggerTypes.RandomIdGenerator.get(User.SObjectType));
        Account oldAcme = new Account(Name = 'Acme', OwnerId = TriggerTypes.RandomIdGenerator.get(User.SObjectType));

        AccountOwnerTransferWriter.isBypassed = true;

        TriggerOrchestrator.mock().afterUpdateFor(AccountOwnerTransferWriter.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountOwnerTransferWriter());
        Integer queryCount = Limits.getQueries();
        Test.stopTest();

        // Verify
        Assert.areEqual(0, queryCount, 'The bypassed handler should not query.');
    }
}
