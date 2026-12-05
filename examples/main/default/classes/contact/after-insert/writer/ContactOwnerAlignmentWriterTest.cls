@IsTest(IsParallel=true testFor='ApexClass:ContactOwnerAlignmentWriter')
private class ContactOwnerAlignmentWriterTest {
    @IsTest
    static void writeOnAfterInsertWithActiveAccountOwner() {
        // Setup
        User jane = new User(Id = TriggerTypes.RandomIdGenerator.get(User.SObjectType), IsActive = true);
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), OwnerId = jane.Id, Owner = jane);
        Contact doe = new Contact(LastName = 'Doe', AccountId = acme.Id);

        TriggerOrchestrator.mock().afterInsertFor(ContactOwnerAlignmentWriter.class).with(doe).withParent(Contact.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactOwnerAlignmentWriter());
        Test.stopTest();

        // Verify
        Contact updated = (Contact) TriggerOrchestrator.mock().retrieveResultsFor(ContactOwnerAlignmentWriter.class).updatesOf(Contact.SObjectType).records()[0];
        Assert.areEqual(jane.Id, updated.OwnerId, 'The contact should get the account owner.');
    }

    @IsTest
    static void writeOnAfterInsertWithInactiveAccountOwner() {
        // Setup
        User jane = new User(Id = TriggerTypes.RandomIdGenerator.get(User.SObjectType), IsActive = false);
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), OwnerId = jane.Id, Owner = jane);
        Contact doe = new Contact(LastName = 'Doe', AccountId = acme.Id);

        TriggerOrchestrator.mock().afterInsertFor(ContactOwnerAlignmentWriter.class).with(doe).withParent(Contact.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactOwnerAlignmentWriter());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            0,
            TriggerOrchestrator.mock().retrieveResultsFor(ContactOwnerAlignmentWriter.class).updatesOf(Contact.SObjectType).records().size(),
            'No contact should be updated.'
        );
    }

    @IsTest
    static void writeOnAfterInsertWithSameOwner() {
        // Setup
        User jane = new User(Id = TriggerTypes.RandomIdGenerator.get(User.SObjectType), IsActive = true);
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), OwnerId = jane.Id, Owner = jane);
        Contact doe = new Contact(LastName = 'Doe', AccountId = acme.Id, OwnerId = jane.Id);

        TriggerOrchestrator.mock().afterInsertFor(ContactOwnerAlignmentWriter.class).with(doe).withParent(Contact.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactOwnerAlignmentWriter());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            0,
            TriggerOrchestrator.mock().retrieveResultsFor(ContactOwnerAlignmentWriter.class).updatesOf(Contact.SObjectType).records().size(),
            'No contact should be updated.'
        );
    }

    @IsTest
    static void writeOnAfterInsertWithoutAccount() {
        // Setup
        Contact doe = new Contact(LastName = 'Doe');

        TriggerOrchestrator.mock().afterInsertFor(ContactOwnerAlignmentWriter.class).with(doe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactOwnerAlignmentWriter());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            0,
            TriggerOrchestrator.mock().retrieveResultsFor(ContactOwnerAlignmentWriter.class).updatesOf(Contact.SObjectType).records().size(),
            'No contact should be updated.'
        );
    }

    @IsTest
    static void bypassOnAfterInsertWhenBypassed() {
        // Setup
        ContactOwnerAlignmentWriter.isBypassed = true;

        User jane = new User(Id = TriggerTypes.RandomIdGenerator.get(User.SObjectType), IsActive = true);
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), OwnerId = jane.Id, Owner = jane);
        Contact doe = new Contact(LastName = 'Doe', AccountId = acme.Id);

        TriggerOrchestrator.mock().afterInsertFor(ContactOwnerAlignmentWriter.class).with(doe).withParent(Contact.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactOwnerAlignmentWriter());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            0,
            TriggerOrchestrator.mock().retrieveResultsFor(ContactOwnerAlignmentWriter.class).updatesOf(Contact.SObjectType).records().size(),
            'No contact should be updated.'
        );
    }
}
