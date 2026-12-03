# Trigger Lib top feature requests

Twelve feature requests in the repository's issue template, most needed first. Each `##` heading is an issue title, and the text under it is the issue body.

---

## 1. Bypass by custom permission

**Is your feature request related to a problem? Please describe.**
An integration user or a data load often has to skip a handler that every other user still needs. None of the three existing switches does that without code:

- `Bypass__c` on `TriggerObject__mdt` and `TriggerHandler__mdt` switches the handlers off for every user while it is checked.
- `TriggerOrchestrator.bypass()` needs Apex in the same transaction. Data Loader and external integrations have none.
- The Bypassable add-on can check a custom permission. The bypass guide says "There is no per-user bypass." and shows that check in code. It is one method per handler and per context, or one check in the orchestrator's handler list for a whole context, and a deployment each time another handler has to be skippable:

```java
public with sharing class AccountCreditValidator implements BeforeUpdate.Validator, BeforeUpdate.Bypassable {
    public Boolean bypassOnBeforeUpdateWhen() {
        return FeatureManagement.checkPermission('Bypass_Account_Credit');
    }

    public Boolean addErrorOnBeforeUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChanged(Account.AnnualRevenue) && record.greaterThan(Account.AnnualRevenue, 10000000);
    }

    public void addErrorOnBeforeUpdate(TriggerTypes.RejectableUpdateRecord record) {
        record.addError(Account.AnnualRevenue, 'Annual revenue above 10,000,000 needs an approval.');
    }
}
```

**Describe the solution you'd like**
A text field `BypassPermission__c` on `TriggerObject__mdt` and `TriggerHandler__mdt` that holds the API name of a custom permission. When the running user has the permission, the record acts as if `Bypass__c` were checked: the object record skips the whole run, and the handler record skips its class in its context. The handler needs no code for it, and it works under `run(orchestrator)` and under `runFromMetadata()`.

```xml
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label>AccountCreditValidator Before Update</label>
    <protected>false</protected>
    <values>
        <field>ApexClassName__c</field>
        <value xsi:type="xsd:string">AccountCreditValidator</value>
    </values>
    <values>
        <field>BeforeUpdate__c</field>
        <value xsi:type="xsd:string">Account</value>
    </values>
    <values>
        <field>BypassPermission__c</field>
        <value xsi:type="xsd:string">Bypass_Account_Credit</value>
    </values>
    <values>
        <field>Order__c</field>
        <value xsi:type="xsd:double">10</value>
    </values>
</CustomMetadata>
```

