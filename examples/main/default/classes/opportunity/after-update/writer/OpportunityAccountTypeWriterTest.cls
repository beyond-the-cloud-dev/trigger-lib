@IsTest(IsParallel=true testFor='ApexClass:OpportunityAccountTypeWriter')
private class OpportunityAccountTypeWriterTest {
    @IsTest
    static void writeOnAfterUpdateWithWonOpportunity() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Type = 'Prospect');
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', AccountId = acme.Id);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review');

        TriggerOrchestrator.mock().afterUpdateFor(OpportunityAccountTypeWriter.class).with(newRenewal, oldRenewal).withParent(Opportunity.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityAccountTypeWriter());
        Test.stopTest();

        // Verify
        Account updated = (Account) TriggerOrchestrator.mock().retrieveResultsFor(OpportunityAccountTypeWriter.class).updatesOf(Account.SObjectType).records()[0];

        Assert.areEqual(acme.Id, updated.Id, 'The opportunity account should be updated.');
        Assert.areEqual('Customer - Direct', updated.Type, 'The account should become a direct customer.');
    }

    @IsTest
    static void writeOnAfterUpdateWithDirectCustomerAccount() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Type = 'Customer - Direct');
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', AccountId = acme.Id);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review');

        TriggerOrchestrator.mock().afterUpdateFor(OpportunityAccountTypeWriter.class).with(newRenewal, oldRenewal).withParent(Opportunity.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityAccountTypeWriter());
        Test.stopTest();

        // Verify
        Assert.isTrue(
            TriggerOrchestrator.mock().retrieveResultsFor(OpportunityAccountTypeWriter.class).updatesOf(Account.SObjectType).records().isEmpty(),
            'The account should not be updated.'
        );
    }

    @IsTest
    static void writeOnAfterUpdateWithoutAccount() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won');
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review');

        TriggerOrchestrator.mock().afterUpdateFor(OpportunityAccountTypeWriter.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityAccountTypeWriter());
        Test.stopTest();

        // Verify
        Assert.isTrue(
            TriggerOrchestrator.mock().retrieveResultsFor(OpportunityAccountTypeWriter.class).updatesOf(Account.SObjectType).records().isEmpty(),
            'No account should be updated.'
        );
    }

    @IsTest
    static void writeOnAfterUpdateWithAlreadyWonOpportunity() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Type = 'Prospect');
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', AccountId = acme.Id);
        Opportunity oldRenewal = new Opportunity(StageName = 'Closed Won');

        TriggerOrchestrator.mock().afterUpdateFor(OpportunityAccountTypeWriter.class).with(newRenewal, oldRenewal).withParent(Opportunity.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityAccountTypeWriter());
        Test.stopTest();

        // Verify
        Assert.isTrue(
            TriggerOrchestrator.mock().retrieveResultsFor(OpportunityAccountTypeWriter.class).updatesOf(Account.SObjectType).records().isEmpty(),
            'The account should not be updated.'
        );
    }

    @IsTest
    static void writeOnAfterUpdateWithOpenOpportunity() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Type = 'Prospect');
        Opportunity newRenewal = new Opportunity(StageName = 'Negotiation/Review', AccountId = acme.Id);
        Opportunity oldRenewal = new Opportunity(StageName = 'Proposal/Price Quote');

        TriggerOrchestrator.mock().afterUpdateFor(OpportunityAccountTypeWriter.class).with(newRenewal, oldRenewal).withParent(Opportunity.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityAccountTypeWriter());
        Test.stopTest();

        // Verify
        Assert.isTrue(
            TriggerOrchestrator.mock().retrieveResultsFor(OpportunityAccountTypeWriter.class).updatesOf(Account.SObjectType).records().isEmpty(),
            'The account should not be updated.'
        );
    }

    @IsTest
    static void maxRunsPerRecordOnAfterUpdateWithRepeatedUpdate() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Type = 'Prospect');
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', AccountId = acme.Id);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review');

        TriggerOrchestrator.mock().afterUpdateFor(OpportunityAccountTypeWriter.class).with(newRenewal, oldRenewal).withParent(Opportunity.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityAccountTypeWriter());
        TriggerOrchestrator.runTestFor(new OpportunityAccountTypeWriter());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            1,
            TriggerOrchestrator.mock().retrieveResultsFor(OpportunityAccountTypeWriter.class).updatesOf(Account.SObjectType).records().size(),
            'The account should be updated once.'
        );
    }
}
