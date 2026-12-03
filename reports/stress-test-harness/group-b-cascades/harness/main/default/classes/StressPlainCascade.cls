public without sharing class StressPlainCascade {
    public static void afterInsert(List<StressNode__c> nodes) {
        List<StressNode__c> children = new List<StressNode__c>();
        for (StressNode__c node : nodes) {
            Integer level = (node.Level__c ?? 0).intValue();
            if (node.Status__c == 'CASCADE' && level < StressConfig.maxLevel) {
                for (Integer i = 0; i < StressConfig.fanOut; i++) {
                    children.add(new StressNode__c(Name = 'L' + (level + 1), Level__c = level + 1, Parent__c = node.Id, Status__c = 'CASCADE'));
                }
            }
        }
        if (!children.isEmpty()) {
            insert children;
        }
    }
}
