@IsTest(IsParallel=true testFor='ApexClass:AccountDemotionValidator')
private class AccountDemotionValidatorTest {
    @IsTest
    static void addErrorOnBeforeUpdateWithCustomerChangedToProspect() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', Type = 'Prospect');
        Account oldAcme = new Account(Name = 'Acme', Type = 'Customer - Direct');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountDemotionValidator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountDemotionValidator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'This account is already Customer - Direct and cannot be moved back to Prospect. Close it as Lost instead.',
            newAcme.getErrors()[0].getMessage(),
            'The error message should match the expected one.'
        );
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithOtherTypeChangedToProspect() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', Type = 'Prospect');
        Account oldAcme = new Account(Name = 'Acme', Type = 'Other');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountDemotionValidator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountDemotionValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newAcme.hasErrors(), 'The non-customer should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithBlankTypeChangedToProspect() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', Type = 'Prospect');
        Account oldAcme = new Account(Name = 'Acme');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountDemotionValidator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountDemotionValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newAcme.hasErrors(), 'The account without a type should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithCustomerChangedToOtherType() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', Type = 'Other');
        Account oldAcme = new Account(Name = 'Acme', Type = 'Customer - Direct');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountDemotionValidator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountDemotionValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newAcme.hasErrors(), 'The customer should be allowed to change to another type.');
    }
}
