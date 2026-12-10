---
description: 'TriggerOrchestrator reference: runFromMetadata() from the trigger, the bypass() builder, the Logger and Error interfaces, and TriggerLibException.'
---

# TriggerOrchestrator

The class your trigger calls. It runs your handlers, switches them off from Apex, and sends their errors to your Logger.

## runFromMetadata {#run-from-metadata}

Runs the handlers that [`TriggerHandler__mdt`](/1.2.0/api/custom-metadata#trigger-handler) records register for the trigger's object and context. The trigger's package never refers to the handlers, so they can live in packages that depend on it.

**Signature**

```apex
public static void runFromMetadata()
```

**Example**

```trigger [ContactTrigger.trigger]
trigger ContactTrigger on Contact(before insert, after insert, before update, after update, before delete, after delete, after undelete) {
    TriggerOrchestrator.runFromMetadata();
}
```

- **List every event in the trigger.** A context without handler records does nothing.
- **Once per chunk.** Every context and every chunk of records (up to 200 in insert and update) is a separate run. Each run creates the registered classes again with their public no-argument constructor, so keep constructors cheap.
- **A record runs its class in the one context whose field, such as `BeforeInsert__c`, names the object,** unless its `Bypass__c` is checked or the user has its `BypassPermission__c`. A class that runs in several contexts has a record per context, each with its own `Order__c`.
- **`Order__c` is run order** within the context, lowest first. It is required. Ties run in class name order. Each handler goes through every record of the chunk before the next handler starts.
- **One role per class.** A class that implements two roles runs only as the first: Populator over Validator, Validator over Writer, Writer over Dispatcher. A class that implements only the context's `Handler` interface does nothing.
- **Switched off, it returns at once.** `bypass()` or a [`TriggerObject__mdt`](/1.2.0/api/custom-metadata#trigger-object) record can switch off the object.
- **A record that cannot run throws.** A class that is not found, does not implement the context's `Handler` interface or cannot be created fails the save with a `TriggerTypes.TriggerLibException`.

## bypass {#bypass}

**Signature**

```apex
public static TriggerOrchestrator.Bypassable bypass()

public interface Bypassable {
    Bypassable sObject(SObjectType sObjectType);
    Bypassable orchestrator(System.Type orchestrator);
    Bypassable handler(System.Type handler);
    void all();
    Bypassable clearFor(SObjectType sObjectType);
    Bypassable clearFor(System.Type handlerOrOrchestrator);
    void clear();
}
```

| Method | Bypasses |
|---|---|
| `sObject(Account.SObjectType)` | every run on that object |
| `handler(X.class)` | that handler in every context |
| `all()` | every run |

| Method | Ends |
|---|---|
| `clearFor(Account.SObjectType)` | the bypass of that object |
| `clearFor(X.class)` | the bypass of that handler |
| `clear()` | every bypass |

**Example**

```apex
TriggerOrchestrator.bypass().sObject(Account.SObjectType).handler(ContactFollowUpTaskWriter.class);
try {
    insert contacts;
} finally {
    TriggerOrchestrator.bypass().clearFor(Account.SObjectType).clearFor(ContactFollowUpTaskWriter.class);
}
```

- **Lasts for the transaction.** A bypass stays on until `clearFor(…)` or `clear()` ends it. Call one of them in a `finally` block.
- **`clearFor(…)` ends only that bypass.** The others stay on, also `all()` and those a caller set. A bypass set twice ends with one `clearFor(…)`. `clear()` ends them all.
- **Top-level classes only.** `handler(X.class)` never matches an inner class. For an inner handler, use a [`TriggerHandler__mdt`](/1.2.0/api/custom-metadata#trigger-handler) record or the Bypassable add-on.
- **Only Trigger Lib handlers.** Flows, validation rules and other triggers still run.

## Logger {#logger}

**Signature**

```apex
public interface Logger {
    void log(TriggerOrchestrator.Error error);
    void flush();
}
```

- **`log(error)`** runs for every exception in a handler's turn, before the library rethrows it or ContinueOnError swallows it.
- **Recursion is logged, not thrown.** In the update contexts, each record that comes back to a handler at its recursion depth logs one [recursion error](#triggerlibexception), from inside the record loop. Keep `log()` free of SOQL and DML there, or the library's guards throw.
- **`flush()`** runs at the end of each outermost run, also when it failed. After a save fails with `maximum trigger depth exceeded`, it does not run again in that transaction.
- **Found automatically.** Implement it in one class and register nothing. With two implementations, the first call to `runFromMetadata` or `bypass()` throws.
- **Not logged:** exceptions outside a handler's turn, listed in [Errors & Logging](/1.2.0/guide/error-handling#never-logged).

## Error {#error}

`Logger.log` receives one `Error` per exception.

**Signature**

```apex
public interface Error {
    String getHandlerName();
    SObjectType getSObjectType();
    System.Exception getException();
    System.TriggerOperation getOperation();
    Set<Id> getRecordIds();
}
```

- **`getHandlerName()`** is the handler's class name without the outer class.
- **`getRecordIds()`** holds every record of the chunk, not only the qualified ones. A recursion error holds only the record that reached the depth. It is empty in before insert and for platform events.

## TriggerLibException {#triggerlibexception}

`TriggerTypes.TriggerLibException` is the one exception the library throws, from the record API and from the run. It is public, so you can catch it by type. The library rethrows it even with ContinueOnError.

| Message | Thrown when |
|---|---|
| `Called outside of a trigger context.` | `runFromMetadata` is called outside a trigger |
| `Multiple implementations of TriggerOrchestrator.Logger found. Only one implementation is allowed.` | the org has two Logger classes |
| `Handler class <Class> was not found.` | a `TriggerHandler__mdt` record names a class that does not exist or is not public |
| `Handler class <Class> does not implement <Ctx>.Handler.` | a `TriggerHandler__mdt` record names the object in a context whose `Handler` interface the class does not implement; the `btcdev` package prints `btcdev.<Ctx>.Handler` |
| `Handler class <Class> could not be instantiated.` | the class has no public no-argument constructor, or its constructor threw; the cause holds the original exception |
| `<Handler> performed DML in before insert. Move that work to an after insert Writer.` | a before insert Populator or Validator ran DML or published an immediate event |
| `<Handler> performed DML in before update. Move that work to an after update Writer.` | the same in before update |
| `<Handler> performed DML in <predicate> or <action>. Register that work in the unit of work.` | in before delete or an after context, a Writer's predicate or action ran DML. A Validator or a Dispatcher gets `Move that work to a <context> Writer.` instead, and a Dispatcher's message names only its predicate |
| `<Handler> performed SOQL in <predicate> or <action>. Move that query to a ParentQuery or a RelatedQuery.` | a predicate or a per-record action ran its own SOQL, in any context. A Dispatcher's message names only its predicate. Update contexts add PriorParentQuery, and delete contexts name it instead of ParentQuery. Parents and providers the library loads do not count |
| `<Handler> qualified a record in addErrorOn<Ctx>When but attached no error in addErrorOn<Ctx>.` | a Validator's predicate returned true and its error method attached no error |
| `<Object> has no record types, so isRecordType cannot be used on it.` | `isRecordType` or `isNotRecordType` on an object without record types; the message names the method |
| `No related records provider named <name> is declared. Return it from the queryRelatedOn method of the handler first.` | `getRelated` with a name the handler's RelatedQuery did not return |

Code that fires the trigger through DML gets a `DmlException` that contains the original message.

One message is logged and never thrown: `<Handler> reached the recursion depth of <depth> on record <Id> in <context>.` A Populator, Writer or Dispatcher logs it for each record that comes back after `<depth>` runs in the transaction: 3, or what its RecursionGuard returns. Without RecursionGuard the handler keeps running. With it, the record is skipped.
