@IsTest(IsParallel=true testFor='ApexClass:OpportunityClosingPopulator')
private class OpportunityClosingPopulatorTest {
    @IsTest
    static void populateOnBeforeUpdateWithWonOpportunity() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won');
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review');

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityClosingPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityClosingPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'Closed Won by ' + UserInfo.getName() + ' on ' + Date.today().format() + ' (previous stage: Negotiation/Review)',
            newRenewal.Description,
            'The closing note should be added.'
        );
    }

    @IsTest
    static void populateOnBeforeUpdateWithLostOpportunity() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Lost');
        Opportunity oldRenewal = new Opportunity(StageName = 'Proposal/Price Quote');

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityClosingPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityClosingPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'Closed Lost by ' + UserInfo.getName() + ' on ' + Date.today().format() + ' (previous stage: Proposal/Price Quote)',
            newRenewal.Description,
            'The closing note should be added.'
        );
    }

    @IsTest
    static void populateOnBeforeUpdateWithDescription() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', Description = 'Strategic account.');
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', Description = 'Strategic account.');

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityClosingPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityClosingPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'Strategic account.\nClosed Won by ' + UserInfo.getName() + ' on ' + Date.today().format() + ' (previous stage: Negotiation/Review)',
            newRenewal.Description,
            'The closing note should be appended to the description.'
        );
    }

    @IsTest
    static void populateOnBeforeUpdateWithNextStep() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', NextStep = 'Send the contract');
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', NextStep = 'Send the contract');

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityClosingPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityClosingPopulator());
        Test.stopTest();

        // Verify
        Assert.isNull(newRenewal.NextStep, 'The next step should be cleared.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithOpenStage() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Qualification', NextStep = 'Book a demo');
        Opportunity oldRenewal = new Opportunity(StageName = 'Prospecting', NextStep = 'Book a demo');

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityClosingPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityClosingPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Book a demo', newRenewal.NextStep, 'The next step should be kept.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithUnchangedStage() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', NextStep = 'Send the invoice');
        Opportunity oldRenewal = new Opportunity(StageName = 'Closed Won');

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityClosingPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityClosingPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Send the invoice', newRenewal.NextStep, 'The next step should be kept.');
    }

    @IsTest
    static void maxRunsPerRecordOnBeforeUpdateWithRepeatedUpdate() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won');
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review');

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityClosingPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityClosingPopulator());
        TriggerOrchestrator.runTestFor(new OpportunityClosingPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'Closed Won by ' + UserInfo.getName() + ' on ' + Date.today().format() + ' (previous stage: Negotiation/Review)',
            newRenewal.Description,
            'The closing note should be added once.'
        );
    }
}
