@IsTest(IsParallel=true testFor='ApexClass:AccountWelcomeTaskWriter')
private class AccountWelcomeTaskWriterTest {
    @IsTest
    static void writeOnAfterInsertWithCustomer() {
        // Setup
        Id janeId = TriggerTypes.RandomIdGenerator.get(User.SObjectType);
        User jane = (User) JSON.deserialize('{"attributes":{"type":"User"},"Id":"' + janeId + '","Name":"Jane Smith","Email":"jane.smith@acme.com"}', User.class);
        Account acme = new Account(Name = 'Acme', Type = 'Customer - Direct', OwnerId = jane.Id);

        TriggerOrchestrator.mock().afterInsertFor(AccountWelcomeTaskWriter.class).with(acme).withParent(Account.OwnerId, jane);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountWelcomeTaskWriter());
        Test.stopTest();

        // Verify
        Task onboardingCall = (Task) TriggerOrchestrator.mock().retrieveResultsFor(AccountWelcomeTaskWriter.class).insertsOf(Task.SObjectType).records()[0];

        Assert.areEqual(acme.Id, onboardingCall.WhatId, 'The call should be linked to the account.');
        Assert.areEqual(jane.Id, onboardingCall.OwnerId, 'The call should be owned by the account owner.');
        Assert.areEqual('Onboarding call - Acme', onboardingCall.Subject, 'The subject should name the account.');
        Assert.areEqual(
            'New customer assigned to Jane Smith (jane.smith@acme.com). Confirm the billing address and the primary contact.',
            onboardingCall.Description,
            'The description should name the owner and their email.'
        );
        Assert.areEqual(Date.today().addDays(3), onboardingCall.ActivityDate, 'The call should be due in three days.');
        Assert.areEqual('High', onboardingCall.Priority, 'The priority should be High.');
        Assert.areEqual('Not Started', onboardingCall.Status, 'The status should be Not Started.');
    }

    @IsTest
    static void writeOnAfterInsertWithProspect() {
        // Setup
        Id janeId = TriggerTypes.RandomIdGenerator.get(User.SObjectType);
        User jane = (User) JSON.deserialize('{"attributes":{"type":"User"},"Id":"' + janeId + '","Name":"Jane Smith","Email":"jane.smith@acme.com"}', User.class);
        Account acme = new Account(Name = 'Acme', Type = 'Prospect', OwnerId = jane.Id);

        TriggerOrchestrator.mock().afterInsertFor(AccountWelcomeTaskWriter.class).with(acme).withParent(Account.OwnerId, jane);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountWelcomeTaskWriter());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            0,
            TriggerOrchestrator.mock().retrieveResultsFor(AccountWelcomeTaskWriter.class).insertsOf(Task.SObjectType).records().size(),
            'No onboarding call should be created.'
        );
    }

    @IsTest
    static void writeOnAfterInsertWithoutOwner() {
        // Setup
        Account acme = new Account(Name = 'Acme', Type = 'Customer - Direct', OwnerId = TriggerTypes.RandomIdGenerator.get(User.SObjectType));

        TriggerOrchestrator.mock().afterInsertFor(AccountWelcomeTaskWriter.class).with(acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountWelcomeTaskWriter());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            1,
            TriggerOrchestrator.mock().retrieveResultsFor(AccountWelcomeTaskWriter.class).insertsOf(Task.SObjectType).records().size(),
            'The onboarding call should be created without the owner.'
        );
    }
}
