public class StressSelfLoopNoteGuardedWriter extends StressSelfLoopNoteWriter implements AfterUpdate.RecursionGuard {
    public Integer maxRunsPerRecordOnAfterUpdate() {
        return (Integer) StressConfig.knob('noteLoopGuard', 3);
    }
}
