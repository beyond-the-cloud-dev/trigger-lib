# Trigger Lib stress harness

Project layout (an SFDX project, deploy from inside this folder):
- `lib/`      copy of the library under test (force-app of the trigger-lib repo, tests removed): TriggerOrchestrator.cls, TriggerTypes.cls, the 7 context classes (BeforeInsert.cls ... AfterUndelete.cls), DML.cls (DML Lib), SOQL.cls (SOQL Lib), TriggerObject__mdt / TriggerHandler__mdt.
- `harness/`  test objects, triggers and handlers.
- `scripts/`  anonymous Apex scenario scripts.
- `run.sh <org> <script.apex> [label]` runs a script with `sf apex run` and prints every `STRESS_RESULT` JSON and `STRESS_NOTE` line from the log (raw JSON lands in `results/`).

Deploy changes (only harness, the lib is already in the org):
`sf project deploy start --source-dir harness --target-org <org> --test-level NoTestRun --ignore-conflicts --wait 30 --json`
Always pass `--ignore-conflicts` (source tracking state was not copied). Every new class needs a `.cls-meta.xml` with apiVersion 67.0.

## Objects
- `StressNode__c`: Name, `Parent__c` (lookup to StressNode__c, child relationship `Children`, parent traversal `Parent__r`), `Level__c`, `Counter__c`, `Rollup__c` (Number 18,0), `Value__c` (Number 16,2), `Status__c` (Text 80), `Note__c` (Text 255), `Key__c` (Text 80, External ID, Unique, case-insensitive), `Trail__c` (Long Text 131072). Activities enabled (Task.WhatId can point to it).
- `StressMaster__c` (Name, `Counter__c`, `Note__c`, `Trail__c`, roll-up summaries `Detail_Sum__c` = SUM(Amount__c), `Detail_Count__c` = COUNT) and `StressDetail__c` (`Master__c` master-detail, `Amount__c`).
- Platform events `StressImmediate__e` (Publish Immediately) and `StressAfterCommit__e` (Publish After Commit), field `Note__c`.
- Triggers (all 7 events) on StressNode__c, StressMaster__c, StressDetail__c, Account, Contact, Opportunity, Case, Task, and `after insert` on StressImmediate__e. Every trigger calls `TriggerOrchestrator.run(new StressOrchestrator())`. StressNodeTrigger first checks `StressPlain.active` and, when true, runs the hand-written baseline `StressPlain.run()` instead of the library.

## Wiring handlers per scenario
`StressOrchestrator` is one orchestrator for every object. It asks `StressRegistry.handlersFor(operation)`, which returns the handlers registered for the trigger's SObjectType and context. Register in the script before the DML:

```apex
StressRegistry.register(StressNode__c.SObjectType, System.TriggerOperation.BEFORE_INSERT, new List<Object>{ StressCascadeWriter.class, new StressStampPopulator('A') });
StressRegistry.add(StressNode__c.SObjectType, System.TriggerOperation.AFTER_UPDATE, StressWatchDispatcher.class);
StressRegistry.clear();
```
A `System.Type` entry is instantiated fresh on every run (like a real orchestrator). An object instance is reused as is. A `StressRegistry.Factory` creates per run. Nothing registered = the library runs with an empty handler list.

## Generated handler families (200 distinct inner classes each, distinct handler names P001..P200 etc.)
`StressRegistry.family('StressPops', 'P', n)` returns the first n types. Families:
- `StressPops.Pnnn` extends `StressNodePopulator` (BeforeInsert + BeforeUpdate Populator). `StressConfig.populatorMode`: 'COUNT' (Counter__c += 1), 'TRAIL' (append own name + ';' to Trail__c), 'NOOP' (predicate false). Update predicate requires `isChanged(Value__c)`.
- `StressVals.Vnnn` extends `StressNodeValidator` (BeforeInsert/BeforeUpdate Validator qualify Status__c = 'INVALID'; BeforeDelete qualifies Status__c = 'UNDELETABLE'). `StressConfig.validatorMode`: RECORD_DIFF, RECORD_SAME, FIELD_DIFF, FIELD_SAME (Note__c), FIELD_SPREAD (different fields), MIXED.
- `StressWrites.Wnnn` extends `StressNodeWriter` (AfterInsert + AfterUpdate Writer, update predicate needs isChanged(Value__c); Status 'LEAF' never qualifies). `StressConfig.writerMode`: UPDATE_PARENT (toUpdate parent Note__c = own name), INSERT_TASK, INSERT_LEAF (child node), UPDATE_SELF, NOOP.
- `StressDisps.Dnnn` extends `StressNodeDispatcher` (AfterInsert + AfterUpdate Dispatcher, qualifies every record unless knob 'dispatcherQualifies' = false, no change gate).
- `StressRels.Rnnn` extends `StressNodeRelatedReader` (BeforeInsert/BeforeUpdate Validator with its own RelatedQuery provider 'siblings' = inline SOQL on Parent__c; never qualifies; every member costs its own query).
- `StressParents.Qnnn` extends `StressNodeParentReader` (BeforeInsert/BeforeUpdate Validator with ParentQuery on Parent__c; never qualifies).

