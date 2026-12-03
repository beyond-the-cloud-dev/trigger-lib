public without sharing class LeadAsyncUpdateBatch implements Database.Batchable<SObject> {
    private String batchTag;
    private String rating;

    public LeadAsyncUpdateBatch(String batchTag, String rating) {
        this.batchTag = batchTag;
        this.rating = rating;
    }

    public Database.QueryLocator start(Database.BatchableContext context) {
        return Database.getQueryLocator([SELECT Id FROM Lead WHERE Company = :this.batchTag]);
    }

    public void execute(Database.BatchableContext context, List<Lead> leads) {
        for (Lead lead : leads) {
            lead.Rating = this.rating;
        }
        update leads;
    }

    public void finish(Database.BatchableContext context) {
    }
}
