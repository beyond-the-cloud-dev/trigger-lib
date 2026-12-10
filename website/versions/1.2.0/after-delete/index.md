---
template: context
context: AfterDelete
description: After delete in Trigger Lib - clean up or recompute other records with a Writer, or hand work to a job once per chunk with a Dispatcher, after records are deleted.
---

# AfterDelete

Runs in **after delete**, after records are deleted and before the transaction commits.

## Roles {#roles}

- [Writer](/1.2.0/after-delete/writer): change other records or publish events through a unit of work.
- [Dispatcher](/1.2.0/after-delete/dispatcher): make one bulk call per chunk, such as enqueueing a Queueable.

## Register {#register}

Create one [`TriggerHandler__mdt`](/1.2.0/api/custom-metadata#trigger-handler) record per handler: `ApexClassName__c` names the class, `AfterDelete__c` the object's `TriggerObject__mdt` record, and `Order__c` the run order, lowest first. The trigger must list `after delete` and call `TriggerOrchestrator.runFromMetadata()`.

```xml [TriggerHandler.ContactWriter_AfterDelete.md-meta.xml]
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label>ContactWriter After Delete</label>
    <protected>false</protected>
    <values>
        <field>ApexClassName__c</field>
        <value xsi:type="xsd:string">ContactWriter</value>
    </values>
    <values>
        <field>AfterDelete__c</field>
        <value xsi:type="xsd:string">Contact</value>
    </values>
    <values>
        <field>Order__c</field>
        <value xsi:type="xsd:double">10</value>
    </values>
</CustomMetadata>
```


## Rules {#rules}

- **The rows are gone.** `getId()` returns the deleted Id, but SOQL no longer finds the row. Key queries by the old lookups: `records.getIdsOf(Contact.AccountId)`.
- **Merge losers arrive here.** The records that lose a merge fire the delete triggers with `MasterRecordId` set. Skip them with `record.isNull(Contact.MasterRecordId)`.
- **Stop deletes in BeforeDelete.** `getOldSObject().addError(…)` here rolls the delete back, but only after earlier handlers did their work. Use a [BeforeDelete.Validator](/1.2.0/before-delete/validator).
- **One role per class.** A class that implements both roles runs only as a Writer.

::: warning
Cascade deletes never arrive. Records that the platform deletes with their parent, such as master-detail children, fire no delete triggers. Put that logic on the parent's delete.
:::
