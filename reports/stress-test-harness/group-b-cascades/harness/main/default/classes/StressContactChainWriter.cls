public class StressContactChainWriter implements AfterInsert.Writer {
    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(Contact.LastName, 'CHAIN') && record.isNotNull(Contact.AccountId);
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toInsert(new Opportunity(Name = 'CHAIN', AccountId = (Id) record.get(Contact.AccountId), StageName = 'Prospecting', CloseDate = Date.today().addDays(30)));
    }
}
