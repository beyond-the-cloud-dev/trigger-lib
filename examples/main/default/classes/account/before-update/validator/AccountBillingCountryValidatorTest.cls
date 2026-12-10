@IsTest(IsParallel=true testFor='ApexClass:AccountBillingCountryValidator')
private class AccountBillingCountryValidatorTest {
    @IsTest
    static void addErrorOnBeforeUpdateWithClearedBillingCountry() {
        // Setup
        Account newAcme = new Account(Name = 'Acme');
        Account oldAcme = new Account(Name = 'Acme', BillingCountry = 'Poland');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountBillingCountryValidator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountBillingCountryValidator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'Billing Country cannot be cleared. It is currently Poland; replace it with another country instead.',
            newAcme.getErrors()[0].getMessage(),
            'The error message should match the expected one.'
        );
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithChangedBillingCountry() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', BillingCountry = 'Germany');
        Account oldAcme = new Account(Name = 'Acme', BillingCountry = 'Poland');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountBillingCountryValidator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountBillingCountryValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newAcme.hasErrors(), 'The new country should be accepted.');
    }
}
