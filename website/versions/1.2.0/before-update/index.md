---
template: context
context: BeforeUpdate
description: Before update in Trigger Lib - set fields with a Populator or reject changes with a Validator, with the old and new values side by side.
---

# BeforeUpdate

Runs in **before update**, before the changes are saved, with the old and new values side by side.

## Roles {#roles}

- [Populator](/1.2.0/before-update/populator): set, derive or clear fields, usually when another field changed.
- [Validator](/1.2.0/before-update/validator): reject a change with an error message.

## Register {#register}

Create one [`TriggerHandler__mdt`](/1.2.0/api/custom-metadata#trigger-handler) record per handler: `ApexClassName__c` names the class, `BeforeUpdate__c` the object's `TriggerObject__mdt` record, and `Order__c` the run order, lowest first. The trigger must list `before update` and call `TriggerOrchestrator.runFromMetadata()`.

```xml [TriggerHandler.ContactPopulator_BeforeUpdate.md-meta.xml]
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label>ContactPopulator Before Update</label>
    <protected>false</protected>
    <values>
        <field>ApexClassName__c</field>
        <value xsi:type="xsd:string">ContactPopulator</value>
    </values>
    <values>
        <field>BeforeUpdate__c</field>
        <value xsi:type="xsd:string">Contact</value>
    </values>
    <values>
        <field>Order__c</field>
        <value xsi:type="xsd:double">10</value>
    </values>
</CustomMetadata>
```


## Rules {#rules}

- **The old row is read-only.** Writing to `getOldSObject()` or calling `addError` on it throws a `FinalException` that no `catch` stops. The update fails.
- **Updates re-enter.** A later update of the same records in the transaction runs BeforeUpdate again. When a record comes back to a Populator after 3 passes, the run logs an error and the Populator keeps running. A Validator runs on every pass.
- **Lookups hold only the Id.** `((Contact) record.getNewSObject()).Account` is null. Declare a [ParentQuery](/1.2.0/before-update/add-ons/parent-query) and read `record.getNewParent(Contact.AccountId)`.
- **One role per class.** A class that implements both roles runs only as a Populator. Give Populators a lower `Order__c`, so Validators see the values they set.

::: warning
No DML. If a handler runs DML or publishes an event, the library throws. Set fields with `record.put`, and change other records from an [AfterUpdate.Writer](/1.2.0/after-update/writer).
:::
