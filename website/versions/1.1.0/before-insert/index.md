---
template: context
context: BeforeInsert
description: Before insert in Trigger Lib - set fields with a Populator or reject records with a Validator before new records are saved.
---

# BeforeInsert

Runs in **before insert**, before new records are saved.

## Roles {#roles}

- [Populator](/1.1.0/before-insert/populator): set, default or normalize fields on the new record.
- [Validator](/1.1.0/before-insert/validator): reject a record with an error message.

## Register {#register}

Implement `TriggerOrchestrator.BeforeInsert` on the orchestrator and return the handlers from `beforeInsertHandlers()`. List order is run order. The trigger must list `before insert` and call `TriggerOrchestrator.run(new ContactTriggerOrchestrator())`.

```apex
public with sharing class ContactTriggerOrchestrator implements TriggerOrchestrator.BeforeInsert {
    public List<BeforeInsert.Handler> beforeInsertHandlers() {
        return new List<BeforeInsert.Handler>{ new ContactPopulator(), new ContactValidator() };
    }
}
```


## Rules {#rules}

- **No Id yet.** `record.getId()` is null and `records.getIds()` is empty. Never key a map by the record Id here.
- **Lookups hold only the Id.** `((Contact) record.getNewSObject()).Account` is null. Declare a [ParentQuery](/1.1.0/before-insert/add-ons/parent-query) and read `record.getNewParent(Contact.AccountId)`.
- **One role per class.** A class that implements both roles runs only as a Populator. List Populators first, so Validators see the values they set.
- **Called per chunk.** `beforeInsertHandlers()` runs for every chunk of up to 200 records. Handlers created there start with empty instance fields each time; static fields last the whole transaction.

::: warning
No DML. If a handler runs DML or publishes an event, the library throws. Change other records from an [AfterInsert.Writer](/1.1.0/after-insert/writer).
:::
