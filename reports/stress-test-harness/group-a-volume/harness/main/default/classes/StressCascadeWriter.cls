public virtual class StressCascadeWriter implements AfterInsert.Writer {
    public virtual Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        Integer level = levelOf(record);
        return record.equals(StressNode__c.Status__c, 'CASCADE') && level < StressConfig.maxLevel && level != StressConfig.continueOnErrorLevel;
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        Integer level = levelOf(record);
        StressProbe.inc('cascade.level' + level);
        if (level == StressConfig.throwAtLevel) {
            throw new StressException('Cascade failure at level ' + level);
        }
        for (Integer i = 0; i < StressConfig.fanOut; i++) {
            unitOfWork.toInsert(new StressNode__c(Name = 'L' + (level + 1), Level__c = level + 1, Parent__c = record.getId(), Status__c = 'CASCADE'));
        }
    }

    protected Integer levelOf(TriggerTypes.InsertRecord record) {
        return ((Decimal) record.get(StressNode__c.Level__c) ?? 0).intValue();
    }
}
