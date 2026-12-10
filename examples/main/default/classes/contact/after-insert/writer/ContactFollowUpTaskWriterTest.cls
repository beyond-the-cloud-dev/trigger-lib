@IsTest(IsParallel=true testFor='ApexClass:ContactFollowUpTaskWriter')
private class ContactFollowUpTaskWriterTest {
    @IsTest
    static void writeOnAfterInsertWithWebLeadSource() {
        // Setup
        Id janeId = TriggerTypes.RandomIdGenerator.get(User.SObjectType);
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Contact doe = new Contact(LastName = 'Doe', Email = 'jane.doe@acme.com', LeadSource = 'Web', AccountId = acme.Id, OwnerId = janeId);

        TriggerOrchestrator.mock().afterInsertFor(ContactFollowUpTaskWriter.class).with(doe).withParent(Contact.AccountId, acme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactFollowUpTaskWriter());
        Test.stopTest();

        // Verify
        Task followUp = (Task) TriggerOrchestrator.mock().retrieveResultsFor(ContactFollowUpTaskWriter.class).insertsOf(Task.SObjectType).records()[0];
        Assert.areEqual(doe.Id, followUp.WhoId, 'The task should be linked to the contact.');
        Assert.areEqual(acme.Id, followUp.WhatId, 'The task should be linked to the account.');
        Assert.areEqual(janeId, followUp.OwnerId, 'The task should be owned by the contact owner.');
        Assert.areEqual('Follow up with new web contact from Acme', followUp.Subject, 'The subject should name the account.');
        Assert.areEqual(Date.today().addDays(2), followUp.ActivityDate, 'The task should be due in two days.');
        Assert.areEqual('High', followUp.Priority, 'The priority should be High.');
        Assert.areEqual('Not Started', followUp.Status, 'The status should be Not Started.');
    }

    @IsTest
    static void writeOnAfterInsertWithoutAccount() {
        // Setup
        Contact doe = new Contact(LastName = 'Doe', Email = 'jane.doe@acme.com', LeadSource = 'Web');

        TriggerOrchestrator.mock().afterInsertFor(ContactFollowUpTaskWriter.class).with(doe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactFollowUpTaskWriter());
        Test.stopTest();

        // Verify
        Task followUp = (Task) TriggerOrchestrator.mock().retrieveResultsFor(ContactFollowUpTaskWriter.class).insertsOf(Task.SObjectType).records()[0];
        Assert.areEqual('Follow up with new web contact', followUp.Subject, 'The subject should not name an account.');
    }

    @IsTest
    static void writeOnAfterInsertWithOtherLeadSource() {
        // Setup
        Contact doe = new Contact(LastName = 'Doe', Email = 'jane.doe@acme.com', LeadSource = 'Phone Inquiry');

        TriggerOrchestrator.mock().afterInsertFor(ContactFollowUpTaskWriter.class).with(doe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactFollowUpTaskWriter());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            0,
            TriggerOrchestrator.mock().retrieveResultsFor(ContactFollowUpTaskWriter.class).insertsOf(Task.SObjectType).records().size(),
            'No task should be inserted.'
        );
    }

    @IsTest
    static void writeOnAfterInsertWithoutEmail() {
        // Setup
        Contact doe = new Contact(LastName = 'Doe', LeadSource = 'Web');

        TriggerOrchestrator.mock().afterInsertFor(ContactFollowUpTaskWriter.class).with(doe);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new ContactFollowUpTaskWriter());
        Test.stopTest();

        // Verify
        Assert.areEqual(
            0,
            TriggerOrchestrator.mock().retrieveResultsFor(ContactFollowUpTaskWriter.class).insertsOf(Task.SObjectType).records().size(),
            'No task should be inserted.'
        );
    }

    @IsTest
    static void writeOnAfterInsertWhenTaskInsertFails() {
        // Setup
        Contact doe = new Contact(LastName = 'Doe', Email = 'jane.doe@acme.com', LeadSource = 'Web');

        DML.mock('triggerUow').exceptionOnInserts();

        TriggerOrchestrator.mock().afterInsertFor(ContactFollowUpTaskWriter.class).with(doe);

        Exception expectedException = null;

        // Test
        Test.startTest();
        try {
            TriggerOrchestrator.runTestFor(new ContactFollowUpTaskWriter());
        } catch (Exception e) {
            expectedException = e;
        }
        Test.stopTest();

        // Verify
        Assert.isNull(expectedException, 'The failed task insert should not block the contact.');
    }
}
