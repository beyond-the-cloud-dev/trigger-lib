public class StressCascadeWriterCOE extends StressCascadeWriter implements AfterInsert.ContinueOnError {
    public override Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        Integer level = this.levelOf(record);
        return record.equals(StressNode__c.Status__c, 'CASCADE') && level < StressConfig.maxLevel && level == StressConfig.continueOnErrorLevel;
    }
}
