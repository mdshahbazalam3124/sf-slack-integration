public with sharing class CaseTriggerHandler {
    public static void handleAfter(List<Case> newRecords, Map<Id, Case> oldMap) {
        List<Case> toAlert = new List<Case>();
        for (Case c : newRecords) {
            if (isHighPriorityTransition(c, oldMap)) {
                toAlert.add(c);
            }
        }
        if (!toAlert.isEmpty()) {
            SlackService.sendHighPriorityCaseAlert(toAlert);
        }
    }

    private static Boolean isHighPriorityTransition(Case record, Map<Id, Case> oldMap) {
        if (record.Priority == 'High') {
            if (oldMap == null || !oldMap.containsKey(record.Id)) {
                return true;
            }
            Case previous = oldMap.get(record.Id);
            return previous.Priority != 'High';
        }
        return false;
    }
}