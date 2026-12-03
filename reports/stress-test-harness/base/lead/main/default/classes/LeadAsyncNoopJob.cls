public without sharing class LeadAsyncNoopJob implements Queueable {
    private String label;

    public LeadAsyncNoopJob(String label) {
        this.label = label;
    }

    public void execute(QueueableContext context) {
        System.debug(LoggingLevel.ERROR, 'LeadAsyncNoopJob ' + this.label);
    }
}