## Scenario handlers (top-level)
- `StressCascadeWriter` (AfterInsert Writer): Status 'CASCADE' and Level__c < StressConfig.maxLevel -> inserts StressConfig.fanOut child nodes at Level+1 (Status 'CASCADE'). Throws StressException when Level == StressConfig.throwAtLevel. Skips Level == StressConfig.continueOnErrorLevel, which `StressCascadeWriterCOE` (same, with ContinueOnError) handles instead.
- `StressRollupWriter` (AfterInsert Writer + ParentQuery + Finalizer): children with Status 'ROLLUP' add their count to parent Rollup__c, one toUpdate per parent per chunk.
- `StressWatchDispatcher` / `StressWatchGuardedDispatcher` (AfterUpdate Dispatcher; guarded variant has RecursionGuard = knob 'watchGuard', default 3): qualify when knob 'watchField' (default StressNode__c.Rollup__c, any SObjectField) changed; counters 'watch.qualified' / 'watchGuarded.qualified' and '.dispatched'.
- `StressSelfLoopWriter` / `StressSelfLoopGuardedWriter` (AfterUpdate Writer, no change gate: Status 'LOOP' -> toUpdate self Counter__c + 1; guard = knob 'loopGuard').
- `StressStampPopulator(String marker)` / `StressStampGuardedPopulator(marker)` (BeforeUpdate Populator, isChanged(Value__c) -> append marker to Trail__c; guard = knob 'stampGuard').
- `StressUpsertWriter` / `StressUpsertWriterB` (AfterInsert Writer: Status 'UPSERT' -> toUpsert node with Key__c = knob 'upsertKey' by Key__c).
- `StressEnqueueDispatcher` (AfterInsert/AfterUpdate Dispatcher on Status 'DISPATCH'; knobs 'enqueue' -> System.enqueueJob(new StressNoopJob()), 'publishImmediate' -> EventBus.publish(StressImmediate__e)).
- `StressSharedNoteWriter` (shared unit) and `StressOwnNoteWriter` (OwnUnitOfWork): on Value__c change, update parent Note__c.
- `StressBypassingWriter`: inside its action sets bypass().sObject(StressMaster__c), registers a StressMaster__c insert, clears the bypass in finally.
- `StressPlain`: hand-written baseline (`active`, `populators`, `validators`).
- `StressConfig`: static knobs (`populatorMode`, `validatorMode`, `writerMode`, `maxLevel`, `fanOut`, `throwAtLevel`, `continueOnErrorLevel`, `knobs` map + `knob(name, default)`).

## Observability
- `StressLogger` is the org's only `TriggerOrchestrator.Logger`. Static `logCalls`, `flushCalls`, `countByKey` (handler|operation|exception type), `entries` (first 200 messages), `mode` = 'SUMMARY' or 'DOC' (DOC buffers one map per error with the joined record Ids, message and stack trace until flush, like the documented event Logger; `docBufferPeak`). `StressLogger.summary()`.
- `StressProbe`: `inc/get` counters, `runs` and `runsByKey` (one per library run, recorded when the orchestrator builds its handler list), `maxHeapAtRunStart`, `limitsNow()`, `diff(before, after)`, `note(text)` (prints a STRESS_NOTE line immediately, survives a later LimitException), `debugRuns = true` (prints a STRESS_NOTE per run with cpu/heap/soql/dml), `emit(scenario, Map)` (prints the STRESS_RESULT JSON with counters, runs and logger summary).

## Script pattern
```apex
Map<String, Object> r = new Map<String, Object>();
Savepoint sp = Database.setSavepoint();
try {
    // register handlers, build data, Map<String, Object> before = StressProbe.limitsNow(); DML; r.put('delta', StressProbe.diff(before, StressProbe.limitsNow()));
} catch (Exception e) {
    r.put('exception', e.getTypeName() + ': ' + e.getMessage());
}
Database.rollback(sp);
StressProbe.emit('name', r);
```
Statics survive the rollback, so read counters after it. Anonymous Apex runs with synchronous limits (10 s CPU, 6 MB heap, 100 SOQL, 150 DML, 10,000 DML rows). A System.LimitException cannot be caught: the run fails, parse.py prints the exception, and only STRESS_NOTE lines printed before it survive. Gotchas: `bulk` is a reserved word; cast `Database.query(...)[0]`.
