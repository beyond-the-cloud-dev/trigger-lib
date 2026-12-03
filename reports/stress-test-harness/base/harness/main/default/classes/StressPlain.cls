public without sharing class StressPlain {
    public static Boolean active = false;
    public static Integer populators = 0;
    public static Integer validators = 0;

    public static void run() {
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
