public class StressSelfLoopGuardedWriter extends StressSelfLoopWriter implements AfterUpdate.RecursionGuard {
    public Integer maxRunsPerRecordOnAfterUpdate() {
        return (Integer) StressConfig.knob('loopGuard', 3);
    }
}
