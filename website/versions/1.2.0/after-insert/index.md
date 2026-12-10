---
template: context
context: AfterInsert
description: After insert in Trigger Lib - write other records with a Writer or start async work with a Dispatcher after new records are saved.
---

# AfterInsert

Runs in **after insert**, after new records are saved.

## Roles {#roles}

- [Writer](/1.2.0/after-insert/writer): change other records or publish events through a unit of work.
- [Dispatcher](/1.2.0/after-insert/dispatcher): make one bulk call per chunk, such as enqueueing a Queueable.

## Register {#register}

Create one [`TriggerHandler__mdt`](/1.2.0/api/custom-metadata#trigger-handler) record per handler: `ApexClassName__c` names the class, `AfterInsert__c` the object's `TriggerObject__mdt` record, and `Order__c` the run order, lowest first. The trigger must list `after insert` and call `TriggerOrchestrator.runFromMetadata()`.

```xml [TriggerHandler.ContactWriter_AfterInsert.md-meta.xml]
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label>ContactWriter After Insert</label>
    <protected>false</protected>
    <values>
        <field>ApexClassName__c</field>
        <value xsi:type="xsd:string">ContactWriter</value>
    </values>
    <values>
        <field>AfterInsert__c</field>
        <value xsi:type="xsd:string">Contact</value>
    </values>
    <values>
        <field>Order__c</field>
        <value xsi:type="xsd:double">10</value>
    </values>
</CustomMetadata>
```


## Rules {#rules}

- **Lookups hold only the Id.** `((Contact) record.getNewSObject()).Account` is null. Declare a [ParentQuery](/1.2.0/after-insert/add-ons/parent-query) and read `record.getNewParent(Contact.AccountId)`.
- **Updating the new record saves it again.** A Writer's `toUpdate` with the record Id runs before update and after update for it.
- **One role per class.** A class that implements both roles runs only as a Writer.
- **Called per chunk.** A 1,000-record insert is 5 runs, so each Dispatcher and Finalizer can run 5 times. Static fields keep their values across chunks.

::: warning
Rows are read-only. `record.put(…)` throws a `System.FinalException` that nothing can catch, and the insert fails. Set fields on the new record in a [BeforeInsert.Populator](/1.2.0/before-insert/populator).
:::
