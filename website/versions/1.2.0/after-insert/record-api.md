---
template: record-api
context: AfterInsert
description: What an after insert handler receives - InsertRecord and InsertRecords - with every method.
---

# Record API in AfterInsert

## Record {#record}

Type: `TriggerTypes.InsertRecord`. Predicates read the new row and never throw on null.

| Method | In AfterInsert |
|---|---|
| `getId()` | the record Id |
| `get(field)` | a field value of the `Trigger.new` row |
| `getNewSObject()` | the `Trigger.new` row, read-only |
| `getNewParent(lookupField)` | the parent loaded by ParentQuery, or `null` |
| `getRelated(providerName)` | rows from a RelatedQuery provider |
| `put(field, value)` | compiles, but throws `System.FinalException`: the row is read-only |
| `isRecordType(recordTypeDeveloperName)`, `isNotRecordType` | record type developer name matches / differs |
| `equals(field, value)`, `doesNotEqual` | equal / different; text ignores case |
| `isIn(field, values)`, `isNotIn` | equal to one of the values / to none; text ignores case |
| `contains(field, value)`, `doesNotContain`, `startsWith`, `endsWith` | text match; case-sensitive |
| `isNull(field)`, `isNotNull` | null / not null |
| `isEmpty(field)`, `isNotEmpty` | null or `''` / neither |
| `isBlank(field)`, `isNotBlank` | null, `''` or whitespace / none |
| `isTrue(field)`, `isFalse` | `true` / `false` |
| `greaterThan(field, value)`, `greaterThanOrEqualTo`, `lessThan`, `lessThanOrEqualTo` | number or date comparison; false for null |


## Records {#records}

Type: `TriggerTypes.InsertRecords`. `RecordsProvider.query` gets the whole chunk. `dispatchOnAfterInsert` and `finalizeOnAfterInsert` get the qualified records.

| Method | In AfterInsert |
|---|---|
| `getIds()` | the record Ids |
| `getIdsOf(field)` | non-null Ids in a lookup or Id field |
| `getIdsOf(relationshipName, field)` | Ids in a field of a parent loaded by ParentQuery |
| `getValuesOf(field)` | non-null values of a field, as text |
| `getValuesOf(relationshipName, field)` | values of a field of a parent loaded by ParentQuery, as text |
| `getRecords()` | the records, as `InsertRecord` |
| `size()` | the number of records |


## Rules {#rules}

- **Ids are set.** Key maps by `getId()`, and pass `records.getIds()` to async work.
- **`put` fails the insert.** Nothing catches the exception, not even ContinueOnError. Register `toUpdate` with the record Id in a Writer instead.
- **Reject with the row.** `record.getNewSObject().addError(…)` fails that record like a validation error.
