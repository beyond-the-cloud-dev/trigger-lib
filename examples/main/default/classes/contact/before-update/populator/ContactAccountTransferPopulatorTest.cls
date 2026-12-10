@IsTest(IsParallel=true testFor='ApexClass:ContactAccountTransferPopulator')
private class ContactAccountTransferPopulatorTest {
    @IsTest
    static void populateOnBeforeUpdateWithTransferredAccount() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Account globex = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Globex');
        Contact newDoe = new Contact(LastName = 'Doe', AccountId = globex.Id);
        Contact oldDoe = new Contact(LastName = 'Doe', AccountId = acme.Id);

        TriggerOrchestrator.mock().beforeUpdateFor(ContactAccountTransferPopulator.class).with(newDoe, oldDoe).withParent(Contact.AccountId, new List<Account>{ acme, globex });

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactAccountTransferPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(Date.today().format() + ' - transferred from Acme to Globex.', newDoe.Description, 'The audit line should name both accounts.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithExistingDescription() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Account globex = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Globex');
        Contact newDoe = new Contact(LastName = 'Doe', AccountId = globex.Id, Description = 'Met at Dreamforce.');
        Contact oldDoe = new Contact(LastName = 'Doe', AccountId = acme.Id, Description = 'Met at Dreamforce.');

        TriggerOrchestrator.mock().beforeUpdateFor(ContactAccountTransferPopulator.class).with(newDoe, oldDoe).withParent(Contact.AccountId, new List<Account>{ acme, globex });

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactAccountTransferPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'Met at Dreamforce.\n' + Date.today().format() + ' - transferred from Acme to Globex.',
            newDoe.Description,
            'The audit line should be appended to the description.'
        );
    }

    @IsTest
    static void populateOnBeforeUpdateWithRemovedAccount() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Contact newDoe = new Contact(LastName = 'Doe');
        Contact oldDoe = new Contact(LastName = 'Doe', AccountId = acme.Id);

        TriggerOrchestrator.mock().beforeUpdateFor(ContactAccountTransferPopulator.class).with(newDoe, oldDoe).withParent(Contact.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactAccountTransferPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(Date.today().format() + ' - transferred from Acme to no account.', newDoe.Description, 'The audit line should name no account.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithDeletedPriorAccount() {
        // Setup
        Account globex = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Globex');
        Contact newDoe = new Contact(LastName = 'Doe', AccountId = globex.Id);
        Contact oldDoe = new Contact(LastName = 'Doe', AccountId = TriggerTypes.RandomIdGenerator.get(Account.SObjectType));

        TriggerOrchestrator.mock().beforeUpdateFor(ContactAccountTransferPopulator.class).with(newDoe, oldDoe).withParent(Contact.AccountId, globex);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactAccountTransferPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(Date.today().format() + ' - transferred from a deleted account to Globex.', newDoe.Description, 'The audit line should name a deleted account.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithFirstAccount() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Contact newDoe = new Contact(LastName = 'Doe', AccountId = acme.Id);
        Contact oldDoe = new Contact(LastName = 'Doe');

        TriggerOrchestrator.mock().beforeUpdateFor(ContactAccountTransferPopulator.class).with(newDoe, oldDoe).withParent(Contact.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactAccountTransferPopulator());
        Test.stopTest();

        // Verify
        Assert.isNull(newDoe.Description, 'The first account should not be audited.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithUnchangedAccount() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Contact newDoe = new Contact(LastName = 'Doe', AccountId = acme.Id);
        Contact oldDoe = new Contact(LastName = 'Doe', AccountId = acme.Id);

        TriggerOrchestrator.mock().beforeUpdateFor(ContactAccountTransferPopulator.class).with(newDoe, oldDoe).withParent(Contact.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactAccountTransferPopulator());
        Test.stopTest();

        // Verify
        Assert.isNull(newDoe.Description, 'The unchanged account should not be audited.');
    }

    @IsTest
    static void maxRunsPerRecordOnBeforeUpdateWhenUpdatedTwice() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Account globex = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Globex');
        Contact newDoe = new Contact(LastName = 'Doe', AccountId = globex.Id);
        Contact oldDoe = new Contact(LastName = 'Doe', AccountId = acme.Id);

        TriggerOrchestrator.mock().beforeUpdateFor(ContactAccountTransferPopulator.class).with(newDoe, oldDoe).withParent(Contact.AccountId, new List<Account>{ acme, globex });

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactAccountTransferPopulator());
        TriggerOrchestrator.runTestFor(new ContactAccountTransferPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(Date.today().format() + ' - transferred from Acme to Globex.', newDoe.Description, 'The audit line should be written once.');
    }
}
