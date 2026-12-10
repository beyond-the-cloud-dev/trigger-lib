---
description: What Trigger Lib is, why to use it, a quick example, how a trigger run works, and the roles and add-ons of each Salesforce trigger context.
---

# Introduction

Trigger Lib is an Apex trigger framework for Salesforce. You write one small class per concern and give it a role in a trigger context. The library loops over the records, loads the data your handlers declare and commits their DML, all in bulk.

## Why Trigger Lib? {#why}

- **One-Line Triggers** - The trigger calls one method, and custom metadata records register each context's handlers in run order
- **Record Filtering** - Each handler acts only on the records its predicate picks
- **Declared Queries** - Declare parent fields and related records, with no SOQL in your handler
- **Unit of Work** - Writers register DML, committed once after the last handler by default
- **Guard Rails** - SOQL or DML in a per-record method fails the save, whether a developer or an AI agent wrote it
- **Bypasses and Recursion Control** - Switch handlers off in Apex or custom metadata, and log or cap recursion in the update contexts
- **Testability** - Test handlers with in-memory records, no trigger and no DML

## Quick Example {#quick-example}

::: code-group

```trigger [ContactTrigger.trigger]
trigger ContactTrigger on Contact(before insert, after insert, before update, after update, before delete, after delete, after undelete) {
    TriggerOrchestrator.runFromMetadata();
}
```

```xml [TriggerObject.Contact.md-meta.xml]
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label>Contact</label>
    <protected>false</protected>
    <values>
        <field>Bypass__c</field>
        <value xsi:type="xsd:boolean">false</value>
    </values>
    <values>
        <field>ObjectAPIName__c</field>
        <value xsi:type="xsd:string">Contact</value>
    </values>
</CustomMetadata>
```

