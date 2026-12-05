@IsTest(IsParallel=true testFor='ApexClass:AccountShippingAddressPopulator')
private class AccountShippingAddressPopulatorTest {
    @IsTest
    static void populateOnBeforeInsertWithBillingAddress() {
        // Setup
        Account acme = new Account(
            Name = 'Acme',
            BillingStreet = '1 Market St',
            BillingCity = 'San Francisco',
            BillingState = 'CA',
            BillingPostalCode = '94105',
            BillingCountry = 'United States'
        );

        TriggerOrchestrator.mock().beforeInsertFor(AccountShippingAddressPopulator.class).with(acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountShippingAddressPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('1 Market St', acme.ShippingStreet, 'The shipping street should be copied from the billing street.');
        Assert.areEqual('San Francisco', acme.ShippingCity, 'The shipping city should be copied from the billing city.');
        Assert.areEqual('CA', acme.ShippingState, 'The shipping state should be copied from the billing state.');
        Assert.areEqual('94105', acme.ShippingPostalCode, 'The shipping postal code should be copied from the billing postal code.');
        Assert.areEqual('United States', acme.ShippingCountry, 'The shipping country should be copied from the billing country.');
    }

    @IsTest
    static void populateOnBeforeInsertWithShippingStreet() {
        // Setup
        Account acme = new Account(Name = 'Acme', BillingStreet = '1 Market St', BillingCity = 'San Francisco', BillingCountry = 'United States', ShippingStreet = '5 Dock Rd');

        TriggerOrchestrator.mock().beforeInsertFor(AccountShippingAddressPopulator.class).with(acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountShippingAddressPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('5 Dock Rd', acme.ShippingStreet, 'The shipping street should be kept.');
    }

    @IsTest
    static void populateOnBeforeInsertWithShippingCity() {
        // Setup
        Account acme = new Account(Name = 'Acme', BillingStreet = '1 Market St', BillingCity = 'San Francisco', BillingCountry = 'United States', ShippingCity = 'Oakland');

        TriggerOrchestrator.mock().beforeInsertFor(AccountShippingAddressPopulator.class).with(acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountShippingAddressPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Oakland', acme.ShippingCity, 'The shipping city should be kept.');
    }

    @IsTest
    static void populateOnBeforeInsertWithShippingCountry() {
        // Setup
        Account acme = new Account(Name = 'Acme', BillingStreet = '1 Market St', BillingCity = 'San Francisco', BillingCountry = 'United States', ShippingCountry = 'Canada');

        TriggerOrchestrator.mock().beforeInsertFor(AccountShippingAddressPopulator.class).with(acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountShippingAddressPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Canada', acme.ShippingCountry, 'The shipping country should be kept.');
    }

    @IsTest
    static void populateOnBeforeInsertWithoutBillingCountry() {
        // Setup
        Account acme = new Account(Name = 'Acme', BillingStreet = '1 Market St', BillingCity = 'San Francisco');

        TriggerOrchestrator.mock().beforeInsertFor(AccountShippingAddressPopulator.class).with(acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountShippingAddressPopulator());
        Test.stopTest();

        // Verify
        Assert.isNull(acme.ShippingStreet, 'The shipping address should stay blank.');
    }

    @IsTest
    static void bypassOnBeforeInsertWhenBypassed() {
        // Setup
        Account acme = new Account(Name = 'Acme', BillingStreet = '1 Market St', BillingCity = 'San Francisco', BillingCountry = 'United States');

        AccountShippingAddressPopulator.isBypassed = true;

        TriggerOrchestrator.mock().beforeInsertFor(AccountShippingAddressPopulator.class).with(acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountShippingAddressPopulator());
        Test.stopTest();

        // Verify
        Assert.isNull(acme.ShippingStreet, 'The bypassed handler should not copy the address.');
    }
}