**Additional context**
- Salesforce's [Record-Triggered Automation decision guide](https://architect.salesforce.com/docs/architect/decision-guides/guide/record-triggered) calls a bypass "not an optional feature, but a core operational requirement" and says: "The modern, scalable standard for implementing bypass logic is custom permissions." For an Apex trigger framework it describes this very field: the handler metadata "should include a text field, for example, BypassPermission__c", checked with `FeatureManagement.checkPermission()`.
- The same guide notes that a bypass through a permission set can be granted "temporarily with a specific expiration date/time". A bypass for a data load then ends on its own. The `Bypass__c` checkbox stays on until someone unchecks it.
- When every record names the same permission, that permission is a bypass for all handlers at once.
- Other frameworks: [Trigger Actions Framework](https://github.com/mitchspano/trigger-actions-framework/blob/main/docs/site/bypass-mechanisms.md) has `Bypass_Permission__c` and `Required_Permission__c` on its object and action records, MyTriggers checks a `bypassMyTriggers` permission for the handlers that allow it, NPSP and EDA have `Usernames_to_Exclude__c` on each handler row, and apex-recipes has per-user `Disabled_For__mdt` records.
- IdeaExchange has an idea for the data-load case: [Disable Trigger and Validation Rules while running dataloader operation](https://ideas.salesforce.com/s/idea/a0B8W00000GdjOOUAZ/disable-trigger-and-validation-rules-while-running-dataloader-operation).
- The check is `FeatureManagement.checkPermission(name)`, once per user and permission name per transaction. The user is part of the key because a test can switch users with `System.runAs`.
- Only a well-formed API name may reach `FeatureManagement.checkPermission`. A name with a space, an empty name or a namespace without a name ends the transaction with an internal error that `try`/`catch` cannot catch. A validation rule on the field keeps such values out.
- Bypassable stays for conditions that are not permissions, such as a feature flag or `System.isBatch()`.
- A possible follow-up is `RequiredPermission__c`: run the handler only for users who have a permission, for a pilot rollout.

---

## 2. Recursion counts that survive a partial-save retry

**Is your feature request related to a problem? Please describe.**
When a save allows partial success and one record fails, the platform rolls the chunk back and fires the triggers again for the records that are left, in the same transaction. Partial success is what `Database.update(records, false)` asks for, and what API clients such as Data Loader get by default. Static variables keep their values between the attempts, and the library keeps its run counts in a static counter, per handler, context and record.

So the retry starts with the counts of the attempt that was rolled back. A handler whose RecursionGuard returns 1 finds every remaining record at its cap and skips it:

```java
public with sharing class OpportunityCustomerWriter implements AfterUpdate.Writer, AfterUpdate.RecursionGuard {
    public Integer maxRunsPerRecordOnAfterUpdate() {
        return 1;
    }

    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChangedTo(Opportunity.StageName, 'Closed Won');
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        Opportunity wonOpportunity = (Opportunity) record.getNewSObject();

        unitOfWork.toUpdate(new Account(Id = wonOpportunity.AccountId, Type = 'Customer - Direct'));
    }
}
```

```java
List<Database.SaveResult> results = Database.update(opportunities, false);
```

With 200 opportunities of which one fails a validation rule, 199 are saved as Closed Won and no account is updated. Nothing fails. The Logger, if there is one, gets 199 "reached the recursion depth" errors for records that never recursed. Without a RecursionGuard no record is skipped, but the rolled-back attempts still count toward the depth of 3.

**Describe the solution you'd like**
A retry should start from the counts each record had before the statement began. There is no API change: with the handler above, the same save updates 199 accounts and logs nothing.

**Additional context**
- The platform's rule, from the Apex Developer Guide ([Bulk DML Exception Handling](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_dml_bulk_exceptions.htm), [Triggers and Order of Execution](https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_triggers_order_of_execution.htm)): the platform makes up to three attempts, "triggers are refired on this subset of records", and "Because these trigger invocations are part of the same transaction, static class variables that are accessed by the trigger aren't reset."
- The same guide says: "During the second and third attempts, governor limits are reset to their original state before the first attempt." Measured in an org: the retry is per chunk of 200 records, and a retried update starts with the same limit counters as the failed attempt and with a subset of its record Ids. A later chunk of the same statement has the same counters but other Ids, and a separate save has higher counters. A retried insert cannot be recognised that way: its records have no Ids in before insert and get new Ids in after insert.
- The RecursionGuard page says the count "never resets during the transaction". A rolled-back attempt is the one case in which it should.
- Five example handlers in this repository return 1 from `maxRunsPerRecordOn<Ctx>()`, among them `OpportunityAccountTypeWriter` and `AccountAddressCascadeWriter`.
- Other frameworks have the same gap. [salesforce-trigger-framework](https://github.com/dschach/salesforce-trigger-framework#max-loop-count) documents that each chunk and each retry counts toward its loop limit. A Stack Exchange question asks whether the `Request` class reveals the retry, through its request Id or quiddity. The answer is "Sadly NO … It would be nice if there were a Request.getCurrent().isBulkDmlRetry() method" ([401028](https://salesforce.stackexchange.com/q/401028)).
- It needs a test with real DML: `Database.update(records, false)` with one record that fails.

---

## 3. ParentQuery on polymorphic lookups

**Is your feature request related to a problem? Please describe.**
ParentQuery assumes that a lookup points to one object. It takes the parent object from `lookupField.getDescribe().getReferenceTo()[0]`, and a polymorphic lookup has several: `Group` and `User` for `OwnerId` on Case, Lead and every custom object that a queue can own, `Contact` and `Lead` for `Task.WhoId`, and a long list for `WhatId`. Only the first one is used. The ParentFields page states the result: "For `WhatId`, `WhoId` or an `OwnerId` that can hold a queue, some parents come back null. In after insert, after update and after undelete, a field outside the `Name` object makes the query fail."

```java
public with sharing class CaseActiveOwnerValidator implements BeforeUpdate.Validator, BeforeUpdate.ParentQuery {
    public Map<SObjectField, TriggerTypes.ParentFields> queryParentsOnBeforeUpdate() {
        return new Map<SObjectField, TriggerTypes.ParentFields>{ Case.OwnerId => TriggerTypes.ParentFields.with(User.IsActive) };
    }

    public Boolean addErrorOnBeforeUpdateWhen(TriggerTypes.UpdateRecord record) {
        if (!record.isChanged(Case.OwnerId)) {
            return false;
        }

        User owner = (User) record.getNewParent(Case.OwnerId);

        return owner != null && !owner.IsActive;
    }

    public void addErrorOnBeforeUpdate(TriggerTypes.RejectableUpdateRecord record) {
        record.addError(Case.OwnerId, 'The new owner is inactive.');
    }
}
```

- In the before contexts and for prior parents, the library queries the first object only. For `Case.OwnerId` that is `Group`, which has no `IsActive` field, so the parent query fails and every save that changes the owner fails with it. When the declared fields also exist on `Group`, such as `Name` or `Email`, nothing fails and every user-owned case gets `null`.
- In after insert, after update and after undelete, parents are read through the trigger object's relationship fields, and a polymorphic relationship exposes only the fields of the `Name` object.
- In a test, `withParent(Case.OwnerId, user)` files the mock under the first object as well, so a mocked run does not behave like the real save.

So no declaration reads a user's fields through the owner of a case, a lead or a custom object.

**Describe the solution you'd like**
Let a declaration name the parent object:

```java
public Map<SObjectField, TriggerTypes.ParentFields> queryParentsOnBeforeUpdate() {
    return new Map<SObjectField, TriggerTypes.ParentFields>{ Case.OwnerId => TriggerTypes.ParentFields.of(User.SObjectType).with(User.IsActive) };
}
```

- `record.getNewParent(Case.OwnerId)` returns the `User`, or `null` when a queue owns the case.
- A lookup can declare several objects, and the handler checks the result with `instanceof`:

```java
Task.WhatId => TriggerTypes.ParentFields.of(Account.SObjectType).with(Account.Type).of(Opportunity.SObjectType).with(Opportunity.StageName)
```

- `withParent` mocks under the object of the record it is given.
- A declaration without `of(...)` behaves as today.

**Additional context**
- In the source, `ParentLoader.queryParents` and `MockedContext.addParents` in `TriggerOrchestrator.cls` read `getReferenceTo()[0]`.
- An Id knows its object (`Id.getSObjectType()`), so the parent Ids of a polymorphic lookup can be grouped by object, and each declared object queried once.
- The README's own Writer reads the owner through `Account.OwnerId`. That works because a queue cannot own an account. The same handler on a case, a lead or a custom object does not.

---

## 4. Mock related records and isolate mocked runs

**Is your feature request related to a problem? Please describe.**
`TriggerOrchestrator.runTestFor(...)` runs a handler without a trigger. With `withParent(...)` and `DML.mock('triggerUow')` the test needs no parent query and no DML. Two parts of the run still read the org:

1. RelatedQuery providers. The testing guide says: "An inline `[SELECT …]` cannot be mocked. It reads the test's own data, which is empty unless the test inserts records." A handler with a provider is tested either with inserted records, which is what a mocked run is meant to avoid, or after its provider is rewritten with SOQL Lib, whose queries can be mocked.
2. Configuration and the Logger. The first reference to `TriggerOrchestrator` reads the org's `TriggerObject__mdt` and `TriggerHandler__mdt` records and finds the org's Logger. A bypass record in the org switches a handler off inside its own unit test, and the real Logger receives the test's errors. Keeping the org out takes `SOQL.mock(...)` lines for the metadata and the Logger before anything refers to `TriggerOrchestrator`, in every test. With the `btcdev` package a test cannot set the Logger directly, because `triggerLogger` is not visible to it. What is left is a mock of the `ApexTypeImplementor` query.

**Describe the solution you'd like**

```java
@IsTest
static void writeOnAfterUpdateWithOpenCase() {
    // Setup
    Account acme = new Account(Id = new TriggerTypes.RandomIdGenerator().get(Account.SObjectType), Type = 'Former Customer');
    Case openCase = new Case(Id = new TriggerTypes.RandomIdGenerator().get(Case.SObjectType), AccountId = acme.Id);

    DML.mock('triggerUow').allDmls();

    TriggerOrchestrator.mock()
        .afterUpdateFor(AccountFormerCustomerCaseWriter.class)
        .with(acme, new Account(Type = 'Customer - Direct'))
        .withRelated('openCases', new List<Case>{ openCase });

    // Test
    TriggerOrchestrator.runTestFor(new AccountFormerCustomerCaseWriter());

    // Verify
    Case closedCase = (Case) DML.retrieveResultFor('triggerUow').updatesOf(Case.SObjectType).records()[0];
    Assert.areEqual('Closed', closedCase.Status, 'The open case should be closed.');
}
```

- `withRelated(providerName, rows)` on the seven `…Mockable` interfaces. The provider's `query` is not called, and the rows are grouped with the provider's own `keyOf`.
- A mocked run reads no org metadata and no org Logger unless the test asks for them. `SOQL.mock('TriggerObject__mdt')` and `SOQL.mock('TriggerHandler__mdt')` keep working for tests of bypass and registration records.
- `TriggerOrchestrator.mock().logger(logger)` sets the Logger of the test, with the source and with the package.

**Additional context**
- `AccountFormerCustomerCaseWriter` and its `openCases` provider are the example from the Queries guide.
- With both changes a handler test needs no inserted record, no rewrite of the provider and no setup lines whose only job is to keep the org out.
- Users of other frameworks ask for the same isolation. Trigger Actions Framework users wanted tests that ignore the org's metadata ([#137](https://github.com/mitchspano/trigger-actions-framework/issues/137), [#202](https://github.com/mitchspano/trigger-actions-framework/issues/202)) and were pointed to subclassing a test-visible selector. nebula-core exposes its metadata mock as `global`.

---

## 5. Name the handler and the record when the shared unit of work fails to commit

**Is your feature request related to a problem? Please describe.**
Writers register DML on the shared unit of work, and the library commits it after the last handler. When that commit fails, the failure is cut off from its cause:

- The error is the DML error of another object, for example a validation rule on Task. Nothing says which Writer of the run registered that row, or for which trigger record.
- The Logger never sees it. The docs say: "A failed shared commit fails the save. ContinueOnError does not apply, and `TriggerOrchestrator.Logger` never sees it."
- Every record of the chunk fails, also in a partial-success save in which one registration was bad.

```java
public with sharing class AccountOnboardingTaskWriter implements AfterInsert.Writer {
    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.startsWith(Account.Type, 'Customer');
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toInsert(new Task(WhatId = record.getId(), Subject = 'Onboarding call', ActivityDate = Date.today()));
    }
}
```

```java
List<Database.SaveResult> results = Database.insert(accounts, false);
```

When a validation rule on Task rejects the task of one account out of 200, all 200 accounts fail, each with the Task's message.

**Describe the solution you'd like**
The shared unit of work remembers, for every registered row, the Writer and the trigger record whose action registered it. When a row fails at the commit:

- The error is added to that trigger record, with the handler's name in front: `AccountOnboardingTaskWriter: <DML message>`. An all-or-none save then names the handler and the record. A partial-success save fails only that record: in the example, one account fails and 199 are saved with their tasks.
- The Logger receives an `Error` whose `getHandlerName()` is the Writer and whose `getRecordIds()` holds that record.

**Additional context**
- A Writer with OwnUnitOfWork or ContinueOnError already has half of this: its unit commits inside its own turn, so a failure is logged under its name. The shared unit is the default.
- DML Lib already returns what this needs: `allowPartialSuccess()` and, for each row, `RecordResult.record()`, `isSuccess()` and `errors()`. A `DML.Logger` sees the failed operation, but not the handler.
- A row merged from two registrations (`combineOnDuplicate`) belongs to both handlers.
- The automatic unit of a ContinueOnError Writer has a related gap. The docs say: "If the commit itself fails, statements that already ran stay: there is no savepoint." DML Lib's `commitTransaction()` sets a savepoint and rolls back on a failure. It cannot be combined with partial success.
- Trigger Actions Framework does the naming part for Flow actions: a failed flow becomes an error on the record that starts with the flow's name.

---

## 6. Handler metrics for the Logger

**Is your feature request related to a problem? Please describe.**
When a save is slow, or an object keeps running into `Apex CPU time limit exceeded` or `Too many SOQL queries: 101`, the question is which handler spends the budget. The library is the one place that knows where each handler starts and ends, but it reports only exceptions. Debug logs do not know handler boundaries. A `LimitException` cannot be caught, so the time to find an expensive handler is before the limit is hit, in the saves that still succeed.

**Describe the solution you'd like**
An optional interface next to `Logger`. A Logger class that also implements it receives one measurement for each handler in each run: how many records came in, how many qualified, and what the handler's turn cost, with the parent and related queries it caused. When no class implements it, nothing is measured.

```java
public interface Monitor {
    void monitor(TriggerOrchestrator.Measurement measurement);
}

public interface Measurement {
    String getHandlerName();
    SObjectType getSObjectType();
    System.TriggerOperation getOperation();
    Integer getRecordCount();
    Integer getQualifiedRecordCount();
    Integer getCpuTime();
    Integer getQueries();
    Integer getQueryRows();
    Integer getDmlStatements();
    Integer getDmlRows();
}
```

```java
public void monitor(TriggerOrchestrator.Measurement measurement) {
    if (measurement.getCpuTime() > 1000 || measurement.getQueries() > 5) {
        this.expensiveTurns.add(measurement);
    }
}
```

**Additional context**
- One more measurement for the commit of the shared unit of work. It runs the nested triggers and is often the largest cost.
- The same rule as for `log()`: buffer in `monitor()` and write in `flush()`.
- It cannot report the transaction that dies on a limit: after a `LimitException` neither `log()` nor `flush()` runs. It shows which handlers are close to the limit in the saves before that.
- The cost is a handful of `Limits` reads per handler per run, and only when a Monitor exists.
- A Monitor could also be told which handlers a bypass skipped, as an audit trail of bypass use.
- Demand elsewhere: Trigger Actions Framework has an open discussion ([#176](https://github.com/mitchspano/trigger-actions-framework/issues/176), "Show Limits feature") and an open pull request for it ([#182](https://github.com/mitchspano/trigger-actions-framework/pull/182)), both without a maintainer reply. salesforce-trigger-framework has `showLimits()`. On Stack Exchange, [How to track CPU time of specific classes instantiated from a trigger handler](https://salesforce.stackexchange.com/q/292630) is answered only with log analysis.
- Salesforce's [Well-Architected guidance](https://architect.salesforce.com/docs/architect/well-architected/guide/reliability.html) asks teams to target 70% of governor limits. A team can keep that budget only when it knows who spends it.

---

## 7. Guard rails for read-only rows, per-record async calls and classes that never run

**Is your feature request related to a problem? Please describe.**
SOQL or DML in a predicate or an action already fails the save with a clear message. Four mistakes of the same kind still pass, or fail far from their cause:

1. `record.put(...)` in an after context. After insert and after update use the same record interfaces as the before contexts, so it compiles. A real save throws `System.FinalException: Record is read-only`. A mocked run passes, because its rows are plain SObjects.
2. `unitOfWork.toUpdate(record.getNewSObject())`. Registering the trigger row itself fails only at the commit, with the platform's `System.SObjectException`. At the shared commit the handler's name is gone.
3. `System.enqueueJob`, a `@future` method, `Messaging.sendEmail` or a SOSL search in a predicate or a per-record action. They run once per record: the 51st qualifying record exceeds the limit of 50 queueable jobs. No guard names these calls. A call that counts neither as a DML statement nor as a SOQL query passes. A call that does is reported as DML, with the advice to register the work in the unit of work, which does not fit. Static analysis does not see the loop, because the loop is in the library.
4. A class that never runs, or runs only in part, with no warning: a class with only the context's `Handler` marker, a class with two roles of one context (only the first runs), and an add-on of a context in which the class has no role. A ParentQuery of the wrong context is ignored, and `getNewParent` returns `null`.

```java
public with sharing class OpportunityWonWriter implements AfterUpdate.Writer {
    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChangedTo(Opportunity.StageName, 'Closed Won');
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        record.put(Opportunity.NextStep, 'Send the contract');
        unitOfWork.toUpdate(record.getNewSObject());
        System.enqueueJob(new OpportunitySyncJob(record.getId()));
    }
}
```

**Describe the solution you'd like**
Each case throws a `TriggerTypes.TriggerLibException` that names the handler and the fix, in a real save and in a mocked run alike:

| Mistake | Message |
|---|---|
| `put` in an after context | `<Handler> called put in after update. Set the field in a before update Populator, or register an update in the unit of work.` |
| A trigger row in the unit of work | `<Handler> registered a trigger record in the unit of work. Register a new instance that holds the Id and the changed fields.` |
| A job, a future call, an email or a search per record | `<Handler> enqueued a job in writeOnAfterUpdate. Enqueue once, in a Dispatcher.` |
| A class with the marker only | `<Handler> implements AfterUpdate.Handler without a role.` |
| A class with two roles of one context | `<Handler> implements two roles in before update: Populator and Validator.` |
| An add-on of another context | `<Handler> implements BeforeInsert.ParentQuery but has no role in before insert.` |

**Additional context**
- `System.FinalException: Record is read-only` is one of the most viewed trigger questions on Salesforce Stack Exchange ([23922](https://salesforce.stackexchange.com/q/23922), 122,000 views).
- The calls of point 3 have counters of their own: `Limits.getQueueableJobs()`, `getFutureCalls()`, `getEmailInvocations()` and `getSoslQueries()`. Which of them also move `Limits.getDmlStatements()` is not documented and has to be measured.
- PMD's `OperationWithLimitsInLoop` finds email sends and job enqueues inside a `for` loop. Here the loop belongs to the library, so only a runtime guard can find them.
- The docs list several of these as rules to remember, for example "A class that implements only the context's `Handler` interface compiles and never runs" and "a class with two roles runs only as the first, and nothing warns you."
- A callout is a neighbour of point 1: it passes in a mocked run with `Test.setMock` and throws in a real save.

---

## 8. Change event and platform event triggers

**Is your feature request related to a problem? Please describe.**
Triggers on change events and platform events are `after insert` triggers, so `TriggerOrchestrator.run(...)` accepts them. But a handler gets the event as if it were a saved record:

- **Change events.** The Ids of the changed records, the kind of change and the list of changed fields are in the event's `ChangeEventHeader`. `record.getId()` and `records.getIds()` do not return those Ids, `isChanged` is not available in after insert, and an unchanged field is simply `null`. Handlers fall back to `getNewSObject()`, a cast and their own header parsing.
- **Failures.** In an event trigger, an uncaught exception stops the trigger, the rest of the batch is not processed, and what earlier handlers wrote stays committed. The code has to set a resume checkpoint or throw `EventBus.RetryableException`, and the platform moves the trigger to the error state after nine retries. The library logs and rethrows a RetryableException that a handler throws, and adds nothing of its own.
- **Batch size.** A batch holds up to 2,000 events, not 200.
- **Docs.** The docs have no page for event triggers, only scattered notes on platform events, and nothing on change events.

This matters because Salesforce recommends change event triggers for heavy follow-up work: "Perform resource-intensive business logic asynchronously in the change event trigger, and implement transaction-based logic in the Apex object trigger."

**Describe the solution you'd like**
A context for change events with a record that knows the header:

```java
trigger OpportunityChangeEventTrigger on OpportunityChangeEvent(after insert) {
    TriggerOrchestrator.run(new OpportunityChangeOrchestrator());
}
```

```java
public with sharing class OpportunityChangeOrchestrator implements TriggerOrchestrator.AfterChange {
    public List<AfterChange.Handler> afterChangeHandlers() {
        return new List<AfterChange.Handler>{ new OpportunityErpSyncDispatcher() };
    }
}
```

```java
public with sharing class OpportunityErpSyncDispatcher implements AfterChange.Dispatcher {
    public Boolean dispatchOnAfterChangeWhen(TriggerTypes.ChangeRecord record) {
        return record.isUpdate() && record.isChanged(Opportunity.StageName) && record.equals(Opportunity.StageName, 'Closed Won');
    }

    public void dispatchOnAfterChange(TriggerTypes.ChangeRecords records) {
        System.enqueueJob(new OpportunityErpSyncJob(records.getRecordIds()));
    }
}
```

- `TriggerTypes.ChangeRecord` has `isCreate()`, `isUpdate()`, `isDelete()`, `isUndelete()`, `isChanged(field)`, `getRecordIds()` and the value checks of the other record interfaces. Its `isChanged` reads the header, not an old row.
- For platform event triggers, an add-on that bounds the retries. When the handler throws, the library throws `EventBus.RetryableException` while the trigger's retry count is below the value. After that it logs the error and lets the batch go on:

```java
public interface RetryOnError {
    Integer maxRetriesOnAfterInsert();
}
```

- A guide page for event triggers: the running user, batches of 2,000, what rolls back and what does not.

**Additional context**
- The quote is from the Change Data Capture Developer Guide. The [Record-Triggered Automation decision guide](https://architect.salesforce.com/docs/architect/decision-guides/guide/record-triggered) prefers this pattern to enqueueing from the record trigger, which it calls "a risky pattern, used only when Apex-provided control is needed … and CDC is not a viable option".
- From the Platform Events Developer Guide: "As long as the trigger hasn't exceeded the Apex execution-time limit, the DML operations that were carried out before the uncaught exception are committed and aren't rolled back", and "After the trigger is retried 9 times, it moves to the error state and stops processing new events."
- The limits of the pattern belong in the guide page: change events carry no old values, five objects can be enabled without an add-on, and the trigger runs as the Automated Process user by default.
- Open points: the trigger still arrives as `AFTER_INSERT`, so the library has to pick `AfterChange` from the object type, and `Error.getOperation()` stays `AFTER_INSERT`. `runFromMetadata()` needs an eighth context field on `TriggerHandler__mdt`. `RetryOnError` has a meaning only in an event trigger.
- Related to the open "Async Path" request (#19): a change event trigger is an after-commit path that needs no job from the record trigger.
- Other frameworks: Trigger Actions Framework passes the change event header to its Flow actions, and rflib retries the handlers of its retryable action events up to 8 times.

---

## 9. Clear a single bypass

**Is your feature request related to a problem? Please describe.**
`TriggerOrchestrator.bypass().clear()` is the only way to end a bypass, and it ends all of them. Code that bypasses one handler for one DML and clears in `finally` also removes the bypasses of its caller:

```java
TriggerOrchestrator.bypass().sObject(Contact.SObjectType);

AccountService.transferOwnership(accounts);

update contacts;
```

```java
public with sharing class AccountService {
    public static void transferOwnership(List<Account> accounts) {
        TriggerOrchestrator.bypass().handler(AccountOwnerTransferWriter.class);
        try {
            update accounts;
        } finally {
            TriggerOrchestrator.bypass().clear();
        }
    }
}
```

After the service call the Contact handlers run again, although the caller switched them off. A service that does not clear leaves its own bypass on for the rest of the transaction instead.

**Describe the solution you'd like**

```java
public interface Bypassable {
    Bypassable sObject(SObjectType sObjectType);
    Bypassable orchestrator(System.Type orchestrator);
    Bypassable handler(System.Type handler);
    void all();
    Bypassable clearFor(SObjectType sObjectType);
    Bypassable clearFor(System.Type handlerOrOrchestrator);
    void clear();
}
```

```java
TriggerOrchestrator.bypass().handler(AccountOwnerTransferWriter.class);
try {
    update accounts;
} finally {
    TriggerOrchestrator.bypass().clearFor(AccountOwnerTransferWriter.class);
}
```

`clearFor` ends that one bypass and leaves the others. `clear()` and `all()` keep their meaning. The name reads with the entry point: `bypass().clear()` clears every bypass, `bypass().clearFor(Contact.SObjectType)` clears the one for Contact.

**Additional context**
- Other frameworks can end one bypass: `clearBypass(name)` in [sfdc-trigger-framework](https://github.com/kevinohara80/sfdc-trigger-framework), in Trigger Actions Framework and in salesforce-trigger-framework. The last one adds `setBypass(name, desiredValue)` to put an earlier state back.
- No counting: a bypass that was set twice is ended by one `clearFor`. When caller and callee bypass the same handler, the callee's `clearFor` ends it for both. That keeps the bypass a plain set.
- `all()` is ended by `clear()` only.

---

## 10. Describe the handlers of an object

**Is your feature request related to a problem? Please describe.**
Under `runFromMetadata()`, what runs on an object is the sum of the `TriggerHandler__mdt` records that several packages can ship. To learn the order of one context, you collect its records from every package and sort them by `Order__c`. Whether a record can run at all shows only when a save fails: a misspelled `ApexClassName__c` throws "Handler class X was not found." for every save in that context. The testing guide asks each project to write its own test that loops over the records and calls `Type.forName`. There is no public way to ask the library what it would run.

**Describe the solution you'd like**

```java
public static List<TriggerOrchestrator.Registration> describe(SObjectType sObjectType)
public static List<TriggerOrchestrator.Registration> describe(Object orchestrator)

public interface Registration {
    System.TriggerOperation getOperation();
    Decimal getOrder();
    String getHandlerName();
    String getRole();
    Boolean isBypassed();
    String getProblem();
}
```

`describe` returns the handlers of every context in run order, as the library would build them, and runs none of them. `getProblem()` is `null`, or the reason why the registration cannot run: the class is not found, it does not implement the context, it cannot be created, it has no role, or it has two.

```java
@IsTest
static void accountRegistrationsCanRun() {
    for (TriggerOrchestrator.Registration registration : TriggerOrchestrator.describe(Account.SObjectType)) {
        Assert.isNull(registration.getProblem(), registration.getHandlerName() + ' should be able to run in ' + registration.getOperation() + '.');
    }
}
```

**Additional context**
- `describe(SObjectType)` is for an object whose trigger calls `runFromMetadata()`. `describe(Object orchestrator)` takes an orchestrator instance, as `run` does, and the order is the position in the list.
- `isBypassed()` reflects the metadata records, and a bypass permission if "Bypass by custom permission" is added.
- Uses: the registration test above, a look at the order from anonymous Apex before choosing an `Order__c`, the data source of a Setup component, and a check that an AI agent can run before it adds a handler.
- Flow has Flow Trigger Explorer for this view. Trigger Actions Framework shows the actions of an object in related lists, and two community projects build admin apps on top of it ([Admin Panel](https://github.com/shahrier/trigger-actions-adminpanel), [Explorer](https://github.com/dschibster/apex-trigger-actions-explorer)).

---

## 11. Validator in the after contexts

**Is your feature request related to a problem? Please describe.**
The Validator role exists in before insert, before update and before delete. Some rejections can only happen after the save:

- An undelete. There is no before undelete event, so after undelete is the only place to stop a record from coming back. `TriggerTypes.UndeleteRecord` has no `addError`.
- A rule about the saved state, such as "only one open renewal opportunity per account". The rows of the same chunk are in the database only after the save, so one query sees all of them.
- A rule on values the platform sets during the save, such as the Id or an auto-number.

Today such a rule is a Writer or a Dispatcher that calls `addError` on the trigger row (`record.getNewSObject().addError(...)`) and registers nothing. The role says the opposite of what the class does, and the library cannot check that a qualified record got its error.

**Describe the solution you'd like**
The Validator role in the four after contexts, with the same shape as in the before contexts:

```java
public interface Validator extends Handler {
    Boolean addErrorOnAfterUndeleteWhen(TriggerTypes.UndeleteRecord record);
    void addErrorOnAfterUndelete(TriggerTypes.RejectableUndeleteRecord record);
}
```

```java
public with sharing class ContactRestoreValidator implements AfterUndelete.Validator, AfterUndelete.ParentQuery {
    public Map<SObjectField, TriggerTypes.ParentFields> queryParentsOnAfterUndelete() {
        return new Map<SObjectField, TriggerTypes.ParentFields>{ Contact.AccountId => TriggerTypes.ParentFields.with(Account.Type) };
    }

    public Boolean addErrorOnAfterUndeleteWhen(TriggerTypes.UndeleteRecord record) {
        Account parentAccount = (Account) record.getNewParent(Contact.AccountId);

        return parentAccount != null && parentAccount.Type == 'Former Customer';
    }

    public void addErrorOnAfterUndelete(TriggerTypes.RejectableUndeleteRecord record) {
        record.addError('A contact of a former customer cannot be restored.');
    }
}
```

- After insert, after update and after delete reuse `RejectableInsertRecord`, `RejectableUpdateRecord` and `RejectableDeleteRecord`. After undelete needs a new `RejectableUndeleteRecord`.
- The same check as in the before contexts: a record that qualifies and gets no error throws a `TriggerTypes.TriggerLibException`.

**Additional context**
- An error added in after undelete stops the restore: tried in an org, the record stays in the Recycle Bin. The Apex Developer Guide describes `addError` only for insert, update and delete triggers.
- After undelete fires only for the records that are restored directly. A contact that comes back with its account fires no Contact trigger.
- The before contexts stay the first choice. The Apex Developer Guide says: "Users experience less of a delay in response time if errors are added to before triggers."
- Record-triggered flows have no after undelete trigger, so a rule on undelete has to be Apex.
- Stack Exchange: [Why there is no before-undelete event in Salesforce triggers?](https://salesforce.stackexchange.com/q/148273)

---

## 12. Match handlers by their full class name

**Is your feature request related to a problem? Please describe.**
The library takes a handler's name from `handler.toString()`, up to the colon. For an inner class that is the inner name alone. `bypass().handler(X.class)` and `bypass().orchestrator(X.class)` store `X.class.getName()`, which includes the outer class, and the namespace when there is one. So the two do not match for:

- An inner class. The docs say: "Top-level classes only. `handler(X.class)` and `orchestrator(X.class)` never match an inner class."
- Probably a class in a namespace. This comes from reading the code and still has to be tried in a namespaced org: `Type.getName()` returns `ns.X`, and the Logger discovery in the same class relies on that prefix, while the name from `toString()` appears to be `X`. `bypass().handler(X.class)` would then do nothing, without an error.

The short name has more effects. `SalesRules.RatingPopulator` and `ServiceRules.RatingPopulator` share one metadata bypass key, one recursion count, one mock queue and one name in the Logger. A handler that overrides `toString()` loses `bypass().handler(...)`, its `TriggerHandler__mdt` bypass under `run(orchestrator)` and its mocked context, and its recursion scope and Logger name become whatever the override returns.

```java
public with sharing class AccountRules {
    public with sharing class RatingPopulator implements BeforeInsert.Populator {
        public Boolean populateOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
            return record.isBlank(Account.Rating);
        }

        public void populateOnBeforeInsert(TriggerTypes.InsertRecord record) {
            record.put(Account.Rating, 'Warm');
        }
    }
}
```

```java
TriggerOrchestrator.bypass().handler(AccountRules.RatingPopulator.class);

insert accounts;
```

`RatingPopulator` still runs.

**Describe the solution you'd like**
A handler is identified by its full type name, such as `ns.AccountRules.RatingPopulator`, everywhere: in the Apex bypass, in the match with `ApexClassName__c`, in the recursion scope, in `Error.getHandlerName()` and in the mocks. With that, the snippet above skips `RatingPopulator`.

**Additional context**
- Under `runFromMetadata()` the type is already resolved from the record's `ApexClassName__c`, so its `getName()` is at hand.
- For a handler that an orchestrator creates, the runtime type name is available without `toString()`: a failed cast reports it in its message (`Invalid conversion from runtime type AccountRules.RatingPopulator to …`). The cost of one caught exception per handler has to be measured.
- Two changes for the changelog: `Error.getHandlerName()` becomes `AccountRules.RatingPopulator` for an inner class, and a bypass record that names an inner class by its short name (`RatingPopulator`, which the docs allow today) needs the full name or a fallback.
- Other frameworks met the same problem. sfdc-trigger-framework has an open request to key handlers by `Type` in place of the `toString()` name ([#41](https://github.com/kevinohara80/sfdc-trigger-framework/issues/41), raised for its CPU and heap cost) and an open pull request that caches the name and lets the constructor supply it ([#29](https://github.com/kevinohara80/sfdc-trigger-framework/pull/29)). In Apex Libra a handler toggle failed in a namespaced org, and its maintainer wrote that `toString()` "doesn't handle namespaces or inner classes" ([#25](https://github.com/pkozuchowski/Apex-Opensource-Library/issues/25)).
