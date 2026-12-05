@IsTest(IsParallel=true testFor='ApexClass:AccountRatingRefreshPopulator')
private class AccountRatingRefreshPopulatorTest {
    @IsTest
    static void populateOnBeforeUpdateWithFiveMillionRevenue() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', AnnualRevenue = 5000000, Rating = 'Cold');
        Account oldAcme = new Account(Name = 'Acme', AnnualRevenue = 100000, Rating = 'Cold');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountRatingRefreshPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountRatingRefreshPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Hot', newAcme.Rating, 'The rating should follow the annual revenue.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithHalfMillionRevenue() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', AnnualRevenue = 500000, Rating = 'Cold');
        Account oldAcme = new Account(Name = 'Acme', AnnualRevenue = 100000, Rating = 'Cold');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountRatingRefreshPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountRatingRefreshPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Warm', newAcme.Rating, 'The rating should follow the annual revenue.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithRevenueBelowHalfMillion() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', AnnualRevenue = 499999, Rating = 'Hot');
        Account oldAcme = new Account(Name = 'Acme', AnnualRevenue = 6000000, Rating = 'Hot');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountRatingRefreshPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountRatingRefreshPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Cold', newAcme.Rating, 'The rating should follow the annual revenue.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithUnchangedRevenue() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', AnnualRevenue = 6000000, Rating = 'Cold');
        Account oldAcme = new Account(Name = 'Acme', AnnualRevenue = 6000000, Rating = 'Hot');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountRatingRefreshPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountRatingRefreshPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Cold', newAcme.Rating, 'The rating should be kept.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithClearedRevenue() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', Rating = 'Hot');
        Account oldAcme = new Account(Name = 'Acme', AnnualRevenue = 6000000, Rating = 'Hot');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountRatingRefreshPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountRatingRefreshPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Hot', newAcme.Rating, 'The rating should be kept.');
    }
}
