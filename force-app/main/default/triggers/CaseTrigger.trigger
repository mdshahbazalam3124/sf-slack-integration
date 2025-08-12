trigger CaseTrigger on Case (after insert, after update) {
    if (Trigger.isAfter) {
        CaseTriggerHandler.handleAfter(Trigger.new, Trigger.isUpdate ? Trigger.oldMap : null);
    }
}