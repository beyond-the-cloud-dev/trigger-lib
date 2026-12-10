/**
 * @description Tests for the BeforeDelete context of the TriggerOrchestrator class.
 * Copyright (c) 2026 Beyond The Cloud Sp. z o.o. (BeyondTheCloud.Dev)
 * Licensed under the MIT License (https://github.com/beyond-the-cloud-dev/trigger-lib/blob/main/LICENSE)
 *
 * v1.1.0
 *
 * PMD False Positives:
 * - ExcessiveClassLength: It is a library and we tried to put everything into ONE test class
 * - CyclomaticComplexity: It is a library and we tried to put everything into ONE test class
 * - CognitiveComplexity: It is a library and we tried to put everything into ONE test class
 * - NcssTypeCount: It is a library and we tried to put everything into ONE test class
 * - ApexUnitTestClassShouldHaveRunAs: The lib does not branch on the running user, so running as one proves nothing
 **/
@SuppressWarnings('PMD.ExcessiveClassLength,PMD.CyclomaticComplexity,PMD.CognitiveComplexity,PMD.NcssTypeCount,PMD.ApexUnitTestClassShouldHaveRunAs')
@IsTest(IsParallel=true testFor='ApexClass:BeforeDelete, ApexClass:TriggerOrchestrator')
private class BeforeDeleteTest {
    @IsTest
    static void handlerWithoutAddOns() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        Contact doe = new Contact(LastName = 'Doe');

        TriggerOrchestrator.mock().beforeDeleteFor(DeletionBlocker.class).with(doe);

        // Test
        TriggerOrchestrator.runTestFor(new DeletionBlocker());

