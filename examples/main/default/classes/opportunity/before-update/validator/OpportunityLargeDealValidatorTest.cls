@IsTest(IsParallel=true testFor='ApexClass:OpportunityLargeDealValidator')
private class OpportunityLargeDealValidatorTest {
    @IsTest
    static void addErrorOnBeforeUpdateWithoutNextStep() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Negotiation/Review', Amount = 150000);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', Amount = 150000);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityLargeDealValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityLargeDealValidator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'Open Opportunities above 100,000 must have a Next Step. Document the agreed action with the customer.',
            newRenewal.getErrors()[0].getMessage(),
            'A large deal without a next step should be rejected.'
        );
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithNextStep() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Negotiation/Review', Amount = 150000, NextStep = 'Send the contract');
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', Amount = 150000);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityLargeDealValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityLargeDealValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newRenewal.hasErrors(), 'A large deal with a next step should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithAmountAtThreshold() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Negotiation/Review', Amount = 100000);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', Amount = 100000);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityLargeDealValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityLargeDealValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newRenewal.hasErrors(), 'A deal of exactly 100,000 should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithWonOpportunity() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', Amount = 150000);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', Amount = 150000);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityLargeDealValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityLargeDealValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newRenewal.hasErrors(), 'A won large deal should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithLostOpportunity() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Lost', Amount = 150000);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', Amount = 150000);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityLargeDealValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityLargeDealValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newRenewal.hasErrors(), 'A lost large deal should be accepted.');
    }
}
