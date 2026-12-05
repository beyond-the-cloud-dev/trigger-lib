---
template: role
context: AfterInsert
interface: Writer
description: Create, update or delete other records, or publish platform events, after insert through a unit of work that commits with the save.
---

# AfterInsert.Writer

Change other records or publish platform events after the insert, through a unit of work.

**Signature**

<!--@include: @/_parts/generated/after-insert/writer/signature.md-->

**Example**

::: code-group

<!--@include: @/_parts/generated/after-insert/writer/skeleton.md-->

<<< @/../examples/main/default/classes/account/after-insert/writer/AccountWelcomeTaskWriter.cls [Insert a record]

<<< @/../examples/main/default/classes/contact/after-insert/writer/ContactOwnerAlignmentWriter.cls [Update the inserted record]

:::

## Rules {#rules}

- **Register, don't run DML.** Call `toInsert`, `toUpdate`, `toUpsert`, `toDelete` or `toPublish` (platform events) on `unitOfWork`. DML in the predicate or the action throws.
- **By default, later handlers don't see your writes.** The shared unit of work commits after the last handler. A `toUpdate` of a loaded parent is the exception: later reads of that parent see it. With [OwnUnitOfWork](/after-insert/add-ons/own-unit-of-work) or [ContinueOnError](/after-insert/add-ons/continue-on-error), it commits right after this Writer.
- **Inserting the same object runs after insert again.** Insert contexts have no RecursionGuard. Only your predicate stops the chain.
- **Writer wins.** A class that also implements `AfterInsert.Dispatcher` runs only as a Writer.

::: warning
The row is read-only. `record.put(…)` throws, and the insert fails. To change the new record, register `toUpdate(new Contact(Id = record.getId(), …))`, which saves it again and runs the update triggers.
:::

## Test {#test}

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
    Assert.areEqual('Onboarding call - Acme', onboardingCall.Subject, 'The task subject should name the account.');
}
```
