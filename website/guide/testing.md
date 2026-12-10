---
description: Unit-test Trigger Lib handlers without DML - mock a trigger context with TriggerOrchestrator.mock(), run it with runTestFor, read what Writers registered with mock().retrieveResultsFor, and mock parents, related records, the metadata and the Logger. Test real saves with DML when you don't want mocks.
---

# Testing

Test a handler in one of two ways:

- **Mocked run.** Queue a trigger context with `TriggerOrchestrator.mock()`, then run the handler in it with `TriggerOrchestrator.runTestFor(…)`. The whole pipeline runs, with no trigger and no DML. Use it for each handler's logic.
- **Real save.** Insert or update records with DML, and the trigger runs every handler registered for the object. Use it for what only a save shows, and to cover the trigger. See [Without Mocks](#integration).

## Test API {#test-api}

| Member | Does |
|---|---|
| `TriggerOrchestrator.mock().beforeInsertFor(X.class)`, and `afterInsertFor`, `beforeUpdateFor`, `afterUpdateFor`, `beforeDeleteFor`, `afterDeleteFor`, `afterUndeleteFor` | queues a trigger context for the handler class `X` |
| `.with(row)`, `.with(rows)` | sets the trigger rows; the update contexts take `.with(newRow, oldRow)` and `.with(newRows, oldRows)` |
| `.withParent(lookupField, parent)`, `.withParent(lookupField, parents)` | sets the parents the library's parent query returns |
| `.withRelated(providerName, row)`, `.withRelated(providerName, rows)` | sets the rows a RelatedQuery provider returns, without running its query |
| `TriggerOrchestrator.mock().permission('Bypass_Account_Credit')` | makes records that name this custom permission in `BypassPermission__c` apply to the running user, for the rest of the test |
| `TriggerOrchestrator.runTestFor(handler)` | runs the handler in the next context queued for its class, with the shared unit of work mocked |
| `TriggerOrchestrator.mock().retrieveResultsFor(X.class).insertsOf(SObjectType)`, and `updatesOf`, `upsertsOf`, `deletesOf`, `undeletesOf`, `mergesOf`, `eventsOf` | returns what the Writers registered in the shared unit of work for one object type, as a DML Lib `DML.OperationResult` |
| `TriggerTypes.RandomIdGenerator.get(SObjectType)` | builds a fake Id |

::: warning Test classes only
`mock()` and `runTestFor()` are `@TestVisible` private members of TriggerOrchestrator. The `btcdev` package makes them global.
:::

## Test a Handler {#handler}

::: code-group

```apex [Populator]
@IsTest
static void populateOnBeforeInsertWithMixedCaseEmail() {
    // Setup
    Contact doe = new Contact(LastName = 'Doe', Email = 'Jane.Doe@Example.com');

    TriggerOrchestrator.mock().beforeInsertFor(ContactEmailNormalizationPopulator.class).with(doe);

    // Test
    TriggerOrchestrator.runTestFor(new ContactEmailNormalizationPopulator());

    // Verify
    Assert.areEqual('jane.doe@example.com', doe.Email, 'The email should be lowercased.');
}
```

```apex [Validator]
@IsTest
static void addErrorOnBeforeInsertWithoutContactDetails() {
    // Setup
    Contact doe = new Contact(LastName = 'Doe');

    TriggerOrchestrator.mock().beforeInsertFor(ContactReachabilityValidator.class).with(doe);

    // Test
    TriggerOrchestrator.runTestFor(new ContactReachabilityValidator());

    // Verify
    Assert.isTrue(doe.hasErrors(), 'The unreachable contact should be rejected.');
}
```

```apex [Update]
@IsTest
static void populateOnBeforeUpdateWithSmallAmount() {
    // Setup
    Opportunity renewal = new Opportunity(StageName = 'Prospecting', Amount = 4999);

    TriggerOrchestrator.mock().beforeUpdateFor(OpportunityForecastPopulator.class).with(renewal, new Opportunity(StageName = 'Prospecting', Amount = 10000));

    // Test
    TriggerOrchestrator.runTestFor(new OpportunityForecastPopulator());

    // Verify
    Assert.areEqual('Omitted', renewal.ForecastCategoryName, 'The forecast category should be omitted.');
}
```

:::

- **Assert on your own rows.** The handler gets the same instances, so the fields a Populator set and the errors a Validator added are on them after the run.
- **The predicate, the add-ons and the Finalizer run too.** A row the predicate rejects is skipped, as in a real save.
- **Mock the class you run.** `beforeInsertFor(X.class)` pairs with `runTestFor(new X())` by class name. Without a mock, `runTestFor` throws a `TriggerTypes.TriggerLibException` that names the class, and nothing runs.
- **Rows get Ids where the context has them.** In after insert, after undelete and both delete contexts, a row without an Id gets a fake one. In the update contexts, the new and the old row share one Id. Objects without an `Id` field, such as platform events, keep their rows as they are.
- **Queue several contexts before the first run.** Each `runTestFor` takes the next context queued for the class, and the last one stays for every later call.

## Parents {#parents}

Pass the parents with `withParent`. The library's parent query returns them:

```apex
@IsTest
static void writeOnAfterInsertWithActiveAccountOwner() {
    // Setup
    User jane = new User(Id = TriggerTypes.RandomIdGenerator.get(User.SObjectType), IsActive = true);
    Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), OwnerId = jane.Id, Owner = jane);
    Contact doe = new Contact(LastName = 'Doe', AccountId = acme.Id);

    TriggerOrchestrator.mock().afterInsertFor(ContactOwnerAlignmentWriter.class).with(doe).withParent(Contact.AccountId, acme);

    // Test
    TriggerOrchestrator.runTestFor(new ContactOwnerAlignmentWriter());

    // Verify
    Contact updated = (Contact) TriggerOrchestrator.mock().retrieveResultsFor(ContactOwnerAlignmentWriter.class).updatesOf(Contact.SObjectType).records()[0];
    Assert.areEqual(jane.Id, updated.OwnerId, 'The contact should get the account owner.');
}
```

- **Give each parent the Id the row's lookup holds.** Each row picks its own parent by that Id.
- **Nest a grandparent** inside the parent, as `Owner` above.
- **Pass the old parents too for a PriorParentQuery.** Set the lookup on the old row and pass both parents, such as `withParent(Account.OwnerId, new List<User>{ newOwner, oldOwner })`.
- **Parents of one type share one mock.** Each lookup still picks its parent by Id, so two lookups to Account work side by side.
- **One list for a polymorphic lookup.** Pass the parents of every object together, such as `withParent(Task.WhatId, new List<SObject>{ acme, renewal })`. Each comes back from the query of its own object.
- **No query reaches the org.** In after insert, after update and after undelete, parents are normally read through one query on the saved rows. `runTestFor` mocks that query too, so every parent comes from `withParent`.

## Related Records {#related}

Pass the rows of a RelatedQuery provider with `withRelated`, under the name the handler gives the provider. For the [AccountColdRatingValidator](/guide/related-query#example):

```apex
@IsTest
static void addErrorOnBeforeUpdateWithOpenOpportunity() {
    // Setup
    Account acme = new Account(Id = TriggerTypes.RandomIdGenerator.get(Account.SObjectType), Rating = 'Cold');
    Opportunity renewal = new Opportunity(AccountId = acme.Id);

    TriggerOrchestrator.mock()
        .beforeUpdateFor(AccountColdRatingValidator.class)
        .with(acme, new Account(Id = acme.Id, Rating = 'Warm'))
        .withRelated('openOpportunities', renewal);

    // Test
    TriggerOrchestrator.runTestFor(new AccountColdRatingValidator());

    // Verify
    Assert.isTrue(acme.hasErrors(), 'The account with an open opportunity should be rejected.');
}
```

- **The provider's `query` doesn't run.** Its rows come from `withRelated`, so an inline `[SELECT …]` works too.
- **`keyOf` still runs.** Each row is stored under the key it returns, so set the fields `keyOf` reads, such as `AccountId` above.
- **Pass several rows in a list, or call `withRelated` again.** Calls with the same name add up.
- **Pass an empty list for a provider that finds nothing.** For example, `withRelated('openOpportunities', new List<Opportunity>())`.
- **A provider without `withRelated` queries for real.** An inline `[SELECT …]` then reads the test's own data, which is empty unless the test inserts records.

## Writers and Dispatchers {#writers}

`runTestFor` mocks the shared unit of work, so nothing reaches the database. Read what the Writers registered with `TriggerOrchestrator.mock().retrieveResultsFor(…)`:

```apex
@IsTest
static void writeOnAfterInsertWithCustomer() {
    // Setup
    Account acme = new Account(Name = 'Acme', Type = 'Customer - Direct');

    TriggerOrchestrator.mock().afterInsertFor(AccountWelcomeTaskWriter.class).with(acme);

    // Test
    TriggerOrchestrator.runTestFor(new AccountWelcomeTaskWriter());

    // Verify
    Task onboardingCall = (Task) TriggerOrchestrator.mock().retrieveResultsFor(AccountWelcomeTaskWriter.class).insertsOf(Task.SObjectType).records()[0];
    Assert.areEqual(acme.Id, onboardingCall.WhatId, 'The task should be linked to the account.');
    Assert.areEqual('Onboarding call - Acme', onboardingCall.Subject, 'The task should name the account.');
}
```

- **The shared and the automatic unit are both mocked.** Both commit under the identifier `'triggerUow'`, which `runTestFor` mocks before the handler runs. A ContinueOnError Writer gets the automatic unit.
- **Pass `retrieveResultsFor` the class you mocked.** Without a queued context for it, it throws a `TriggerTypes.TriggerLibException`. `insertsOf`, `updatesOf`, `upsertsOf`, `deletesOf` and `eventsOf` return a DML Lib `DML.OperationResult` for one object type, whose `records()` lists the records in registration order. A skipped or bypassed handler leaves the list empty. `undeletesOf` and `mergesOf` stay empty: the unit of work has no undelete or merge.
- **The results add up over the test method.** Every mocked run in the method adds to them, and `retrieveResultsFor` returns them all, whichever mocked class you pass.
- **Assert field by field.** Check each field you expect in its own `Assert`, instead of comparing a whole record. A whole-record comparison also has to match fields the handler doesn't set, such as the Id, and its failure doesn't say which field is wrong.
- **A failing commit.** Call `DML.mock('triggerUow').exceptionOnInserts()`, or another `exceptionOn…` method, before `runTestFor`. The commit then throws a `DmlException`. A ContinueOnError Writer reports it to the Logger instead.
- **OwnUnitOfWork.** `runTestFor` doesn't mock the unit that `ownUnitOfWorkOn<Ctx>()` returns. Mock it under its identifier with `DML.mock('<your identifier>').allDmls()`, and read it with `DML.retrieveResultFor('<your identifier>')`. A Dispatcher that writes through DML Lib works the same way.
- **Dispatchers.** `Limits.getQueueableJobs()` counts the jobs a Dispatcher enqueued. The jobs run when the test method ends, so mock their callouts with `Test.setMock`.

## Registration Tests {#registration}

A `TriggerHandler__mdt` record whose class can't be found fails every save in its context. Test that the deployed records resolve:

```apex
@IsTest
static void handlerRecordsResolve() {
    // Setup
    List<String> missingClasses = new List<String>();

    // Test
    for (TriggerHandler__mdt handlerRecord : [SELECT ApexClassName__c FROM TriggerHandler__mdt]) {
        if (Type.forName(handlerRecord.ApexClassName__c.trim()) == null) {
            missingClasses.add(handlerRecord.ApexClassName__c);
        }
    }

    // Verify
    Assert.areEqual(new List<String>(), missingClasses, 'Every registered class should exist.');
}
```

## Mock the Metadata and the Logger {#mock-metadata}

Mock the bypass metadata and the Logger search before anything refers to `TriggerOrchestrator`, so before `TriggerOrchestrator.mock()`. Otherwise the org's deployed bypass records and its real Logger apply to your test:

::: code-group

```apex [Isolated]
SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>());
SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());
```

```apex [Handler record]
TriggerObject__mdt contactSetting = new TriggerObject__mdt(Id = TriggerTypes.RandomIdGenerator.get(TriggerObject__mdt.SObjectType), ObjectAPIName__c = 'Contact', Bypass__c = false);
TriggerHandler__mdt populatorBypass = new TriggerHandler__mdt(ApexClassName__c = 'ContactEmailNormalizationPopulator', Bypass__c = true, BeforeInsert__c = contactSetting.Id);

SOQL.mock('TriggerObject__mdt').thenReturn(new List<TriggerObject__mdt>{ contactSetting });
SOQL.mock('TriggerHandler__mdt').thenReturn(new List<TriggerHandler__mdt>{ populatorBypass });
SOQL.mock('ApexTypeImplementor').thenReturn(new List<ApexTypeImplementor>());
```

:::

- **A metadata bypass.** Return `new TriggerObject__mdt(ObjectAPIName__c = 'Account', Bypass__c = true)` instead of the empty list.
- **A permission bypass.** Fill `BypassPermission__c` on the mocked record and call `TriggerOrchestrator.mock().permission(…)` with the same name. It changes only the library's check: `FeatureManagement.checkPermission` in your own code still gives the real answer.
- **Handler records.** Mock `'TriggerHandler__mdt'` too, with plain constructors. A record's single context field, such as `BeforeInsert__c`, holds the Id of the mocked `TriggerObject__mdt` record, so give that record an Id. A class in several contexts gets a record per context. The list order is the run order, since a mock ignores `Order__c`.
- **`'TriggerObject__mdt'` alone isolates a test.** The org's handler records name its own object records, so none of them matches a mocked one. With the `btcdev` package, the mock keys stay unprefixed.
- **An Apex bypass.** Call `TriggerOrchestrator.bypass().handler(…)` or `.sObject(…)` before `runTestFor`.
- **A Logger.** Set `TriggerOrchestrator.triggerLogger.logger` to a class of your own that collects the errors. Use it to test ContinueOnError. This works only with the source: the `btcdev` package does not expose `triggerLogger` to your tests.

## Without Mocks {#integration}

Save real records with DML. The trigger fires and runs every handler registered for the object, as in production:

```apex
@IsTest
static void insertWithAnnualRevenue() {
    // Setup
    Account acme = new Account(Name = 'Acme', AnnualRevenue = 5000000);

    // Test
    insert acme;

    // Verify
    Assert.areEqual('Hot', [SELECT Rating FROM Account WHERE Id = :acme.Id].Rating, 'The rating should be Hot.');
}
```

- **Query what the handlers did.** The save copies only the new Id back to your row, not the fields the handlers set. Writers commit for real, so query their records too. `retrieveResultsFor` doesn't apply here: no context is mocked, so it throws.
- **Everything on the object runs.** Other handlers, validation rules, flows and the platform's own checks run too. Switch off the handlers you don't want with `TriggerOrchestrator.bypass().handler(…)`.
- **Insert the setup data with the trigger off.** Call `TriggerOrchestrator.bypass().sObject(…)` before the setup DML, then `TriggerOrchestrator.bypass().clear()` before the save you test.
- **It shows what a mocked run can't.** 200-record chunks, real nested saves, the platform's validation and read-only rows in the after contexts. A mocked run hands the handler your own rows: `record.put(…)` in after insert and after update throws as in a real save, but a write through `getNewSObject()` in an after context passes the mocked run and fails a real save.
- **Keep at least one per trigger.** Mocked runs never fire the trigger, and a trigger without test coverage can't be deployed to production.
- **Keep them in their own test classes,** such as `AccountTriggerTest`, apart from the `<Handler>Test` classes.
