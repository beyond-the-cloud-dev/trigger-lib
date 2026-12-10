---
description: How Writers insert, update, upsert, delete and publish platform events through TriggerTypes.UnitOfWork - registration, which unit a Writer gets, when it commits, and your own unit with DML Lib.
---

# Unit of Work

Every DML statement runs the automation of the records it saves, on the same transaction limits. So a Writer, in before delete and in the after contexts, does not run DML. It registers writes on [`TriggerTypes.UnitOfWork`](/1.2.0/api/unit-of-work), and the library commits them in bulk: one statement per operation and object type. Twenty Writers that each insert Tasks in one run cost a single insert.

## Which Unit a Writer Gets {#which-unit}

| The Writer implements | Its unit |
|---|---|
| OwnUnitOfWork | the unit its `ownUnitOfWorkOn<Ctx>()` returns |
| ContinueOnError, without OwnUnitOfWork | the automatic unit of work, set up like the shared one |
| neither | the shared unit of work of the run |

The shared unit of work is `new DML().combineOnDuplicate().systemMode().withoutSharing().identifier('triggerUow')`. Only Writers get a unit. A Dispatcher gets none.

## When It Commits {#when-it-commits}

- **The shared unit of work commits once per run,** after the last handler.
- **Any other unit commits right after its Writer,** when at least one record qualified. Later handlers can query its writes.
- **A failed shared commit fails the save.** ContinueOnError does not apply, and `TriggerOrchestrator.Logger` never sees it.
- **Statement order is fixed.** Inserts and upserts first, parents before children, then updates, deletes and event publishes. Handler order does not change it, and neither does the order inside one Writer: an update registered before an insert still runs after it.
- **Duplicates merge.** In the shared and automatic units, a second `toUpdate` or `toDelete` of the same Id merges into the first. Later fields win.
- **Loaded parents show the shared unit's updates.** A `toUpdate` on the shared unit of work also changes a parent that the run has loaded, so every later read in the run, in the same Writer or a later handler, sees the registered values, and increments add up. Only the fields the parent was loaded with change.
- **Writes that run at once can be overwritten.** A Dispatcher's DML and the commit of an own or automatic unit go to the database right away, and loaded parents don't show them. A value a Writer already registered on the shared unit is still committed last, over them. List those handlers before the Writers that read the same fields.

## Register Minimal Records {#minimal-records}

Register a new record that holds only the Id and the fields you change, not the parent you read or a record you queried.

```apex
Account parentAccount = (Account) record.getNewParent(Contact.AccountId);

// Avoid: registers the parent with every field it was loaded with
parentAccount.NumberOfEmployees += 1;
unitOfWork.toUpdate(parentAccount);

// Recommended: registers only the Id and the changed field
unitOfWork.toUpdate(new Account(Id = parentAccount.Id, NumberOfEmployees = parentAccount.NumberOfEmployees + 1));
```

- **Relationships and read-only fields throw.** A registered record is copied field by field into an earlier registration of the same Id and into a loaded parent. A parent record (`Owner.Name`), a subquery and a read-only field such as `Contact.Name` can't be copied, so that copy throws `System.SObjectException: Invalid field Owner for Account`.
- **Unchanged fields are written back.** Every field a queried record holds is saved, with the value it had when it was read.

More: [Register Minimal Records](https://dml.beyondthecloud.dev/architecture/registration#register-minimal-records) in DML Lib.

## Your Own Unit {#own-unit}

Implement OwnUnitOfWork to choose user mode, sharing, partial success or statement order:

```apex
public with sharing class OpportunityLossReviewWriter implements AfterUpdate.Writer, AfterUpdate.OwnUnitOfWork {
    public DML.Committable ownUnitOfWorkOnAfterUpdate() {
        return new DML().userMode().allowPartialSuccess().identifier('OpportunityLossReviewWriter');
    }

    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChangedTo(Opportunity.StageName, 'Closed Lost');
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        Opportunity lostOpportunity = (Opportunity) record.getNewSObject();

        unitOfWork.toInsert(new Task(WhatId = lostOpportunity.Id, OwnerId = lostOpportunity.OwnerId, Subject = 'Loss review'));
    }
}
```

- **Register as usual.** The action still gets the `unitOfWork` parameter.
- **A plain `new DML()` differs from the shared unit of work.** It runs in user mode and throws on a duplicate registration.
- **Your own order.** `new DML(List<DML.OperationType>)` runs operations in the listed order. Registering an operation the list leaves out throws.
- **Read results.** `DML.retrieveResultFor('<identifier>')` returns the results of every commit under that identifier in the transaction. With `allowPartialSuccess()`, failed rows do not throw, so read them there.

All settings: [DML Lib](https://dml.beyondthecloud.dev).

## Platform Events {#platform-events}

- **A Writer** calls `unitOfWork.toPublish(event)`. The publish runs inside the commit.
- **A Dispatcher** calls `EventBus.publish(events)`. It runs at once.
- **Publish Behavior decides delivery.** A Publish After Commit event rolls back with a failed save. A Publish Immediately event goes out even if the save fails.

## Without a Unit {#direct-dml}

- **Before insert and before update** allow no DML. Set fields with `put` in a Populator.
- **Predicates and actions** in before delete and the after contexts throw on DML. Register the work instead.
- **A Dispatcher** runs direct DML in its dispatch method, at its turn, before the commit after the last handler. A Finalizer may run DML too.
