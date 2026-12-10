---
description: 'TriggerTypes.ParentFields reference: choose the parent (lookup) and grandparent fields that ParentQuery and PriorParentQuery load, the lookup map key, how declarations merge, polymorphic lookups, and what the parent queries cost.'
---

# TriggerTypes.ParentFields

Lists the parent (lookup) fields a ParentQuery or PriorParentQuery add-on loads. Read the parents with `record.getNewParent(…)` or `record.getOldParent(…)`.

**Example**

<<< @/../examples/main/default/classes/contact/after-insert/writer/ContactOwnerAlignmentWriter.cls

## The Map Key {#map-key}

The add-on method returns a `Map<SObjectField, TriggerTypes.ParentFields>`. The key is a lookup field on the trigger object, and the fields belong to the object it points to.

Read the parent back with the same key, such as `record.getNewParent(Contact.AccountId)`.

## Methods {#methods}

**Signature**

```apex
ParentFields with(SObjectField field)
ParentFields with(String relationshipName, SObjectField field)
```

Both take up to five fields, or an `Iterable<SObjectField>`.

**Example**

```apex
Contact.AccountId => TriggerTypes.ParentFields.with(Account.Name).with('Owner', User.Email)
```

- **Start from `TriggerTypes.ParentFields`.** Every `with` returns the selection, so calls chain.
- **Grandparents.** `with('Owner', User.Email)` loads the parent's owner. Read it as `parentAccount.Owner.Email`.

## What Is Loaded {#what-is-loaded}

- **The declared fields and the `Id`.** Reading any other field throws an `SObjectException`.
- **Declare what you read.** Declarations of all handlers are merged, so a handler may see another handler's fields. If that handler is switched off, the field is gone. Declare every field in the handler that reads it.
- **Every record, qualified or not.** The first read of a lookup's parent loads the parents of every record in the chunk. A lookup whose parent no handler reads costs no SOQL.
- **Once per chunk.** The parent queries run per chunk, never per record.
- **No sharing.** Parents are read in system mode, so a handler can see records and fields the user cannot.
- **Polymorphic lookups load per object.** See [Polymorphic Lookups](#polymorphic-lookups).

## Polymorphic Lookups {#polymorphic-lookups}

A polymorphic lookup can point to more than one object, such as `Task.WhatId`, `Task.WhoId` or `Case.OwnerId`. The `OwnerId` of Lead, Task, Event and every custom object is one too: it can hold a queue, or a calendar on Event. In a ParentQuery or a PriorParentQuery, name each object with `whenType`, then list its fields.

**Signature**

```apex
ParentFields whenType(SObjectType sObjectType)
```

**Example**

```apex
public with sharing class TaskPriorityPopulator implements BeforeInsert.Populator, BeforeInsert.ParentQuery {
    public Map<SObjectField, TriggerTypes.ParentFields> queryParentsOnBeforeInsert() {
        return new Map<SObjectField, TriggerTypes.ParentFields>{
            Task.WhatId => TriggerTypes.ParentFields.whenType(Account.SObjectType).with(Account.Rating).whenType(Opportunity.SObjectType).with(Opportunity.StageName)
        };
    }

    public Boolean populateOnBeforeInsertWhen(TriggerTypes.InsertRecord record) {
        return record.isNotNull(Task.WhatId) && this.isUrgent(record.getNewParent(Task.WhatId));
    }

    public void populateOnBeforeInsert(TriggerTypes.InsertRecord record) {
        record.put(Task.Priority, 'High');
    }

    private Boolean isUrgent(SObject what) {
        if (what instanceof Account) {
            return ((Account) what).Rating == 'Hot';
        }

        if (what instanceof Opportunity) {
            return ((Opportunity) what).StageName == 'Negotiation/Review';
        }

        return false;
    }
}
```

- **Required.** Every field of a polymorphic lookup follows a `whenType`. A declaration without `whenType`, or with a field before the first `whenType`, throws a `TriggerTypes.TriggerLibException` before the handlers of the context run: `Task.WhatId is a polymorphic lookup. Name the parent object before its fields with ParentFields.whenType(SObjectType).`
- **Only there.** `whenType` on a lookup to one object throws too: `Contact.AccountId is not a polymorphic lookup. Declare its fields without ParentFields.whenType(SObjectType).`
- **Fields follow the last `whenType`.** List the fields of that object after it, grandparents too, such as `whenType(Contact.SObjectType).with('Account', Account.Name)` on `Task.WhoId`. An object named twice gets the fields of both.
- **Check `instanceof` before you cast.** Declarations of all handlers merge per object, so the parent can be of an object another handler named. A cast to another object throws a `TypeException`.
- **Unnamed objects are null.** When no handler names the parent's object, the parent is null and costs no query. In the example, a task on a case gets null.
- **One query per object.** The parents load by Id, with at most one query per named object per chunk, in every context. A ParentQuery and a PriorParentQuery on the same lookup share these queries. A polymorphic lookup is never part of the one query on the saved records in after insert, after update and after undelete.
- **Collections read one field from every parent.** `records.getValuesOf('What', Account.Rating)` throws an `SObjectException` when the chunk has tasks on both accounts and opportunities.
