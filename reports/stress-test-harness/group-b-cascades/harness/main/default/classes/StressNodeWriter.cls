public virtual class StressNodeWriter implements AfterInsert.Writer, AfterUpdate.Writer {
    private String cachedName;

    public String handlerName() {
        if (this.cachedName == null) {
            this.cachedName = String.valueOf(this).substringBefore(':');
        }
        return this.cachedName;
    }

    public Boolean writeOnAfterInsertWhen(TriggerTypes.InsertRecord record) {
        return this.qualifies((Id) record.get(StressNode__c.Parent__c), (String) record.get(StressNode__c.Status__c));
    }

    public void writeOnAfterInsert(TriggerTypes.InsertRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        this.write(record.getId(), (Id) record.get(StressNode__c.Parent__c), unitOfWork);
    }

    public Boolean writeOnAfterUpdateWhen(TriggerTypes.UpdateRecord record) {
        return record.isChanged(StressNode__c.Value__c) && this.qualifies((Id) record.get(StressNode__c.Parent__c), (String) record.get(StressNode__c.Status__c));
    }

    public void writeOnAfterUpdate(TriggerTypes.UpdateRecord record, TriggerTypes.UnitOfWork unitOfWork) {
        this.write(record.getId(), (Id) record.get(StressNode__c.Parent__c), unitOfWork);
    }

    private Boolean qualifies(Id parentId, String status) {
        if (status == 'LEAF' || StressConfig.writerMode == 'NOOP') {
            return false;
        }
        if (StressConfig.writerMode == 'UPDATE_PARENT') {
            return parentId != null;
        }
        return true;
    }

    private void write(Id recordId, Id parentId, TriggerTypes.UnitOfWork unitOfWork) {
        String mode = StressConfig.writerMode;
        if (mode == 'UPDATE_PARENT') {
            unitOfWork.toUpdate(new StressNode__c(Id = parentId, Note__c = this.handlerName()));
        } else if (mode == 'INSERT_TASK') {
            unitOfWork.toInsert(new Task(WhatId = recordId, Subject = this.handlerName(), ActivityDate = Date.today()));
        } else if (mode == 'INSERT_LEAF') {
            unitOfWork.toInsert(new StressNode__c(Name = this.handlerName(), Parent__c = recordId, Status__c = 'LEAF'));
        } else if (mode == 'UPDATE_SELF') {
            unitOfWork.toUpdate(new StressNode__c(Id = recordId, Note__c = this.handlerName()));
        }
    }
}
