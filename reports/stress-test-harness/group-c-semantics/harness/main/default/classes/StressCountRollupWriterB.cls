public class StressCountRollupWriterB extends StressCountRollupWriter {
    protected override String countedStatus() {
        return 'INCR2';
    }
}
