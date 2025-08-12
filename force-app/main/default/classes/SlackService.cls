public with sharing class SlackService {
    public static void sendHighPriorityCaseAlert(List<Case> casesForAlert) {
        Slack_Settings__c settings = Slack_Settings__c.getOrgDefaults();
        if (settings == null || !Boolean.valueOf(settings.Enable_Case_High_Priority_Alerts__c) || String.isBlank(settings.Webhook_Path__c)) {
            return;
        }
        String payload = buildSlackPayload(casesForAlert);
        System.enqueueJob(new SlackCalloutQueueable(settings.Webhook_Path__c, payload));
    }

    private static String buildSlackPayload(List<Case> casesForAlert) {
        Map<String, Object> payload = new Map<String, Object>();
        String noun = casesForAlert.size() == 1 ? 'case' : 'cases';
        payload.put('text', 'High-priority Salesforce ' + noun + ' created/updated');
        List<Object> attachments = new List<Object>();
        for (Case c : casesForAlert) {
            Map<String, Object> attachment = new Map<String, Object>();
            attachment.put('fallback', 'Case ' + c.CaseNumber + ' - ' + c.Subject);
            attachment.put('color', '#D72D34');
            List<Object> fields = new List<Object>();
            fields.add(new Map<String, Object>{ 'title' => 'Case', 'value' => String.valueOf(c.CaseNumber), 'short' => true });
            fields.add(new Map<String, Object>{ 'title' => 'Subject', 'value' => String.valueOf(c.Subject), 'short' => true });
            fields.add(new Map<String, Object>{ 'title' => 'Priority', 'value' => String.valueOf(c.Priority), 'short' => true });
            fields.add(new Map<String, Object>{ 'title' => 'Status', 'value' => String.valueOf(c.Status), 'short' => true });
            if (c.OwnerId != null) {
                fields.add(new Map<String, Object>{ 'title' => 'Owner', 'value' => '/' + c.OwnerId, 'short' => true });
            }
            attachment.put('fields', fields);
            attachments.add(attachment);
        }
        if (!attachments.isEmpty()) {
            payload.put('attachments', attachments);
        }
        return JSON.serialize(payload);
    }
}