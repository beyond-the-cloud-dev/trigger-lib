@IsTest(IsParallel=true testFor='ApexClass:OpportunityForecastPopulator')
private class OpportunityForecastPopulatorTest {
    @IsTest
    static void populateOnBeforeUpdateWithSmallAmount() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Prospecting', Amount = 4999, ForecastCategoryName = 'Pipeline');
        Opportunity oldRenewal = new Opportunity(StageName = 'Prospecting', Amount = 10000);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityForecastPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityForecastPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Omitted', newRenewal.ForecastCategoryName, 'The forecast category should be omitted.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithStageChange() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Qualification', Amount = 1000, ForecastCategoryName = 'Pipeline');
        Opportunity oldRenewal = new Opportunity(StageName = 'Prospecting', Amount = 1000);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityForecastPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityForecastPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Omitted', newRenewal.ForecastCategoryName, 'The forecast category should be omitted.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithAmountAtThreshold() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Prospecting', Amount = 5000, ForecastCategoryName = 'Pipeline');
        Opportunity oldRenewal = new Opportunity(StageName = 'Prospecting', Amount = 10000);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityForecastPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityForecastPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Pipeline', newRenewal.ForecastCategoryName, 'The forecast category should be kept.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithWonOpportunity() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', Amount = 1000, ForecastCategoryName = 'Closed');
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', Amount = 1000);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityForecastPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityForecastPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Closed', newRenewal.ForecastCategoryName, 'The forecast category should be kept.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithUnchangedAmountAndStage() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Prospecting', Amount = 1000, ForecastCategoryName = 'Pipeline');
        Opportunity oldRenewal = new Opportunity(StageName = 'Prospecting', Amount = 1000);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityForecastPopulator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityForecastPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Pipeline', newRenewal.ForecastCategoryName, 'The forecast category should be kept.');
    }
}
