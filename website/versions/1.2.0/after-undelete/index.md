---
template: context
context: AfterUndelete
description: After undelete in Trigger Lib - react to records restored from the Recycle Bin with a Writer or a Dispatcher, and block a restore.
---

# AfterUndelete

Runs in **after undelete**, after records are restored from the Recycle Bin.

## Roles {#roles}

- [Writer](/1.2.0/after-undelete/writer): change other records or publish events through a unit of work.
- [Dispatcher](/1.2.0/after-undelete/dispatcher): make one bulk call per chunk, such as enqueueing a Queueable.

## Register {#register}

Create one [`TriggerHandler__mdt`](/1.2.0/api/custom-metadata#trigger-handler) record per handler: `ApexClassName__c` names the class, `AfterUndelete__c` the object's `TriggerObject__mdt` record, and `Order__c` the run order, lowest first. The trigger must list `after undelete` and call `TriggerOrchestrator.runFromMetadata()`.

```xml [TriggerHandler.ContactWriter_AfterUndelete.md-meta.xml]
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label>ContactWriter After Undelete</label>
    <protected>false</protected>
    <values>
        <field>ApexClassName__c</field>
        <value xsi:type="xsd:string">ContactWriter</value>
    </values>
    <values>
        <field>AfterUndelete__c</field>
        <value xsi:type="xsd:string">Contact</value>
    </values>
    <values>
        <field>Order__c</field>
        <value xsi:type="xsd:double">10</value>
    </values>
</CustomMetadata>
```


## Rules {#rules}

- **No Validator.** Salesforce has no before undelete event. To block a restore, call `record.getNewSObject().addError(…)` from a Writer or Dispatcher and give that handler the lowest `Order__c`. The record stays in the Recycle Bin.
- **Lookups hold only the Id.** `((Contact) record.getNewSObject()).Account` is null. Declare a [ParentQuery](/1.2.0/after-undelete/add-ons/parent-query) and read `record.getNewParent(Contact.AccountId)`.
- **Only the top-level record's trigger runs.** Salesforce restores cascade-deleted children with their parent, but runs only the parent's after undelete trigger. Handle the children from the parent's handlers.
- **Created per trigger run.** The library creates the handlers once per trigger run. An Apex `undelete` of 1,000 records arrives in one run, not in chunks of 200.

::: warning
The restored row is read-only. Writing to `getNewSObject()` throws a `FinalException` that no `catch` stops. To change the record, register a `toUpdate` of its Id, which fires BeforeUpdate and AfterUpdate again.
:::
