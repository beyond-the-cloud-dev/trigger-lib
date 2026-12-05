@IsTest(IsParallel=true testFor='ApexClass:ContactDoNotCallValidator')
private class ContactDoNotCallValidatorTest {
    @IsTest
    static void addErrorOnBeforeUpdateWithDoNotCallWithoutDescription() {
        // Setup
        Contact newDoe = new Contact(LastName = 'Doe', DoNotCall = true);
        Contact oldDoe = new Contact(LastName = 'Doe', DoNotCall = false);

        TriggerOrchestrator.mock().beforeUpdateFor(ContactDoNotCallValidator.class).with(newDoe, oldDoe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactDoNotCallValidator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'Record who asked for Do Not Call, and when, in Description before ticking it.',
            newDoe.getErrors()[0].getMessage(),
            'The unexplained Do Not Call should be rejected.'
        );
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithDoNotCallAndDescription() {
        // Setup
        Contact newDoe = new Contact(LastName = 'Doe', DoNotCall = true, Description = 'Asked by phone on 2026-09-24.');
        Contact oldDoe = new Contact(LastName = 'Doe', DoNotCall = false);

        TriggerOrchestrator.mock().beforeUpdateFor(ContactDoNotCallValidator.class).with(newDoe, oldDoe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactDoNotCallValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newDoe.hasErrors(), 'The explained Do Not Call should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithDoNotCallAlreadyTicked() {
        // Setup
        Contact newDoe = new Contact(LastName = 'Doe', DoNotCall = true);
        Contact oldDoe = new Contact(LastName = 'Doe', DoNotCall = true);

        TriggerOrchestrator.mock().beforeUpdateFor(ContactDoNotCallValidator.class).with(newDoe, oldDoe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactDoNotCallValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newDoe.hasErrors(), 'The earlier Do Not Call should be accepted.');
    }
}
