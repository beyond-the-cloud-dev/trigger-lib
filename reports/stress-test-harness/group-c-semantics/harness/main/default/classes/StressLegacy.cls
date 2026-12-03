public without sharing class StressLegacy {
    public static Boolean active = false;
    public static String mode = 'RECORD';

    public static void run() {
        if (!active || !Trigger.isBefore || Trigger.isDelete) {
            return;
        }
        for (StressNode__c node : (List<StressNode__c>) Trigger.new) {
            if (node.Status__c != 'INVALID') {
                continue;
            }
            if (mode == 'FIELD') {
                node.Note__c.addError('Legacy trigger: note is required');
            } else {
                node.addError('Legacy trigger rejects the record');
            }
        }
    }
}
