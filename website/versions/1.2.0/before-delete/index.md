---
template: context
context: BeforeDelete
description: Before delete in Trigger Lib - block a delete with a Validator, or change related records with a Writer while the rows and their links still exist.
---

# BeforeDelete

Runs in **before delete**, before records are removed.

## Roles {#roles}

- [Validator](/1.2.0/before-delete/validator): block a delete with `addError`.
- [Writer](/1.2.0/before-delete/writer): change other records or publish events through a unit of work.

## Register {#register}

Create one [`TriggerHandler__mdt`](/1.2.0/api/custom-metadata#trigger-handler) record per handler: `ApexClassName__c` names the class, `BeforeDelete__c` the object's `TriggerObject__mdt` record, and `Order__c` the run order, lowest first. The trigger must list `before delete` and call `TriggerOrchestrator.runFromMetadata()`.

```xml [TriggerHandler.ContactValidator_BeforeDelete.md-meta.xml]
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label>ContactValidator Before Delete</label>
    <protected>false</protected>
    <values>
        <field>ApexClassName__c</field>
        <value xsi:type="xsd:string">ContactValidator</value>
    </values>
    <values>
        <field>BeforeDelete__c</field>
        <value xsi:type="xsd:string">Contact</value>
    </values>
    <values>
        <field>Order__c</field>
        <value xsi:type="xsd:double">10</value>
    </values>
</CustomMetadata>
```


## Rules {#rules}

- **Writes land before the delete.** The shared unit of work commits after the last handler, while the rows and the records that point at them still exist.
- **Cascade deletes fire no child triggers.** Records removed by a cascade delete, such as an account's contacts, do not run their own delete triggers. Read them here with a [RelatedQuery](/1.2.0/before-delete/add-ons/related-query).
- **Merges look like deletes.** The records that lose a merge fire before delete like a plain delete. `MasterRecordId` is set only in [AfterDelete](/1.2.0/after-delete/).
- **One role per class.** A class that implements both roles runs only as a Validator.
