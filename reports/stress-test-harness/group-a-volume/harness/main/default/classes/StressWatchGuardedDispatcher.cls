public class StressWatchGuardedDispatcher extends StressWatchDispatcher implements AfterUpdate.RecursionGuard {
    public Integer maxRunsPerRecordOnAfterUpdate() {
        return (Integer) StressConfig.knob('watchGuard', 3);
    }

    protected override String counterName() {
        return 'watchGuarded';
    }
}
