public without sharing class StressProbe {
    public static Map<String, Integer> counters = new Map<String, Integer>();
    public static List<String> events = new List<String>();
    public static Integer eventCap = 400;
    public static Integer runs = 0;
    public static Map<String, Integer> runsByKey = new Map<String, Integer>();
    public static Integer maxHeapAtRunStart = 0;
    public static Integer maxCpuAtRunStart = 0;
    public static Boolean traceRuns = false;
    public static Boolean debugRuns = false;
    public static Boolean sampleHeapAtRunStart = true;

    public static void recordRun(SObjectType objectType, System.TriggerOperation operation, Integer size) {
        runs++;
        String runKey = String.valueOf(objectType) + ':' + operation.name();
        runsByKey.put(runKey, (runsByKey.get(runKey) ?? 0) + 1);
        maxCpuAtRunStart = Math.max(maxCpuAtRunStart, Limits.getCpuTime());
        if (!sampleHeapAtRunStart && !traceRuns && !debugRuns) {
            return;
        }
        Integer heapNow = Limits.getHeapSize();
        maxHeapAtRunStart = Math.max(maxHeapAtRunStart, heapNow);
        String line = 'RUN#' + runs + ' ' + runKey + ' size=' + size + ' cpu=' + Limits.getCpuTime() + ' heap=' + heapNow + ' soql=' + Limits.getQueries() + ' dml=' + Limits.getDmlStatements() + ' dmlRows=' + Limits.getDmlRows();
        if (traceRuns) {
            event(line);
        }
        if (debugRuns) {
            System.debug(LoggingLevel.ERROR, 'STRESS_NOTE ' + line);
        }
    }

    public static void inc(String counterKey) {
        inc(counterKey, 1);
    }

    public static void inc(String counterKey, Integer delta) {
        counters.put(counterKey, (counters.get(counterKey) ?? 0) + delta);
    }

    public static Integer get(String counterKey) {
        return counters.get(counterKey) ?? 0;
    }

    public static void note(String description) {
        System.debug(LoggingLevel.ERROR, 'STRESS_NOTE ' + description);
    }

    public static void event(String description) {
        if (events.size() < eventCap) {
            events.add(description);
        }
    }

    public static Map<String, Object> limitsNow() {
        return new Map<String, Object>{
            'cpu' => Limits.getCpuTime(),
            'heap' => Limits.getHeapSize(),
            'soql' => Limits.getQueries(),
            'queryRows' => Limits.getQueryRows(),
            'dml' => Limits.getDmlStatements(),
            'dmlRows' => Limits.getDmlRows(),
            'immediateEvents' => Limits.getPublishImmediateDML(),
            'queueables' => Limits.getQueueableJobs()
        };
    }

    public static Map<String, Object> diff(Map<String, Object> before, Map<String, Object> after) {
        Map<String, Object> result = new Map<String, Object>();
        for (String limitName : after.keySet()) {
            result.put(limitName, (Integer) after.get(limitName) - (Integer) before.get(limitName));
        }
        return result;
    }

    public static void emit(String scenario, Map<String, Object> result) {
        result.put('scenario', scenario);
        result.put('counters', counters);
        result.put('runs', runs);
        result.put('runsByKey', runsByKey);
        result.put('maxHeapAtRunStart', maxHeapAtRunStart);
        result.put('logger', StressLogger.summary());
        if (!events.isEmpty()) {
            result.put('events', events);
        }
        result.put('limitsAtEmit', limitsNow());
        System.debug(LoggingLevel.ERROR, 'STRESS_RESULT ' + JSON.serialize(result));
    }
}
