---
description: Switch Trigger Lib handlers off from Apex for one transaction with TriggerOrchestrator.bypass(), org-wide or per user with TriggerObject__mdt and TriggerHandler__mdt, or on a condition with a context's Bypassable, plus a data migration recipe.
---

# Bypassing

Switch handlers off from Apex for one transaction, org-wide or per user with custom metadata, or from the handler with Bypassable. Only Trigger Lib handlers are skipped: flows, validation rules and other triggers still run.

## From Apex {#apex}

[`TriggerOrchestrator.bypass()`](/1.2.0/api/trigger-orchestrator#bypass) switches off an object, a handler class in every context, or every run:

```apex
TriggerOrchestrator.bypass().sObject(Contact.SObjectType).handler(AccountOwnerTransferWriter.class);
try {
    update accounts;
} finally {
    TriggerOrchestrator.bypass().clearFor(Contact.SObjectType).clearFor(AccountOwnerTransferWriter.class);
}
```

- **Set it before the DML.** It lasts until `clearFor(…)`, `clear()` or the end of the transaction, nested saves included.
- **End only what you set.** `clearFor(…)` ends one bypass and leaves the others on. `clear()` ends every bypass, also those a caller set.
- **One transaction only.** A Queueable, a future method or the next batch `execute` starts without bypasses.

## From Custom Metadata {#metadata}

Check `Bypass__c` on a `TriggerObject__mdt` record to switch off every handler on an object for every user, or on a `TriggerHandler__mdt` record to switch off one class in the one context its field, such as `BeforeInsert__c`, names. A bypassed record's class is not even created. Changes apply from the next transaction. To ship a handler switched off, deploy it with `Bypass__c` checked on its `TriggerHandler__mdt` records, then uncheck them when it should go live. To switch handlers off only for some users, see [Per User](#per-user). Fields, deployment and test mocks: [Custom Metadata](/1.2.0/api/custom-metadata).

## From the Handler {#bypassable}

Implement the context's Bypassable for feature flags and other conditions that don't depend on the records. `bypassOn<Ctx>When()` runs once per handler per run and takes no records. When it returns true, the handler is skipped for that run.

```cls [ContactReachabilityValidator.cls]
public with sharing class ContactReachabilityValidator implements BeforeInsert.Validator, BeforeInsert.Bypassable {
    public static Boolean isBypassed = false;

    public Boolean bypassOnBeforeInsertWhen() {
        return ContactReachabilityValidator.isBypassed || System.isBatch();
    }

    public Boolean addErrorOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        return record.isBlank(Contact.Email) && record.isBlank(Contact.Phone) && record.isBlank(Contact.MobilePhone);
    }

    public void addErrorOnBeforeInsert(TriggerTypes.RejectableInsertRecord record) {
        record.addError('A contact needs at least one way to be reached. Fill in Email, Phone or Mobile.');
    }
}
```

- **Checked last.** The Apex and metadata bypasses win.
- **Checked before the first handler runs.** A flag set by an earlier handler in the same run applies from the next run.
- **One context only.** Apex bypasses cover every context, a `TriggerHandler__mdt` record one. To skip a class in one context on a condition, use Bypassable. To skip it outright, check `Bypass__c` on that context's record.
- **To skip only some records,** return false from the predicate instead.

## Per User {#per-user}

Fill `BypassPermission__c` with the API name of a custom permission. For a user who has the permission, the record acts as if `Bypass__c` were checked: a `TriggerObject__mdt` record switches off every handler on the object, a `TriggerHandler__mdt` record one class in its context. Every other user runs the handlers.

- **Grant the permission with a permission set.** An assignment with an expiration date ends the bypass on its own.
- **One permission can cover many records.** Records that name the same permission switch off together.
- **A name that matches no custom permission bypasses nothing,** and nothing warns you. The value format: [Bypass Permission](/1.2.0/api/custom-metadata#bypass-permission).
- **Tests too.** A test that runs as a user with the permission skips the handlers. [Mock the metadata](/1.2.0/guide/testing#mock-metadata) to keep the org's records out of a test.

## Data Migration {#data-migration}

For Data Loader, the Bulk API or an import wizard:

1. Check `Bypass__c` on the object's `TriggerObject__mdt` record. Create the record if it is missing.
2. Run the load.
3. Uncheck `Bypass__c`.
4. Backfill what the handlers would have done. Nothing re-runs them later.

The bypass affects every user while it is on. To switch the handlers off only for the user who runs the load, fill `BypassPermission__c` instead and give that user the permission.
