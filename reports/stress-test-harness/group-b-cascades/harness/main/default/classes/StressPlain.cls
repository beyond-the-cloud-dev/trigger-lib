public without sharing class StressPlain {
    public static Boolean active = false;
    public static Integer populators = 0;
    public static Integer validators = 0;
    public static Boolean cascade = false;

    public static void run() {
        if (cascade) {
            List<SObject> rows = Trigger.new ?? Trigger.old;
            StressProbe.recordRun(rows.getSObjectType(), Trigger.operationType, rows.size());
            if (Trigger.isAfter && Trigger.isInsert) {
                StressPlainCascade.afterInsert((List<StressNode__c>) Trigger.new);
            }
            return;
        }
        if (!Trigger.isBefore || Trigger.isDelete) {
            return;
        }
        for (Integer handler = 0; handler < populators; handler++) {
            for (StressNode__c node : (List<StressNode__c>) Trigger.new) {
                if (node.Name != null) {
                    node.Counter__c = (node.Counter__c ?? 0) + 1;
                }
            }
        }
        for (Integer handler = 0; handler < validators; handler++) {
            for (StressNode__c node : (List<StressNode__c>) Trigger.new) {
                if (node.Status__c == 'INVALID') {
                    node.addError('invalid');
                }
            }
        }
    }
}
