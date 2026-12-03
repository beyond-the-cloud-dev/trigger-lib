---
template: add-on
context: BeforeInsert
interface: Bypassable
description: Skip (bypass, disable) a before insert handler for the whole chunk when a condition holds, such as a static flag or a batch.
---

# BeforeInsert.Bypassable

Skip a handler for the whole chunk when a condition holds, such as a static flag, a batch job or a custom permission.

**Signature**

```apex
public interface Bypassable {
    Boolean bypassOnBeforeInsertWhen();
}
```

- `bypassOnBeforeInsertWhen()`: called once per chunk, before parents load. Returns `true` to skip this handler for this chunk.


**Example**

::: code-group

```apex [Skeleton]
public with sharing class ContactPopulator implements BeforeInsert.Populator, BeforeInsert.Bypassable {
    public static Boolean isBypassed = false;

    public Boolean bypassOnBeforeInsertWhen() {
        return ContactPopulator.isBypassed;
    }

    public Boolean populateOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        return record.isBlank(Contact.LeadSource);
    }

    public void populateOnBeforeInsert(TriggerTypes.InsertRecord record) {
        record.put(Contact.LeadSource, 'Web');
    }
}
```


```cls [Static flag or batch]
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

:::

## Rules {#rules}

- **Reset static flags.** A flag stays set for the rest of the transaction, nested saves included. Set it back to false in a `finally` block after your DML.
- **Checked before any handler runs.** A flag that an earlier handler sets takes effect only from the next chunk.
- **Exceptions here are not logged.** The method runs outside the handler's error handling. An exception fails the insert, even with [ContinueOnError](/1.1.0/before-insert/add-ons/continue-on-error).
- **Only this context.** [Apex bypasses](/1.1.0/guide/bypasses#apex) cover every context, and `bypass().handler(X.class)` never matches an inner class. A [`TriggerHandler__mdt`](/1.1.0/api/custom-metadata#trigger-handler) record covers the one context it names, for every user.

::: tip
To skip only some records, return false from the predicate instead.
:::
