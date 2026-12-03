public without sharing class StressLogger implements TriggerOrchestrator.Logger {
    public static Integer logCalls = 0;
    public static Integer flushCalls = 0;
    public static Integer maxEntries = 200;
    public static List<String> entries = new List<String>();
    public static Map<String, Integer> countByKey = new Map<String, Integer>();
    public static String mode = 'SUMMARY';
    public static List<Map<String, String>> docBuffer = new List<Map<String, String>>();
    public static Integer docBufferPeak = 0;
    public static Integer flushedDocRows = 0;
    public static Integer maxRecordIdsPerError = 0;
    public static Integer heapAtLastLog = 0;

    public void log(TriggerOrchestrator.Error error) {
        logCalls++;
        Exception thrown = error.getException();
        String logKey = error.getHandlerName() + '|' + error.getOperation() + '|' + thrown.getTypeName();
        countByKey.put(logKey, (countByKey.get(logKey) ?? 0) + 1);
        Integer idCount = error.getRecordIds()?.size() ?? 0;
        maxRecordIdsPerError = Math.max(maxRecordIdsPerError, idCount);
        if (entries.size() < maxEntries) {
            entries.add(logKey + '|ids=' + idCount + '|' + thrown.getMessage()?.left(300));
        }
        if (mode == 'DOC') {
            docBuffer.add(
                new Map<String, String>{
                    'Handler' => error.getHandlerName(),
                    'Operation' => String.valueOf(error.getOperation()),
                    'Object' => String.valueOf(error.getSObjectType()),
                    'RecordIds' => String.join(new List<Id>(error.getRecordIds()), ','),
                    'Message' => thrown.getMessage(),
                    'StackTrace' => thrown.getStackTraceString()
                }
            );
            docBufferPeak = Math.max(docBufferPeak, docBuffer.size());
        }
        heapAtLastLog = Limits.getHeapSize();
    }

    public void flush() {
        flushCalls++;
        flushedDocRows += docBuffer.size();
        docBuffer.clear();
    }

    public static Map<String, Object> summary() {
        return new Map<String, Object>{
            'logCalls' => logCalls,
            'flushCalls' => flushCalls,
            'countByKey' => countByKey,
            'firstEntries' => entries.size() > 25 ? sliceOf(entries, 25) : entries,
            'docBufferPeak' => docBufferPeak,
            'docBufferNow' => docBuffer.size(),
            'flushedDocRows' => flushedDocRows,
            'maxRecordIdsPerError' => maxRecordIdsPerError,
            'heapAtLastLog' => heapAtLastLog
        };
    }

    private static List<String> sliceOf(List<String> source, Integer size) {
        List<String> slice = new List<String>();
        for (Integer i = 0; i < size && i < source.size(); i++) {
            slice.add(source[i]);
        }
        return slice;
    }
}
