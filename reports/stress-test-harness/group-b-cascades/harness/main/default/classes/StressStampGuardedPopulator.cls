public class StressStampGuardedPopulator extends StressStampPopulator implements BeforeUpdate.RecursionGuard {
    public StressStampGuardedPopulator(String marker) {
        super(marker);
    }

    public Integer maxRunsPerRecordOnBeforeUpdate() {
        return (Integer) StressConfig.knob('stampGuard', 3);
    }
}
