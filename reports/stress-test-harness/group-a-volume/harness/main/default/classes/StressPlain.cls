public without sharing class StressPlain {
    public static Boolean active = false;
    public static Integer populators = 0;
    public static Integer validators = 0;
    public static Integer dispatchers = 0;
    public static Integer noopWriters = 0;
    public static Integer deleteValidators = 0;

    public static void run() {
        if (Trigger.isAfter && !Trigger.isDelete && !Trigger.isUndelete) {
            runAfter();
            return;
        }
        if (Trigger.isBefore && Trigger.isDelete) {
            for (Integer handler = 0; handler < deleteValidators; handler++) {
                for (StressNode__c node : (List<StressNode__c>) Trigger.old) {
                    if (node.Status__c == 'UNDELETABLE') {
                        node.addError('undeletable');
                    }
                }
            }
            return;
        }
        if (!Trigger.isBefore || Trigger.isDelete) {
            return;
        }
        List<StressNode__c> news = (List<StressNode__c>) Trigger.new;
        List<StressNode__c> olds = (List<StressNode__c>) Trigger.old;
        Integer size = news.size();
        for (Integer handler = 0; handler < populators; handler++) {
            for (Integer i = 0; i < size; i++) {
                StressNode__c node = news[i];
                Boolean qualifies = olds == null ? node.Name != null : node.Value__c != olds[i].Value__c;
                if (qualifies) {
                    node.Counter__c = (node.Counter__c ?? 0) + 1;
                }
            }
        }
        for (Integer handler = 0; handler < validators; handler++) {
            for (StressNode__c node : news) {
                if (node.Status__c == 'INVALID') {
                    node.addError('invalid');
                }
            }
        }
    }

    private static void runAfter() {
        List<StressNode__c> news = (List<StressNode__c>) Trigger.new;
        List<StressNode__c> olds = (List<StressNode__c>) Trigger.old;
        Integer size = news.size();
        for (Integer handler = 0; handler < dispatchers; handler++) {
            List<StressNode__c> qualified = new List<StressNode__c>();
            for (StressNode__c node : news) {
                if (StressConfig.knob('dispatcherQualifies', true) == true) {
                    qualified.add(node);
                }
            }
            if (!qualified.isEmpty()) {
                StressProbe.inc('dispatcher.records', qualified.size());
            }
        }
        for (Integer handler = 0; handler < noopWriters; handler++) {
            for (Integer i = 0; i < size; i++) {
                StressNode__c node = news[i];
                Boolean changed = olds == null || node.Value__c != olds[i].Value__c;
                if (changed && node.Status__c != 'LEAF' && StressConfig.writerMode != 'NOOP') {
                    StressProbe.inc('plainWriter.qualified');
                }
            }
        }
    }
}
