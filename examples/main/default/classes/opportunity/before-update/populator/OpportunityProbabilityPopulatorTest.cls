@IsTest(IsParallel=true testFor='ApexClass:OpportunityProbabilityPopulator')
private class OpportunityProbabilityPopulatorTest {
    @IsTest
    static void populateOnBeforeUpdateWithStageChange() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Proposal/Price Quote', Probability = 10);
        Opportunity oldRenewal = new Opportunity(StageName = 'Prospecting', Probability = 10);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityProbabilityPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityProbabilityPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(75, newRenewal.Probability, 'The probability should follow the stage.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithLostOpportunity() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Lost', Probability = 90);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', Probability = 90);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityProbabilityPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityProbabilityPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(0, newRenewal.Probability, 'The probability should drop to zero.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithUnchangedStage() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Negotiation/Review', Probability = 85);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', Probability = 90);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityProbabilityPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityProbabilityPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(85, newRenewal.Probability, 'The probability should be kept.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithUnknownStage() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Contract Signed', Probability = 95);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', Probability = 90);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityProbabilityPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityProbabilityPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(95, newRenewal.Probability, 'The probability should be kept.');
    }
}
