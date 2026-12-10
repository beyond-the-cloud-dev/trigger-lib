---
description: Wire a Salesforce trigger to Trigger Lib - the one-line trigger that calls runFromMetadata(), the custom metadata records that register its handlers, run order, one class in several contexts, handler instances per chunk and the before to after handoff.
---

# Trigger & Registration

The trigger calls `TriggerOrchestrator.runFromMetadata()`. Custom metadata records register the handlers of each context and their run order.

## Trigger {#trigger}

```trigger [AccountTrigger.trigger]
trigger AccountTrigger on Account(before insert, after insert, before update, after update, before delete, after delete, after undelete) {
    TriggerOrchestrator.runFromMetadata();
}
```

- **List all seven events.** A context without handler records does nothing. Add handlers later without touching the trigger.
- **Put nothing else in the body.** Code next to `runFromMetadata()` ignores bypasses, and its errors never reach the Logger.
- **One trigger per object.** Salesforce does not guarantee the order of several triggers on one object.
- **Only inside a trigger.** Called anywhere else, `runFromMetadata()` throws a `TriggerTypes.TriggerLibException`.

## Handlers in Custom Metadata {#from-metadata}

The object needs one [`TriggerObject__mdt`](/1.2.0/api/custom-metadata#trigger-object) record. Each [`TriggerHandler__mdt`](/1.2.0/api/custom-metadata#trigger-handler) record registers one class in one context: the one whose field, such as `BeforeInsert__c`, names the object's record. These records register the before insert handlers of Account:

| `ApexClassName__c` | `BeforeInsert__c` | `Order__c` |
|---|---|---|
| `AccountParentDefaultsPopulator` | `Account` | 10 |
| `AccountRatingPopulator` | `Account` | 20 |
| `AccountShippingAddressPopulator` | `Account` | 30 |
| `AccountCustomerDataValidator` | `Account` | 40 |
| `AccountParentTypeValidator` | `Account` | 50 |

Create the records in Setup under **Custom Metadata Types → Manage Records**, or [deploy them](/1.2.0/api/custom-metadata#deploy) with the handlers.

- **The trigger never refers to the handlers.** They can live in packages that depend on the trigger's package.
- **Register classes that implement a role.** A class that implements only the context's `Handler` interface never runs.
- **One role per class.** A class that implements both roles of a context runs only as the first: Populator over Validator, Validator over Writer, Writer over Dispatcher.
- **The record decides the context.** The class runs only in the context its record names, and must implement it.
- **A record whose class can't run fails the save.** Test that every record resolves: see [Registration Tests](/1.2.0/guide/testing#registration).

## Handler Order {#order}

- **`Order__c` is run order** within each context, whatever the role. It is required. Lowest runs first, and ties run in class name order. Each handler finishes before the next one starts.
- **Later handlers see earlier changes.** Give Populators a lower `Order__c` than Validators.
- **Leave gaps,** such as 10, 20 and 30, so a new handler fits in between without renumbering.
- **Writers commit last.** By default, the Writers' DML commits once, after the last handler.

## One Class in Several Contexts {#one-class-several-contexts}

```apex
public with sharing class ContactBirthdateRangeValidator implements BeforeInsert.Validator, BeforeUpdate.Validator {
    private static final String MESSAGE = 'Birthdate must be in the past.';

    public Boolean addErrorOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        return this.isInFuture((Contact) record.getNewSObject());
    }

    public void addErrorOnBeforeInsert(TriggerTypes.RejectableInsertRecord record) {
        record.addError(Contact.Birthdate, ContactBirthdateRangeValidator.MESSAGE);
    }

    public Boolean addErrorOnBeforeUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChanged(Contact.Birthdate) && this.isInFuture((Contact) record.getNewSObject());
    }

    public void addErrorOnBeforeUpdate(TriggerTypes.RejectableUpdateRecord record) {
        record.addError(Contact.Birthdate, ContactBirthdateRangeValidator.MESSAGE);
    }

    private Boolean isInFuture(Contact contactRecord) {
        return contactRecord.Birthdate != null && contactRecord.Birthdate > Date.today();
    }
}
```

- **Method names carry the context**, so they never clash.
- **Register the class in each context.** Create a record per context, such as `ContactBirthdateRange_BeforeInsert` and `ContactBirthdateRange_BeforeUpdate`, each with its own `Order__c`.
- **Add-ons are per context too**, such as `BeforeInsert.ParentQuery` and `BeforeUpdate.ParentQuery`.
- **`bypass().handler(…)` covers every context.** A `TriggerHandler__mdt` record switches the class off only in its context. To skip one context on a condition, use that context's Bypassable.

## Instances per Chunk {#instances-per-chunk}

The library creates each registered class on every run: per context, per chunk and per nested run.

- **A public no-argument constructor.** The library creates the class with it, so keep it cheap and free of SOQL.
- **Instance fields reset** on every run.
- **Static fields last the whole transaction.**
- **A static "already ran" flag skips later chunks.** Gate the predicate on a change such as `isChanged` instead, or use RecursionGuard in the update contexts.

## Before to After Handoff {#before-after-handoff}

Stamp a decision on the record in a BeforeUpdate Populator. Let an AfterUpdate Writer or Dispatcher qualify on the stamp:

::: code-group

```apex [AccountHotRatingUpdatePopulator.cls]
public with sharing class AccountHotRatingUpdatePopulator implements BeforeUpdate.Populator {
    public Boolean populateOnBeforeUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChanged(Account.AnnualRevenue) && record.greaterThanOrEqualTo(Account.AnnualRevenue, 1000000);
    }

    public void populateOnBeforeUpdate(TriggerTypes.UpdateRecord record) {
        record.put(Account.Rating, 'Hot');
    }
}
```

```apex [AccountHotRatingTaskWriter.cls]
public with sharing class AccountHotRatingTaskWriter implements AfterUpdate.Writer {
    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChangedTo(Account.Rating, 'Hot');
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toInsert(new Task(WhatId = record.getId(), Subject = 'Call the account: its rating is now Hot'));
    }
}
```

:::

- **The stamp is saved with the record**, so `isChangedTo` sees it after the save.
- **Manual edits count too.** When only the Populator's decision should count, stamp a field users cannot edit.
