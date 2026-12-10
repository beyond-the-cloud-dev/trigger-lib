---
template: context
context: BeforeInsert
description: Before insert in Trigger Lib - set fields with a Populator or reject records with a Validator before new records are saved.
---

# BeforeInsert

Runs in **before insert**, before new records are saved.

## Roles {#roles}

- [Populator](/1.2.0/before-insert/populator): set, default or normalize fields on the new record.
- [Validator](/1.2.0/before-insert/validator): reject a record with an error message.

## Register {#register}

Create one [`TriggerHandler__mdt`](/1.2.0/api/custom-metadata#trigger-handler) record per handler: `ApexClassName__c` names the class, `BeforeInsert__c` the object's `TriggerObject__mdt` record, and `Order__c` the run order, lowest first. The trigger must list `before insert` and call `TriggerOrchestrator.runFromMetadata()`.

```xml [TriggerHandler.ContactPopulator_BeforeInsert.md-meta.xml]
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label>ContactPopulator Before Insert</label>
    <protected>false</protected>
    <values>
        <field>ApexClassName__c</field>
        <value xsi:type="xsd:string">ContactPopulator</value>
    </values>
    <values>
        <field>BeforeInsert__c</field>
        <value xsi:type="xsd:string">Contact</value>
    </values>
    <values>
        <field>Order__c</field>
        <value xsi:type="xsd:double">10</value>
    </values>
</CustomMetadata>
```


## Rules {#rules}

- **No Id yet.** `record.getId()` is null and `records.getIds()` is empty. Never key a map by the record Id here.
- **Lookups hold only the Id.** `((Contact) record.getNewSObject()).Account` is null. Declare a [ParentQuery](/1.2.0/before-insert/add-ons/parent-query) and read `record.getNewParent(Contact.AccountId)`.
- **One role per class.** A class that implements both roles runs only as a Populator. Give Populators a lower `Order__c`, so Validators see the values they set.
- **Created per chunk.** The library creates the handlers for every chunk of up to 200 records, so instance fields start empty each time; static fields last the whole transaction.

::: warning
No DML. If a handler runs DML or publishes an event, the library throws. Change other records from an [AfterInsert.Writer](/1.2.0/after-insert/writer).
:::
