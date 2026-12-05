@IsTest(IsParallel=true testFor='ApexClass:ContactEmailRemovalValidator')
private class ContactEmailRemovalValidatorTest {
    @IsTest
    static void addErrorOnBeforeUpdateWithClearedEmail() {
        // Setup
        Contact newDoe = new Contact(LastName = 'Doe', HasOptedOutOfEmail = false);
        Contact oldDoe = new Contact(LastName = 'Doe', Email = 'jane.doe@acme.com', HasOptedOutOfEmail = false);

        TriggerOrchestrator.mock().beforeUpdateFor(ContactEmailRemovalValidator.class).with(newDoe, oldDoe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactEmailRemovalValidator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'Email cannot be cleared while the contact is still opted in. Tick Email Opt Out first, then remove the address.',
            newDoe.getErrors()[0].getMessage(),
            'The cleared email should be rejected.'
        );
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithClearedEmailAfterOptOut() {
        // Setup
        Contact newDoe = new Contact(LastName = 'Doe', HasOptedOutOfEmail = true);
        Contact oldDoe = new Contact(LastName = 'Doe', Email = 'jane.doe@acme.com', HasOptedOutOfEmail = true);

        TriggerOrchestrator.mock().beforeUpdateFor(ContactEmailRemovalValidator.class).with(newDoe, oldDoe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactEmailRemovalValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newDoe.hasErrors(), 'The cleared email of an opted-out contact should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithChangedEmail() {
        // Setup
        Contact newDoe = new Contact(LastName = 'Doe', Email = 'j.doe@acme.com', HasOptedOutOfEmail = false);
        Contact oldDoe = new Contact(LastName = 'Doe', Email = 'jane.doe@acme.com', HasOptedOutOfEmail = false);

        TriggerOrchestrator.mock().beforeUpdateFor(ContactEmailRemovalValidator.class).with(newDoe, oldDoe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactEmailRemovalValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newDoe.hasErrors(), 'The changed email should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithoutEmail() {
        // Setup
        Contact newDoe = new Contact(LastName = 'Doe', HasOptedOutOfEmail = false);
        Contact oldDoe = new Contact(LastName = 'Doe', HasOptedOutOfEmail = false);

        TriggerOrchestrator.mock().beforeUpdateFor(ContactEmailRemovalValidator.class).with(newDoe, oldDoe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactEmailRemovalValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newDoe.hasErrors(), 'The contact without an email should be accepted.');
    }
}
