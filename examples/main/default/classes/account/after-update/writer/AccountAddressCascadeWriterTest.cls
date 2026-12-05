@IsTest(IsParallel=true testFor='ApexClass:AccountAddressCascadeWriter')
private class AccountAddressCascadeWriterTest {
    @IsTest
    static void writeOnAfterUpdateWithoutContacts() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', BillingStreet = '200 Harbor Blvd', BillingCity = 'Oakland', BillingPostalCode = '94607', BillingCountry = 'United States');
        Account oldAcme = new Account(Name = 'Acme', BillingStreet = '1 Market St', BillingCity = 'San Francisco', BillingPostalCode = '94105', BillingCountry = 'United States');

        TriggerOrchestrator.mock().afterUpdateFor(AccountAddressCascadeWriter.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountAddressCascadeWriter());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            0,
            TriggerOrchestrator.mock().retrieveResultsFor(AccountAddressCascadeWriter.class).updatesOf(Contact.SObjectType).records().size(),
            'No contact should be updated.'
        );
    }

    @IsTest
    static void writeOnAfterUpdateWithUnchangedBillingAddress() {
        // Setup
        Account newAcme = new Account(
            Name = 'Acme Corp',
            BillingStreet = '1 Market St',
            BillingCity = 'San Francisco',
            BillingPostalCode = '94105',
            BillingCountry = 'United States'
        );
        Account oldAcme = new Account(Name = 'Acme', BillingStreet = '1 Market St', BillingCity = 'San Francisco', BillingPostalCode = '94105', BillingCountry = 'United States');

        TriggerOrchestrator.mock().afterUpdateFor(AccountAddressCascadeWriter.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountAddressCascadeWriter());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            0,
            TriggerOrchestrator.mock().retrieveResultsFor(AccountAddressCascadeWriter.class).updatesOf(Contact.SObjectType).records().size(),
            'No contact should be updated.'
        );
    }
}
