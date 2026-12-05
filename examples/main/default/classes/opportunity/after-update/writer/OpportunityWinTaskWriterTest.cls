@IsTest(IsParallel=true testFor='ApexClass:OpportunityWinTaskWriter')
private class OpportunityWinTaskWriterTest {
    @IsTest
    static void writeOnAfterUpdateWithWonOpportunity() {
        // Setup
        User jane = new User(Id = TriggerTypes.RandomIdGenerator.get(User.SObjectType));
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Opportunity newRenewal = new Opportunity(Name = 'Acme Renewal', StageName = 'Closed Won', AccountId = acme.Id, OwnerId = jane.Id);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review');

        TriggerOrchestrator.mock().afterUpdateFor(OpportunityWinTaskWriter.class).with(newRenewal, oldRenewal).withParent(Opportunity.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityWinTaskWriter());
        Test.stopTest();

        // Verify
        Task onboarding = (Task) TriggerOrchestrator.mock().retrieveResultsFor(OpportunityWinTaskWriter.class).insertsOf(Task.SObjectType).records()[0];

        Assert.areEqual(newRenewal.Id, onboarding.WhatId, 'The task should be linked to the opportunity.');
        Assert.areEqual(jane.Id, onboarding.OwnerId, 'The task should be owned by the opportunity owner.');
        Assert.areEqual('Onboarding kick-off: Acme', onboarding.Subject, 'The subject should name the account.');
        Assert.areEqual(
            'Won on ' + Date.today().format() + '. Agree the implementation plan with the customer.',
            onboarding.Description,
            'The description should give the win date.'
        );
        Assert.areEqual(Date.today().addDays(7), onboarding.ActivityDate, 'The task should be due in seven days.');
        Assert.areEqual('High', onboarding.Priority, 'The priority should be High.');
        Assert.areEqual('Not Started', onboarding.Status, 'The status should be Not Started.');
    }

    @IsTest
    static void writeOnAfterUpdateWithoutAccount() {
        // Setup
        Opportunity newRenewal = new Opportunity(Name = 'Acme Renewal', StageName = 'Closed Won');
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review');

        TriggerOrchestrator.mock().afterUpdateFor(OpportunityWinTaskWriter.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityWinTaskWriter());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'Onboarding kick-off: Acme Renewal',
            TriggerOrchestrator.mock().retrieveResultsFor(OpportunityWinTaskWriter.class).insertsOf(Task.SObjectType).records()[0].get(Task.Subject),
            'The subject should fall back to the opportunity name.'
        );
    }

    @IsTest
    static void writeOnAfterUpdateWithAlreadyWonOpportunity() {
        // Setup
        Opportunity newRenewal = new Opportunity(Name = 'Acme Renewal', StageName = 'Closed Won');
        Opportunity oldRenewal = new Opportunity(StageName = 'Closed Won');

        TriggerOrchestrator.mock().afterUpdateFor(OpportunityWinTaskWriter.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityWinTaskWriter());
        Test.stopTest();

        // Verify
        Assert.isTrue(TriggerOrchestrator.mock().retrieveResultsFor(OpportunityWinTaskWriter.class).insertsOf(Task.SObjectType).records().isEmpty(), 'No task should be created.');
    }

    @IsTest
    static void writeOnAfterUpdateWithOpenOpportunity() {
        // Setup
        Opportunity newRenewal = new Opportunity(Name = 'Acme Renewal', StageName = 'Negotiation/Review');
        Opportunity oldRenewal = new Opportunity(StageName = 'Proposal/Price Quote');

        TriggerOrchestrator.mock().afterUpdateFor(OpportunityWinTaskWriter.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityWinTaskWriter());
        Test.stopTest();

        // Verify
        Assert.isTrue(TriggerOrchestrator.mock().retrieveResultsFor(OpportunityWinTaskWriter.class).insertsOf(Task.SObjectType).records().isEmpty(), 'No task should be created.');
    }

    @IsTest
    static void writeOnAfterUpdateWithFailingTaskInsert() {
        // Setup
        Opportunity newRenewal = new Opportunity(Name = 'Acme Renewal', StageName = 'Closed Won');
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review');

        DML.mock('triggerUow').exceptionOnInserts();

        TriggerOrchestrator.mock().afterUpdateFor(OpportunityWinTaskWriter.class).with(newRenewal, oldRenewal);

        Exception expectedException = null;

        // Test
        Test.startTest();
        try {
            TriggerOrchestrator.runTestFor(new OpportunityWinTaskWriter());
        } catch (Exception e) {
            expectedException = e;
        }
        Test.stopTest();

        // Verify
        Assert.isNull(expectedException, 'A failed task insert should not block the update.');
    }
}
