public class StressNoopJob implements Queueable {
    public void execute(QueueableContext context) {
        System.debug(LoggingLevel.ERROR, 'StressNoopJob ran');
    }
}
