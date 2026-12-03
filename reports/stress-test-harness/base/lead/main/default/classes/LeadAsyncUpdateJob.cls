public without sharing class LeadAsyncUpdateJob implements Queueable {
    private String batchTag;
    private String rating;

    public LeadAsyncUpdateJob(String batchTag, String rating) {
        this.batchTag = batchTag;
        this.rating = rating;
    }

    public void execute(QueueableContext context) {
        List<Lead> leads = [SELECT Id FROM Lead WHERE Company = :this.batchTag];
        for (Lead lead : leads) {
            lead.Rating = this.rating;
        }
        update leads;
    }
}
