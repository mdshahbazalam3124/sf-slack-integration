public without sharing class SlackCalloutQueueable implements Queueable, Database.AllowsCallouts {
    private String webhookPath;
    private String payload;

    public SlackCalloutQueueable(String webhookPath, String payload) {
        this.webhookPath = webhookPath;
        this.payload = payload;
    }

    public void execute(QueueableContext qc) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Slack_Hooks' + webhookPath);
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setBody(payload);

        Http http = new Http();
        HTTPResponse res = http.send(req);
        if (res.getStatusCode() >= 400) {
            System.debug('Slack callout failed: ' + res.getStatus() + ' body=' + res.getBody());
        }
    }
}