public class StressOpportunityChainWriter implements AfterInsert.Writer {
    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return record.equals(Opportunity.Name, 'CHAIN');
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        unitOfWork.toInsert(new Case(Subject = 'CHAIN', AccountId = (Id) record.get(Opportunity.AccountId), Origin = 'Web', Status = 'New'));
    }
}