        // Verify
        Assert.areEqual('Doe cannot be deleted.', doe.getErrors()[0].getMessage(), 'The handler should block the deletion.');
    }

    @IsTest
    static void handlerWithBypassable() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        Contact doe = new Contact(LastName = 'Doe');

        TriggerOrchestrator.mock().beforeDeleteFor(DeletionBlockerWithBypassable.class).with(doe);

        // Test
        TriggerOrchestrator.runTestFor(new DeletionBlockerWithBypassable());

        // Verify
        Assert.isTrue(doe.getErrors().isEmpty(), 'The handler should not run.');
    }

    @IsTest
    static void handler() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        Contact doe = new Contact(LastName = 'Doe');

        TriggerOrchestrator.mock().beforeDeleteFor(DeletionBlocker.class).with(doe);

        // Test
        TriggerOrchestrator.runTestFor(new DeletionBlocker());

        // Verify
        Assert.areEqual('Doe cannot be deleted.', doe.getErrors()[0].getMessage(), 'The handler should block the deletion.');
    }

    @IsTest
    static void handlerWhenRecordDoesNotQualify() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        Contact roe = new Contact(LastName = 'Roe');

        TriggerOrchestrator.mock().beforeDeleteFor(DeletionBlocker.class).with(roe);

        // Test
        TriggerOrchestrator.runTestFor(new DeletionBlocker());

        // Verify
        Assert.isTrue(roe.getErrors().isEmpty(), 'The handler should not block the deletion.');
    }

    @IsTest
    static void validatorWhenNoErrorIsAttached() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        TriggerOrchestrator.mock().beforeDeleteFor(SilentValidator.class).with(new Contact(LastName = 'Doe'));

        Exception expectedException = null;

        // Test
        try {
            TriggerOrchestrator.runTestFor(new SilentValidator());
        } catch (Exception e) {
            expectedException = e;
        }

        // Verify
        Assert.areEqual(
            'SilentValidator qualified a record in addErrorOnBeforeDeleteWhen but attached no error in addErrorOnBeforeDelete.',
            expectedException?.getMessage(),
            'The validator should fail when it attaches no error.'
        );
    }

    @IsTest
    static void validatorWhenRecordIsAlreadyRejected() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        Contact doe = new Contact(LastName = 'Doe');

        TestOrchestrator handlers = new TestOrchestrator();
        handlers.beforeDelete.add(new DeletionBlocker());
        handlers.beforeDelete.add(new ProtectedDeletionBlocker());

        TriggerOrchestrator.mock().beforeDeleteFor(TestOrchestrator.class).with(doe);

        // Test
        TriggerOrchestrator.runTestFor(handlers);

        // Verify
        Assert.areEqual('Doe is protected.', doe.getErrors()[0].getMessage(), 'The second validator should block the deletion.');
    }

    @IsTest
    static void validatorWhenFieldIsAlreadyRejected() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        Contact doe = new Contact(LastName = 'Doe');

        TestOrchestrator handlers = new TestOrchestrator();
        handlers.beforeDelete.add(new DeletionFieldBlocker());
        handlers.beforeDelete.add(new DeletionFieldBlocker());

        TriggerOrchestrator.mock().beforeDeleteFor(TestOrchestrator.class).with(doe);

        // Test
        TriggerOrchestrator.runTestFor(handlers);

        // Verify
        Assert.areEqual(new List<String>{ 'Email' }, doe.getErrors()[0].getFields(), 'The error should be attached to the field.');
    }

    @IsTest
    static void writer() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        TriggerOrchestrator.mock().beforeDeleteFor(AccountWriter.class).with(new Contact(LastName = 'Doe'));

        // Test
        TriggerOrchestrator.runTestFor(new AccountWriter());

        // Verify
        Assert.areEqual(
            'Doe',
            TriggerOrchestrator.mock().retrieveResultsFor(AccountWriter.class).insertsOf(Account.SObjectType).records()[0].get(Account.Name),
            'The writer should register the account.'
        );
    }

    @IsTest
    static void writerWithOwnUnitOfWork() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());
        DML.mock('ownUnit').allDmls();

        TriggerOrchestrator.mock().beforeDeleteFor(AccountWriterWithOwnUnitOfWork.class).with(new Contact(LastName = 'Doe'));

        // Test
        TriggerOrchestrator.runTestFor(new AccountWriterWithOwnUnitOfWork());

        // Verify
        Assert.areEqual('Doe', DML.retrieveResultFor('ownUnit').insertsOf(Account.SObjectType).records()[0].get(Account.Name), 'The own unit of work should commit the account.');
    }

    @IsTest
    static void writerWithContinueOnErrorWhenWriteFails() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        TriggerOrchestrator.mock().beforeDeleteFor(FailingAccountWriterWithContinueOnError.class).with(new Contact(LastName = 'Doe'));

        // Test
        TriggerOrchestrator.runTestFor(new FailingAccountWriterWithContinueOnError());

        // Verify
        Assert.areEqual(
            0,
            TriggerOrchestrator.mock().retrieveResultsFor(FailingAccountWriterWithContinueOnError.class).insertsOf(Account.SObjectType).records().size(),
            'The automatic unit of work should not commit.'
        );
    }

    @IsTest
    static void handlerWithFinalizer() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        Contact doe = new Contact(LastName = 'Doe');
        Contact roe = new Contact(LastName = 'Roe');

        DeletionBlockerWithFinalizer blocker = new DeletionBlockerWithFinalizer();

        TriggerOrchestrator.mock().beforeDeleteFor(DeletionBlockerWithFinalizer.class).with(new List<Contact>{ doe, roe });

        // Test
        TriggerOrchestrator.runTestFor(blocker);

        // Verify
        Assert.areEqual(new Set<Id>{ doe.Id }, blocker.finalizedIds, 'The finalizer should receive the qualified records.');
    }

    @IsTest
    static void handlerWithFinalizerWhenNoRecordQualifies() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        DeletionBlockerWithFinalizer blocker = new DeletionBlockerWithFinalizer();

        TriggerOrchestrator.mock().beforeDeleteFor(DeletionBlockerWithFinalizer.class).with(new Contact(LastName = 'Roe'));

        // Test
        TriggerOrchestrator.runTestFor(blocker);

        // Verify
        Assert.isNull(blocker.finalizedIds, 'The finalizer should not run.');
    }

    @IsTest
    static void handlerWhenHandlerFails() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        TriggerOrchestrator.mock().beforeDeleteFor(FailingDeleteHandler.class).with(new Contact(LastName = 'Doe'));

        Exception expectedException = null;

        // Test
        try {
            TriggerOrchestrator.runTestFor(new FailingDeleteHandler());
        } catch (Exception e) {
            expectedException = e;
        }

        // Verify
        Assert.areEqual('The handler failed.', expectedException?.getMessage(), 'The exception message should match the expected one.');
    }

    @IsTest
    static void handlerWithContinueOnError() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        TestLogger logger = new TestLogger();
        TriggerOrchestrator.triggerLogger.logger = logger;

        TriggerOrchestrator.mock().beforeDeleteFor(FailingDeleteHandlerWithContinueOnError.class).with(new Contact(LastName = 'Doe'));

        // Test
        TriggerOrchestrator.runTestFor(new FailingDeleteHandlerWithContinueOnError());

        // Verify
        Assert.areEqual('The handler failed.', logger.errors[0].getException().getMessage(), 'The logged exception message should match the expected one.');
    }

    @IsTest
    static void validatorWhenHandlerPerformsDml() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        TriggerOrchestrator.mock().beforeDeleteFor(DmlDeletionBlocker.class).with(new Contact(LastName = 'Doe'));

        Exception expectedException = null;

        // Test
        try {
            TriggerOrchestrator.runTestFor(new DmlDeletionBlocker());
        } catch (Exception e) {
            expectedException = e;
        }

        // Verify
        Assert.areEqual(
            'DmlDeletionBlocker performed DML in addErrorOnBeforeDeleteWhen or addErrorOnBeforeDelete. Move that work to a before delete Writer.',
            expectedException?.getMessage(),
            'The exception message should match the expected one.'
        );
    }

    @IsTest
    static void writerWhenHandlerPerformsDml() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        TriggerOrchestrator.mock().beforeDeleteFor(DmlAccountWriter.class).with(new Contact(LastName = 'Doe'));

        Exception expectedException = null;

        // Test
        try {
            TriggerOrchestrator.runTestFor(new DmlAccountWriter());
        } catch (Exception e) {
            expectedException = e;
        }

        // Verify
        Assert.areEqual(
            'DmlAccountWriter performed DML in writeOnBeforeDeleteWhen or writeOnBeforeDelete. Register that work in the unit of work.',
            expectedException?.getMessage(),
            'The exception message should match the expected one.'
        );
    }

    @IsTest
    static void writerWhenFinalizerPerformsDml() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        TriggerOrchestrator.mock().beforeDeleteFor(AccountWriterWithDmlFinalizer.class).with(new Contact(LastName = 'Doe'));

        // Test
        TriggerOrchestrator.runTestFor(new AccountWriterWithDmlFinalizer());

        // Verify
        Assert.areEqual(
            'Doe',
            TriggerOrchestrator.mock().retrieveResultsFor(AccountWriterWithDmlFinalizer.class).insertsOf(Account.SObjectType).records()[0].get(Account.Name),
            'The Finalizer should be allowed to run DML.'
        );
    }

    @IsTest
    static void validatorWhenHandlerPerformsSoql() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        TriggerOrchestrator.mock().beforeDeleteFor(SoqlDeletionBlocker.class).with(new Contact(LastName = 'Doe'));

        Exception expectedException = null;

        // Test
        try {
            TriggerOrchestrator.runTestFor(new SoqlDeletionBlocker());
        } catch (Exception e) {
            expectedException = e;
        }

        // Verify
        Assert.areEqual(
            'SoqlDeletionBlocker performed SOQL in addErrorOnBeforeDeleteWhen or addErrorOnBeforeDelete. Move that query to a PriorParentQuery or a RelatedQuery.',
            expectedException?.getMessage(),
            'The exception message should match the expected one.'
        );
    }

    @IsTest
    static void writerWhenHandlerPerformsSoql() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        TriggerOrchestrator.mock().beforeDeleteFor(SoqlAccountWriter.class).with(new Contact(LastName = 'Doe'));

        Exception expectedException = null;

        // Test
        try {
            TriggerOrchestrator.runTestFor(new SoqlAccountWriter());
        } catch (Exception e) {
            expectedException = e;
        }

        // Verify
        Assert.areEqual(
            'SoqlAccountWriter performed SOQL in writeOnBeforeDeleteWhen or writeOnBeforeDelete. Move that query to a PriorParentQuery or a RelatedQuery.',
            expectedException?.getMessage(),
            'The exception message should match the expected one.'
        );
    }

    @IsTest
    static void validatorWhenFinalizerPerformsSoql() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        DeletionBlockerWithSoqlFinalizer blocker = new DeletionBlockerWithSoqlFinalizer();

        TriggerOrchestrator.mock().beforeDeleteFor(DeletionBlockerWithSoqlFinalizer.class).with(new Contact(LastName = 'Doe'));

        // Test
        TriggerOrchestrator.runTestFor(blocker);

        // Verify
        Assert.areEqual(0, blocker.accounts, 'The finalizer should be allowed to query.');
    }

    @IsTest
    static void writerWhenFinalizerPerformsSoql() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        AccountWriterWithSoqlFinalizer writer = new AccountWriterWithSoqlFinalizer();

        TriggerOrchestrator.mock().beforeDeleteFor(AccountWriterWithSoqlFinalizer.class).with(new Contact(LastName = 'Doe'));

        // Test
        TriggerOrchestrator.runTestFor(writer);

        // Verify
        Assert.areEqual(0, writer.accounts, 'The finalizer should be allowed to query.');
    }

    @IsTest
    static void priorParentQuery() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Contact doe = new Contact(LastName = 'Doe', AccountId = acme.Id);

        TriggerOrchestrator.mock().beforeDeleteFor(PriorAccountDeletionBlocker.class).with(doe).withParent(Contact.AccountId, acme);

        // Test
        TriggerOrchestrator.runTestFor(new PriorAccountDeletionBlocker());

        // Verify
        Assert.areEqual('Contacts of Acme cannot be deleted.', doe.getErrors()[0].getMessage(), 'The handler should block the deletion.');
    }

    @IsTest
    static void relatedQuery() {
        // Setup
        SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
        SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());

        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Contact doe = new Contact(LastName = 'Doe', AccountId = acme.Id);

        TriggerOrchestrator.mock().beforeDeleteFor(RelatedAccountDeletionBlocker.class).with(doe).withParent(Contact.AccountId, acme);

        // Test
        TriggerOrchestrator.runTestFor(new RelatedAccountDeletionBlocker());

        // Verify
        Assert.areEqual('Contacts of Acme cannot be deleted.', doe.getErrors()[0].getMessage(), 'The handler should block the deletion.');
    }

    @IsTest
    static void mockWith() {
        // Setup
        Contact doe = new Contact(LastName = 'Doe');

        TriggerOrchestrator.mock().beforeDeleteFor(OperationStamper.class).with(doe);

        // Test
        TriggerOrchestrator.runTestFor(new OperationStamper());

        // Verify
        Assert.areEqual('BEFORE_DELETE', doe.Description, 'The mocked context should run.');
    }

    @IsTest
    static void mockWithParent() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Contact doe = new Contact(LastName = 'Doe', AccountId = acme.Id);

        TriggerOrchestrator.mock().beforeDeleteFor(PriorAccountDeletionBlocker.class).with(doe).withParent(Contact.AccountId, acme);

        // Test
        TriggerOrchestrator.runTestFor(new PriorAccountDeletionBlocker());

        // Verify
        Assert.areEqual('Contacts of Acme cannot be deleted.', doe.getErrors()[0].getMessage(), 'The mocked parent should be served.');
    }

    @IsTest
    static void mockWithRelated() {
        // Setup
        Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Name = 'Acme');
        Contact doe = new Contact(LastName = 'Doe', AccountId = acme.Id);

        TriggerOrchestrator.mock().beforeDeleteFor(RelatedAccountDeletionBlocker.class).with(doe).withRelated('accounts', acme);

        // Test
        TriggerOrchestrator.runTestFor(new RelatedAccountDeletionBlocker());

        // Verify
        Assert.areEqual('Contacts of Acme cannot be deleted.', doe.getErrors()[0].getMessage(), 'The mocked related account should be served.');
    }

    @IsTest
    static void mockWithFakeId() {
        // Setup
        Contact doe = new Contact(LastName = 'Doe');

        TriggerOrchestrator.mock().beforeDeleteFor(OperationStamper.class).with(doe);

        // Test
        TriggerOrchestrator.runTestFor(new OperationStamper());

        // Verify
        Assert.isNotNull(doe.Id, 'The row should get a fake Id.');
    }

    private class OperationStamper implements BeforeDelete.Writer {
        public Boolean writeOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
            return record.equals(Contact.LastName, 'Doe');
        }

        public void writeOnBeforeDelete(TriggerTypes.DeleteRecord record, TriggerTypes.UnitOfWork unitOfWork) {
            record.getOldSObject().put(Contact.Description, 'BEFORE_DELETE');
        }
    }

    private class DeletionBlockerWithBypassable extends DeletionBlocker implements BeforeDelete.Bypassable {
        public Boolean bypassOnBeforeDeleteWhen() {
            return true;
        }
    }

    private class DeletionBlockerWithFinalizer extends DeletionBlocker implements BeforeDelete.Finalizer {
        public Set<Id> finalizedIds;

        public void finalizeOnBeforeDelete(TriggerTypes.DeleteRecords records) {
            this.finalizedIds = records.getIds();
        }
    }

    private virtual class FailingDeleteHandler implements BeforeDelete.Writer {
        public Boolean writeOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
            return record.equals(Contact.LastName, 'Doe');
        }

        public void writeOnBeforeDelete(TriggerTypes.DeleteRecord record, TriggerTypes.UnitOfWork unitOfWork) {
            throw new TestException('The handler failed.');
        }
    }

    private class FailingDeleteHandlerWithContinueOnError extends FailingDeleteHandler implements BeforeDelete.ContinueOnError {
    }

    private class DmlDeletionBlocker implements BeforeDelete.Validator {
        public Boolean addErrorOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
            return record.equals(Contact.LastName, 'Doe');
        }

        public void addErrorOnBeforeDelete(TriggerTypes.RejectableDeleteRecord record) {
            Database.setSavepoint();
            record.addError('Doe cannot be deleted.');
        }
    }

    private class DmlAccountWriter implements BeforeDelete.Writer {
        public Boolean writeOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
            return record.equals(Contact.LastName, 'Doe');
        }

        public void writeOnBeforeDelete(TriggerTypes.DeleteRecord record, TriggerTypes.UnitOfWork unitOfWork) {
            Database.setSavepoint();
            unitOfWork.toInsert(new Account(Name = 'Doe'));
        }
    }

    private class AccountWriterWithDmlFinalizer extends AccountWriter implements BeforeDelete.Finalizer {
        public void finalizeOnBeforeDelete(TriggerTypes.DeleteRecords records) {
            Database.setSavepoint();
        }
    }

    private class SoqlDeletionBlocker implements BeforeDelete.Validator {
        public Boolean addErrorOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
            return record.equals(Contact.LastName, 'Doe');
        }

        public void addErrorOnBeforeDelete(TriggerTypes.RejectableDeleteRecord record) {
            record.addError('Accounts: ' + [SELECT COUNT() FROM Account]);
        }
    }

    private class SoqlAccountWriter implements BeforeDelete.Writer {
        public Boolean writeOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
            return record.equals(Contact.LastName, 'Doe');
        }

        public void writeOnBeforeDelete(TriggerTypes.DeleteRecord record, TriggerTypes.UnitOfWork unitOfWork) {
            unitOfWork.toInsert(new Account(Name = 'Accounts: ' + [SELECT COUNT() FROM Account]));
        }
    }

    private class DeletionBlockerWithSoqlFinalizer extends DeletionBlocker implements BeforeDelete.Finalizer {
        public Integer accounts;

        public void finalizeOnBeforeDelete(TriggerTypes.DeleteRecords records) {
            this.accounts = [SELECT COUNT() FROM Account];
        }
    }

    private class AccountWriterWithSoqlFinalizer extends AccountWriter implements BeforeDelete.Finalizer {
        public Integer accounts;

        public void finalizeOnBeforeDelete(TriggerTypes.DeleteRecords records) {
            this.accounts = [SELECT COUNT() FROM Account];
        }
    }

    private class PriorAccountDeletionBlocker implements BeforeDelete.Validator, BeforeDelete.PriorParentQuery {
        public Map<SObjectField, TriggerTypes.ParentFields> queryPriorParentsOnBeforeDelete() {
            return new Map<SObjectField, TriggerTypes.ParentFields>{ Contact.AccountId => TriggerTypes.ParentFields.with(Account.Name) };
        }

        public Boolean addErrorOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
            return record.equals(Contact.LastName, 'Doe');
        }

        public void addErrorOnBeforeDelete(TriggerTypes.RejectableDeleteRecord record) {
            record.addError('Contacts of ' + (String) record.getOldParent(Contact.AccountId)?.get(Account.Name) + ' cannot be deleted.');
        }
    }

    private class RelatedAccountProvider implements BeforeDelete.RecordsProvider {
        public List<SObject> query(TriggerTypes.DeleteRecords records) {
            return SOQL.of(Account.SObjectType).with(Account.Name).byIds(records.getIdsOf(Contact.AccountId)).toList();
        }

        public String keyOf(SObject row) {
            return row.Id;
        }
    }

    private class RelatedAccountDeletionBlocker implements BeforeDelete.Validator, BeforeDelete.RelatedQuery {
        public Map<String, BeforeDelete.RecordsProvider> queryRelatedOnBeforeDelete() {
            return new Map<String, BeforeDelete.RecordsProvider>{ 'accounts' => new RelatedAccountProvider() };
        }

        public Boolean addErrorOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
            return record.equals(Contact.LastName, 'Doe');
        }

        public void addErrorOnBeforeDelete(TriggerTypes.RejectableDeleteRecord record) {
            record.addError(
                'Contacts of ' +
                    (String) record.getRelated('accounts').getFirstWhereKeyEquals(record.getOldSObject().get(Contact.AccountId))?.get(Account.Name) +
                    ' cannot be deleted.'
            );
        }
    }

    private virtual class AccountWriterWithOwnUnitOfWork extends AccountWriter implements BeforeDelete.OwnUnitOfWork {
        public DML.Committable ownUnitOfWorkOnBeforeDelete() {
            return new DML().identifier('ownUnit');
        }
    }

    private class FailingAccountWriterWithContinueOnError implements BeforeDelete.Writer, BeforeDelete.ContinueOnError {
        public Boolean writeOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
            return record.equals(Contact.LastName, 'Doe');
        }

        public void writeOnBeforeDelete(TriggerTypes.DeleteRecord record, TriggerTypes.UnitOfWork unitOfWork) {
            unitOfWork.toInsert(new Account(Name = (String) record.getOldSObject().get(Contact.LastName)));
            throw new TestException('The writer failed.');
        }
    }

    private class TestOrchestrator implements TriggerOrchestrator.BeforeDelete {
        public List<BeforeDelete.Handler> beforeDelete = new List<BeforeDelete.Handler>();

        public List<BeforeDelete.Handler> beforeDeleteHandlers() {
            return this.beforeDelete;
        }
    }

    private class ProtectedDeletionBlocker implements BeforeDelete.Validator {
        public Boolean addErrorOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
            return record.equals(Contact.LastName, 'Doe');
        }

        public void addErrorOnBeforeDelete(TriggerTypes.RejectableDeleteRecord record) {
            record.addError('Doe is protected.');
        }
    }

    private class DeletionFieldBlocker implements BeforeDelete.Validator {
        public Boolean addErrorOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
            return record.equals(Contact.LastName, 'Doe');
        }

        public void addErrorOnBeforeDelete(TriggerTypes.RejectableDeleteRecord record) {
            record.addError(Contact.Email, 'Doe cannot be deleted.');
        }
    }

    private class SilentValidator implements BeforeDelete.Validator {
        public Boolean addErrorOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
            return record.equals(Contact.LastName, 'Doe');
        }

        public void addErrorOnBeforeDelete(TriggerTypes.RejectableDeleteRecord record) {
        }
    }

    private virtual class AccountWriter implements BeforeDelete.Writer {
        public Boolean writeOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
            return record.equals(Contact.LastName, 'Doe');
        }

        public void writeOnBeforeDelete(TriggerTypes.DeleteRecord record, TriggerTypes.UnitOfWork unitOfWork) {
            unitOfWork.toInsert(new Account(Name = (String) record.getOldSObject().get(Contact.LastName)));
        }
    }

    private virtual class DeletionBlocker implements BeforeDelete.Validator {
        public Boolean addErrorOnBeforeDeleteWhen(TriggerTypes.DeleteRecord record) {
            return record.equals(Contact.LastName, 'Doe');
        }

        public void addErrorOnBeforeDelete(TriggerTypes.RejectableDeleteRecord record) {
            record.addError('Doe cannot be deleted.');
        }
    }

    public class TestLogger implements TriggerOrchestrator.Logger {
        public List<TriggerOrchestrator.Error> errors = new List<TriggerOrchestrator.Error>();
        public Integer flushCalls = 0;

        public void log(TriggerOrchestrator.Error error) {
            this.errors.add(error);
        }

        public void flush() {
            this.flushCalls++;
        }
    }

    private class TestException extends Exception {
    }
}
