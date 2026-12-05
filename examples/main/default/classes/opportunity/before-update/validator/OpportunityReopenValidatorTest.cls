@IsTest(IsParallel=true testFor='ApexClass:OpportunityReopenValidator')
private class OpportunityReopenValidatorTest {
    @IsTest
    static void addErrorOnBeforeUpdateWithReopenedDeal() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Negotiation/Review');
        Opportunity oldRenewal = new Opportunity(StageName = 'Closed Won');

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityReopenValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityReopenValidator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'A Closed Won Opportunity cannot be moved back to Negotiation/Review. Raise a new Opportunity for the follow-up business.',
            newRenewal.getErrors()[0].getMessage(),
            'Reopening a won deal should be rejected.'
        );
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithWonDeal() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', Description = 'Signed by the CFO.');
        Opportunity oldRenewal = new Opportunity(StageName = 'Closed Won');

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityReopenValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityReopenValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newRenewal.hasErrors(), 'Editing a won deal should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithReopenedLostDeal() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Prospecting');
        Opportunity oldRenewal = new Opportunity(StageName = 'Closed Lost');

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityReopenValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityReopenValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newRenewal.hasErrors(), 'Reopening a lost deal should be accepted.');
    }

    @IsTest
    static void bypassOnBeforeUpdateWhenBypassed() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Negotiation/Review');
        Opportunity oldRenewal = new Opportunity(StageName = 'Closed Won');

        OpportunityReopenValidator.isBypassed = true;

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityReopenValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityReopenValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newRenewal.hasErrors(), 'Reopening a won deal should be accepted when bypassed.');
    }
}
