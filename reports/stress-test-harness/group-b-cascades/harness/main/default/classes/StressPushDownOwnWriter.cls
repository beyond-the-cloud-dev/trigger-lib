public class StressPushDownOwnWriter extends StressPushDownWriter implements AfterUpdate.OwnUnitOfWork {
    public DML.Committable ownUnitOfWorkOnAfterUpdate() {
        return new DML().systemMode().withoutSharing().combineOnDuplicate();
    }
}
