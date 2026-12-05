@IsTest(IsParallel=true testFor='ApexClass:ContactTitleDepartmentPopulator')
private class ContactTitleDepartmentPopulatorTest {
    @IsTest
    static void populateOnBeforeUpdateWithKnownTitle() {
        // Setup
        Contact newDoe = new Contact(LastName = 'Doe', Title = 'CFO');
        Contact oldDoe = new Contact(LastName = 'Doe', Title = 'Analyst');

        TriggerOrchestrator.mock().beforeUpdateFor(ContactTitleDepartmentPopulator.class).with(newDoe, oldDoe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactTitleDepartmentPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Finance', newDoe.Department, 'The department should follow the title.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithPaddedTitle() {
        // Setup
        Contact newDoe = new Contact(LastName = 'Doe', Title = '  Office Manager  ');
        Contact oldDoe = new Contact(LastName = 'Doe', Title = 'Analyst');

        TriggerOrchestrator.mock().beforeUpdateFor(ContactTitleDepartmentPopulator.class).with(newDoe, oldDoe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactTitleDepartmentPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Administration', newDoe.Department, 'The padded title should be matched.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithUnknownTitle() {
        // Setup
        Contact newDoe = new Contact(LastName = 'Doe', Title = 'Engineer', Department = 'R&D');
        Contact oldDoe = new Contact(LastName = 'Doe', Title = 'Analyst', Department = 'R&D');

        TriggerOrchestrator.mock().beforeUpdateFor(ContactTitleDepartmentPopulator.class).with(newDoe, oldDoe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactTitleDepartmentPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('R&D', newDoe.Department, 'The department should be kept for an unknown title.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithUnchangedTitle() {
        // Setup
        Contact newDoe = new Contact(LastName = 'Doe', Title = 'CFO', Department = 'Accounting');
        Contact oldDoe = new Contact(LastName = 'Doe', Title = 'CFO', Department = 'Treasury');

        TriggerOrchestrator.mock().beforeUpdateFor(ContactTitleDepartmentPopulator.class).with(newDoe, oldDoe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactTitleDepartmentPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Accounting', newDoe.Department, 'The department should be kept for an unchanged title.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithClearedTitle() {
        // Setup
        Contact newDoe = new Contact(LastName = 'Doe', Department = 'Finance');
        Contact oldDoe = new Contact(LastName = 'Doe', Title = 'CFO', Department = 'Finance');

        TriggerOrchestrator.mock().beforeUpdateFor(ContactTitleDepartmentPopulator.class).with(newDoe, oldDoe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactTitleDepartmentPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Finance', newDoe.Department, 'The department should be kept for a cleared title.');
    }
}
