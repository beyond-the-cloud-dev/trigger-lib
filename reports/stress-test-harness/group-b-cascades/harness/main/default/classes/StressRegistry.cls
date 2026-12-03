public without sharing class StressRegistry {
    public interface Factory {
        Object create();
    }

    private static Map<String, List<Object>> specsByKey = new Map<String, List<Object>>();

    public static void register(SObjectType objectType, System.TriggerOperation operation, List<Object> specs) {
        specsByKey.put(key(objectType, operation), new List<Object>(specs));
    }

    public static void add(SObjectType objectType, System.TriggerOperation operation, Object spec) {
        String registrationKey = key(objectType, operation);
        if (!specsByKey.containsKey(registrationKey)) {
            specsByKey.put(registrationKey, new List<Object>());
        }
        specsByKey.get(registrationKey).add(spec);
    }

    public static void clear() {
        specsByKey.clear();
    }

    public static List<Object> handlersFor(System.TriggerOperation operation) {
        List<SObject> rows = Trigger.new ?? Trigger.old;
        SObjectType objectType = rows.getSObjectType();
        StressProbe.recordRun(objectType, operation, rows.size());
        List<Object> handlers = new List<Object>();
        for (Object spec : specsByKey.get(key(objectType, operation)) ?? new List<Object>()) {
            if (spec instanceof System.Type) {
                handlers.add(((System.Type) spec).newInstance());
            } else if (spec instanceof Factory) {
                handlers.add(((Factory) spec).create());
            } else {
                handlers.add(spec);
            }
        }
        return handlers;
    }

    public static List<Object> family(String containerClass, String prefix, Integer count) {
        List<Object> types = new List<Object>();
        for (Integer i = 1; i <= count; i++) {
            types.add(Type.forName(containerClass + '.' + prefix + String.valueOf(i).leftPad(3, '0')));
        }
        return types;
    }

    private static String key(SObjectType objectType, System.TriggerOperation operation) {
        return String.valueOf(objectType) + ':' + operation.name();
    }
}
