@IsTest(IsParallel=true testFor='ApexClass:OpportunityWinAmountValidator')
private class OpportunityWinAmountValidatorTest {
    @IsTest
    static void addErrorOnBeforeUpdateWithoutAmount() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won');
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review');

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityWinAmountValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityWinAmountValidator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'Set a positive Amount before moving this Opportunity to Closed Won.',
            newRenewal.getErrors()[0].getMessage(),
            'Winning a deal without an amount should be rejected.'
        );
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithZeroAmount() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', Amount = 0);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', Amount = 0);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityWinAmountValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityWinAmountValidator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'Set a positive Amount before moving this Opportunity to Closed Won.',
            newRenewal.getErrors()[0].getMessage(),
            'Winning a deal with a zero amount should be rejected.'
        );
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithPositiveAmount() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won', Amount = 0.01);
        Opportunity oldRenewal = new Opportunity(StageName = 'Negotiation/Review', Amount = 0.01);

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityWinAmountValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityWinAmountValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newRenewal.hasErrors(), 'Winning a deal with a positive amount should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithAlreadyWonDeal() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Closed Won');
        Opportunity oldRenewal = new Opportunity(StageName = 'Closed Won');

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityWinAmountValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityWinAmountValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newRenewal.hasErrors(), 'Editing an already won deal should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithOpenDeal() {
        // Setup
        Opportunity newRenewal = new Opportunity(StageName = 'Qualification');
        Opportunity oldRenewal = new Opportunity(StageName = 'Prospecting');

        TriggerOrchestrator.mock().beforeUpdateFor(OpportunityWinAmountValidator.class).with(newRenewal, oldRenewal);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new OpportunityWinAmountValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newRenewal.hasErrors(), 'Moving an open deal without an amount should be accepted.');
    }
}
