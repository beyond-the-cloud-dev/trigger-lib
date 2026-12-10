---
template: context
context: AfterUpdate
description: After update in Trigger Lib - change other records with a Writer or hand bulk and async work to a Dispatcher, with old and new values.
---

# AfterUpdate

Runs in **after update**, after the records are saved and before the transaction commits.

## Roles {#roles}

- [Writer](/1.2.0/after-update/writer): change other records or publish events through a unit of work.
- [Dispatcher](/1.2.0/after-update/dispatcher): make one bulk call per chunk, such as enqueueing a Queueable.

## Register {#register}

Create one [`TriggerHandler__mdt`](/1.2.0/api/custom-metadata#trigger-handler) record per handler: `ApexClassName__c` names the class, `AfterUpdate__c` the object's `TriggerObject__mdt` record, and `Order__c` the run order, lowest first. The trigger must list `after update` and call `TriggerOrchestrator.runFromMetadata()`.

```xml [TriggerHandler.ContactWriter_AfterUpdate.md-meta.xml]
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label>ContactWriter After Update</label>
    <protected>false</protected>
    <values>
        <field>ApexClassName__c</field>
        <value xsi:type="xsd:string">ContactWriter</value>
    </values>
    <values>
        <field>AfterUpdate__c</field>
        <value xsi:type="xsd:string">Contact</value>
    </values>
    <values>
        <field>Order__c</field>
        <value xsi:type="xsd:double">10</value>
    </values>
</CustomMetadata>
```


## Rules {#rules}

- **Updating this object runs the update triggers again.** Gate the predicate on a change, such as `isChangedTo`, so the nested run skips the record.
- **A recursion depth of 3 is logged.** When a record comes back to a handler that already acted on it 3 times in the transaction, the run logs an error and the handler keeps running. [RecursionGuard](/1.2.0/after-update/add-ons/recursion-guard) sets its own depth and also skips the record there.
- **Writer wins.** A class that implements both roles runs only as a Writer.
- **Created per chunk.** The library creates the handlers for every chunk of up to 200 records, and each chunk commits its own unit of work.

::: warning
The trigger rows are read-only. Any write to them throws `System.FinalException`, and the update fails. Set fields in a [BeforeUpdate.Populator](/1.2.0/before-update/populator).
:::
