@IsTest(IsParallel=true testFor='ApexClass:AccountShippingSyncPopulator')
private class AccountShippingSyncPopulatorTest {
    @IsTest
    static void populateOnBeforeUpdateWithShippingMatchingBilling() {
        // Setup
        Account newAcme = new Account(
            Name = 'Acme',
            BillingStreet = '200 Harbor Blvd',
            BillingCity = 'Oakland',
            BillingState = 'CA',
            BillingPostalCode = '94607',
            BillingCountry = 'United States',
            ShippingStreet = '1 Market St',
            ShippingCity = 'San Francisco',
            ShippingState = 'CA',
            ShippingPostalCode = '94105',
            ShippingCountry = 'United States'
        );
        Account oldAcme = new Account(
            Name = 'Acme',
            BillingStreet = '1 Market St',
            BillingCity = 'San Francisco',
            BillingState = 'CA',
            BillingPostalCode = '94105',
            BillingCountry = 'United States',
            ShippingStreet = '1 Market St',
            ShippingCity = 'San Francisco',
            ShippingState = 'CA',
            ShippingPostalCode = '94105',
            ShippingCountry = 'United States'
        );

        TriggerOrchestrator.mock().beforeUpdateFor(AccountShippingSyncPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountShippingSyncPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('200 Harbor Blvd', newAcme.ShippingStreet, 'The shipping street should follow the billing street.');
        Assert.areEqual('Oakland', newAcme.ShippingCity, 'The shipping city should follow the billing city.');
        Assert.areEqual('CA', newAcme.ShippingState, 'The shipping state should follow the billing state.');
        Assert.areEqual('94607', newAcme.ShippingPostalCode, 'The shipping postal code should follow the billing postal code.');
        Assert.areEqual('United States', newAcme.ShippingCountry, 'The shipping country should follow the billing country.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithBlankShipping() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', BillingStreet = '200 Harbor Blvd', BillingCity = 'Oakland', BillingCountry = 'United States');
        Account oldAcme = new Account(Name = 'Acme', BillingStreet = '1 Market St', BillingCity = 'San Francisco', BillingCountry = 'United States');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountShippingSyncPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountShippingSyncPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Oakland', newAcme.ShippingCity, 'The shipping address should follow the billing address.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithShippingDifferentFromBilling() {
        // Setup
        Account newAcme = new Account(
            Name = 'Acme',
            BillingStreet = '200 Harbor Blvd',
            BillingCity = 'Oakland',
            BillingCountry = 'United States',
            ShippingStreet = '5 Dock Rd',
            ShippingCity = 'Richmond',
            ShippingCountry = 'United States'
        );
        Account oldAcme = new Account(
            Name = 'Acme',
            BillingStreet = '1 Market St',
            BillingCity = 'San Francisco',
            BillingCountry = 'United States',
            ShippingStreet = '5 Dock Rd',
            ShippingCity = 'Richmond',
            ShippingCountry = 'United States'
        );

        TriggerOrchestrator.mock().beforeUpdateFor(AccountShippingSyncPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountShippingSyncPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('5 Dock Rd', newAcme.ShippingStreet, 'The separate shipping address should be kept.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithUnchangedBilling() {
        // Setup
        Account newAcme = new Account(Name = 'Acme Corp', BillingStreet = '1 Market St', BillingCity = 'San Francisco', BillingCountry = 'United States');
        Account oldAcme = new Account(Name = 'Acme', BillingStreet = '1 Market St', BillingCity = 'San Francisco', BillingCountry = 'United States');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountShippingSyncPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountShippingSyncPopulator());
        Test.stopTest();

        // Verify
        Assert.isNull(newAcme.ShippingStreet, 'The shipping address should stay blank.');
    }
}
