@IsTest(IsParallel=true testFor='ApexClass:OpportunityAccountMoveValidator')
private class OpportunityAccountMoveValidatorTest {
    @IsTest
    static void addErrorOnBeforeUpdateWithMovedWonOpportunity() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Account globex = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Globex');
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', AccountId = globex.Id);
        Opportunity oldRenewal = new Opportunity(StageName = 'Closed Won', AccountId = acme.Id);

        TriggerOrchestrator.mock()
            .beforeUpdateFor(OpportunityAccountMoveValidator.class)
            .with(newRenewal, oldRenewal)
            .withParent(Opportunity.AccountId, new List<Account>{ acme, globex });

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityAccountMoveValidator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'This Opportunity is Closed Won and stays with Acme. It cannot be moved to Globex.',
            newRenewal.getErrors()[0].getMessage(),
            'Moving a won opportunity should be rejected.'
        );
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithMovedClosingOpportunity() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Account globex = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Globex');
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', AccountId = globex.Id);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', AccountId = acme.Id);

        TriggerOrchestrator.mock()
            .beforeUpdateFor(OpportunityAccountMoveValidator.class)
            .with(newRenewal, oldRenewal)
            .withParent(Opportunity.AccountId, new List<Account>{ acme, globex });

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityAccountMoveValidator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'This Opportunity is Closed Won and stays with Acme. It cannot be moved to Globex.',
            newRenewal.getErrors()[0].getMessage(),
            'Moving an opportunity while winning it should be rejected.'
        );
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithRemovedAccount() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won');
        Opportunity oldRenewal = new Opportunity(StageName = 'Closed Won', AccountId = acme.Id);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityAccountMoveValidator.class).with(newRenewal, oldRenewal).withParent(Opportunity.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityAccountMoveValidator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'This Opportunity is Closed Won and stays with Acme. It cannot be moved to another Account.',
            newRenewal.getErrors()[0].getMessage(),
            'Removing the account of a won opportunity should be rejected.'
        );
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithMissingAccounts() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', AccountId = TriggerTypes.RandomIdGenerator.get(Account.SObjectType));
        Opportunity oldRenewal = new Opportunity(StageName = 'Closed Won', AccountId = TriggerTypes.RandomIdGenerator.get(Account.SObjectType));

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityAccountMoveValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityAccountMoveValidator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'This Opportunity is Closed Won and stays with its original Account. It cannot be moved to another Account.',
            newRenewal.getErrors()[0].getMessage(),
            'Moving a won opportunity between missing accounts should be rejected.'
        );
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithMovedOpenOpportunity() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Account globex = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Globex');
        Opportunity newRenewal = new Opportunity(StageName = 'Negotiation/Review', AccountId = globex.Id);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', AccountId = acme.Id);

        TriggerOrchestrator.mock()
            .beforeUpdateFor(OpportunityAccountMoveValidator.class)
            .with(newRenewal, oldRenewal)
            .withParent(Opportunity.AccountId, new List<Account>{ acme, globex });

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityAccountMoveValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newRenewal.hasErrors(), 'Moving an open opportunity should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithUnmovedWonOpportunity() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', AccountId = acme.Id);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', AccountId = acme.Id);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityAccountMoveValidator.class).with(newRenewal, oldRenewal).withParent(Opportunity.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityAccountMoveValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newRenewal.hasErrors(), 'Winning an opportunity on the same account should be accepted.');
    }
}