```xml [TriggerHandler.ContactEmailNormalization_BeforeInsert.md-meta.xml]
<?xml version="1.0" encoding="UTF-8"?>
<CustomMetadata xmlns="http://soap.sforce.com/2006/04/metadata" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xsd="http://www.w3.org/2001/XMLSchema">
    <label>ContactEmailNormalization Before Insert</label>
    <protected>false</protected>
    <values>
        <field>ApexClassName__c</field>
        <value xsi:type="xsd:string">ContactEmailNormalizationPopulator</value>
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

```cls [ContactEmailNormalizationPopulator.cls]
public with sharing class ContactEmailNormalizationPopulator implements BeforeInsert.Populator {
    public Boolean populateOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        return record.isNotBlank(Contact.Email);
    }

    public void populateOnBeforeInsert(TriggerTypes.InsertRecord record) {
        Contact newContact = (Contact) record.getNewSObject();

        record.put(Contact.Email, newContact.Email.trim().toLowerCase());
    }
}
```

:::

## How It Works {#how-it-works}

Trigger Lib has three levels:

1. **Trigger** - one per object, with a one-line body: `TriggerOrchestrator.runFromMetadata()`.
2. **Registration** - one `TriggerHandler__mdt` record per handler and context, with its run order in `Order__c`. See [Trigger & Registration](/1.2.0/guide/orchestrator#from-metadata).
3. **Handler** - a small class with one role in a context, plus the add-ons it needs.

Every role has a predicate and an action, such as `populateOnBeforeInsertWhen(record)` and `populateOnBeforeInsert(record)`. The library loops over the records of the chunk, calls the predicate for each one and runs the action only when the predicate returns true: the `if` inside the `for` loop you would otherwise write yourself. A Dispatcher is the exception: its dispatch method runs once, with all the qualified records.

Around that loop, the library:

- **Loads data in bulk.** Handlers declare parents and related records, and the library queries them per chunk, never per record. Your own SOQL in a predicate or an action throws. See [Queries](/1.2.0/guide/queries).
- **Commits DML in bulk.** Writers register DML on a unit of work, which commits after the last handler by default. DML in a predicate or an action throws. See [Unit of Work](/1.2.0/guide/unit-of-work).
- **Handles errors.** A handler's exception goes to your Logger and fails the save, unless the handler implements ContinueOnError. See [Errors & Logging](/1.2.0/guide/error-handling).
- **Skips what you switch off** from Apex, custom metadata or the handler itself. See [Bypassing](/1.2.0/guide/bypasses).
- **Reports recursion.** In the update contexts, a record that comes back to a Populator, Writer or Dispatcher after 3 runs in the transaction logs an error. A RecursionGuard sets its own depth and also skips the record.

Every step of a run, in order: [Execution Order & Cost](/1.2.0/guide/execution-order).

## Roles {#roles}

| Role | What it does | Contexts |
|---|---|---|
| Populator | Sets fields on the record being saved. No DML. | [BeforeInsert](/1.2.0/before-insert/populator), [BeforeUpdate](/1.2.0/before-update/populator) |
| Validator | Attaches an error to the record being saved or deleted, which rejects it. | [BeforeInsert](/1.2.0/before-insert/validator), [BeforeUpdate](/1.2.0/before-update/validator), [BeforeDelete](/1.2.0/before-delete/validator) |
| Writer | Registers DML on a unit of work. | [AfterInsert](/1.2.0/after-insert/writer), [AfterUpdate](/1.2.0/after-update/writer), [BeforeDelete](/1.2.0/before-delete/writer), [AfterDelete](/1.2.0/after-delete/writer), [AfterUndelete](/1.2.0/after-undelete/writer) |
| Dispatcher | Gets all qualified records at once, for async work, events or emails. | [AfterInsert](/1.2.0/after-insert/dispatcher), [AfterUpdate](/1.2.0/after-update/dispatcher), [AfterDelete](/1.2.0/after-delete/dispatcher), [AfterUndelete](/1.2.0/after-undelete/dispatcher) |

## Add-ons {#add-ons}

Pick one role per context and as many add-ons as you need. Each add-on exists only in the contexts where it fits:

| Add-on | What it does | Contexts |
|---|---|---|
| ParentQuery | Loads fields of the records the lookups point to. | [BeforeInsert](/1.2.0/before-insert/add-ons/parent-query), [AfterInsert](/1.2.0/after-insert/add-ons/parent-query), [BeforeUpdate](/1.2.0/before-update/add-ons/parent-query), [AfterUpdate](/1.2.0/after-update/add-ons/parent-query), [AfterUndelete](/1.2.0/after-undelete/add-ons/parent-query) |
| PriorParentQuery | Loads the records the lookups pointed to before the save. | [BeforeUpdate](/1.2.0/before-update/add-ons/prior-parent-query), [AfterUpdate](/1.2.0/after-update/add-ons/prior-parent-query), [BeforeDelete](/1.2.0/before-delete/add-ons/prior-parent-query), [AfterDelete](/1.2.0/after-delete/add-ons/prior-parent-query) |
| RelatedQuery | Loads children, siblings or any other records with your own query. | [Every context](/1.2.0/contexts) |
| OwnUnitOfWork | Gives a Writer its own unit of work and settings, committed right after it. | [AfterInsert](/1.2.0/after-insert/add-ons/own-unit-of-work), [AfterUpdate](/1.2.0/after-update/add-ons/own-unit-of-work), [BeforeDelete](/1.2.0/before-delete/add-ons/own-unit-of-work), [AfterDelete](/1.2.0/after-delete/add-ons/own-unit-of-work), [AfterUndelete](/1.2.0/after-undelete/add-ons/own-unit-of-work) |
| Bypassable | Skips the handler for a run on a condition, such as a feature flag. | [Every context](/1.2.0/contexts) |
| RecursionGuard | Skips a record after the handler acted on it a set number of times. | [BeforeUpdate](/1.2.0/before-update/add-ons/recursion-guard), [AfterUpdate](/1.2.0/after-update/add-ons/recursion-guard) |
| Finalizer | Runs once after the loop when records qualified, with those records. | [Every context](/1.2.0/contexts) |
| ContinueOnError | Logs the handler's exception and lets the save go on. | [Every context](/1.2.0/contexts) |
