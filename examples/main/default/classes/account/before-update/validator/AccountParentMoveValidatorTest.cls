@IsTest(IsParallel=true testFor='ApexClass:AccountParentMoveValidator')
private class AccountParentMoveValidatorTest {
    @IsTest
    static void addErrorOnBeforeUpdateWithParentInAnotherCountry() {
        // Setup
        Account acmePoland = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme Poland', BillingCountry = 'Poland');
        Account acmeGermany = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme Germany', BillingCountry = 'Germany');
        Account newAcme = new Account(Name = 'Acme', Type = 'Customer - Direct', ParentId = acmeGermany.Id);
        Account oldAcme = new Account(Name = 'Acme', Type = 'Customer - Direct', ParentId = acmePoland.Id);

        TriggerOrchestrator.mock()
            .beforeUpdateFor(AccountParentMoveValidator.class)
            .with(newAcme, oldAcme)
            .withParent(Account.ParentId, new List<Account>{ acmePoland, acmeGermany });

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountParentMoveValidator());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            'Moving this customer from "Acme Poland" (Poland) to "Acme Germany" (Germany) changes the invoicing entity. Raise a finance request for the transfer.',
            newAcme.getErrors()[0].getMessage(),
            'The error message should match the expected one.'
        );
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithParentInSameCountry() {
        // Setup
        Account acmePoland = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme Poland', BillingCountry = 'Poland');
        Account acmeKrakow = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme Krakow', BillingCountry = 'Poland');
        Account newAcme = new Account(Name = 'Acme', Type = 'Customer - Direct', ParentId = acmeKrakow.Id);
        Account oldAcme = new Account(Name = 'Acme', Type = 'Customer - Direct', ParentId = acmePoland.Id);

        TriggerOrchestrator.mock()
            .beforeUpdateFor(AccountParentMoveValidator.class)
            .with(newAcme, oldAcme)
            .withParent(Account.ParentId, new List<Account>{ acmePoland, acmeKrakow });

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountParentMoveValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newAcme.hasErrors(), 'The move within one country should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithProspect() {
        // Setup
        Account acmePoland = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme Poland', BillingCountry = 'Poland');
        Account acmeGermany = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme Germany', BillingCountry = 'Germany');
        Account newAcme = new Account(Name = 'Acme', Type = 'Prospect', ParentId = acmeGermany.Id);
        Account oldAcme = new Account(Name = 'Acme', Type = 'Prospect', ParentId = acmePoland.Id);

        TriggerOrchestrator.mock()
            .beforeUpdateFor(AccountParentMoveValidator.class)
            .with(newAcme, oldAcme)
            .withParent(Account.ParentId, new List<Account>{ acmePoland, acmeGermany });

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountParentMoveValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newAcme.hasErrors(), 'The prospect should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithFirstParent() {
        // Setup
        Account acmeGermany = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme Germany', BillingCountry = 'Germany');
        Account newAcme = new Account(Name = 'Acme', Type = 'Customer - Direct', ParentId = acmeGermany.Id);
        Account oldAcme = new Account(Name = 'Acme', Type = 'Customer - Direct');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountParentMoveValidator.class).with(newAcme, oldAcme).withParent(Account.ParentId, acmeGermany);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountParentMoveValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newAcme.hasErrors(), 'The first parent should be accepted.');
    }

    @IsTest
    static void addErrorOnBeforeUpdateWithRemovedParent() {
        // Setup
        Account acmePoland = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme Poland', BillingCountry = 'Poland');
        Account newAcme = new Account(Name = 'Acme', Type = 'Customer - Direct');
        Account oldAcme = new Account(Name = 'Acme', Type = 'Customer - Direct', ParentId = acmePoland.Id);

        TriggerOrchestrator.mock().beforeUpdateFor(AccountParentMoveValidator.class).with(newAcme, oldAcme).withParent(Account.ParentId, acmePoland);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountParentMoveValidator());
        Test.stopTest();

        // Verify
        Assert.isFalse(newAcme.hasErrors(), 'The removed parent should be accepted.');
    }
}
