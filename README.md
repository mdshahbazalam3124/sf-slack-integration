# sf-slack-integration

High-priority Salesforce Case alerts to Slack via Incoming Webhooks. Source-driven, deployable with Salesforce DX. Secrets are kept out of source using a Hierarchy Custom Setting and a Named Credential for the Slack host.

## What it does
- Triggers when a `Case` is created with Priority = `High` or updated to `High`.
- Enqueues an async callout to Slack and posts a rich message.
- Toggleable via the `Slack Settings` custom setting.

## Deploy
Prerequisites: Salesforce CLI installed and authenticated.

- Deploy to default org:
```bash
sfdx force:source:deploy -p force-app
```

- Or create a scratch org for testing:
```bash
sfdx force:org:create -f config/project-scratch-def.json -a slack-alert -s
sfdx force:source:push
```

## Org setup
1. Create a Slack Incoming Webhook (Slack App → Incoming Webhooks). Copy the generated webhook URL. It looks like `https://hooks.slack.com/services/TXXXXX/BXXXXX/XXXXXXXX`.
2. Named Credential (no secrets here):
   - Setup → Named Credentials → New
   - Label/Name: `Slack Hooks` / `Slack_Hooks`
   - URL: `https://hooks.slack.com`
   - Identity Type: `Anonymous`, Protocol: `HTTPS`
   - Save
3. Custom Setting value (stores only the path):
   - Setup → Custom Settings → `Slack Settings` → Manage → New
   - `Webhook Path`: paste only the path part from your Slack URL (everything after `https://hooks.slack.com`), e.g. `/services/TXXXXX/BXXXXX/XXXXXXXX`
   - `Enable Case High Priority Alerts`: checked
   - Save

## How it works
- `CaseTrigger` calls `CaseTriggerHandler` on `after insert` and `after update`.
- The handler collects records that are or became High priority, then calls `SlackService`.
- `SlackService` builds the payload and enqueues `SlackCalloutQueueable` to perform the HTTP callout to `callout:Slack_Hooks + Webhook Path`.

## Running tests
```bash
sfdx force:apex:test:run -r human -w 10
```

## Files
- `force-app/main/default/triggers/CaseTrigger.trigger`
- `force-app/main/default/classes/CaseTriggerHandler.cls`
- `force-app/main/default/classes/SlackService.cls`
- `force-app/main/default/classes/SlackCalloutQueueable.cls`
- `force-app/main/default/classes/SlackCaseAlertTests.cls`
- `force-app/main/default/objects/Slack_Settings__c/*` (custom setting)
- `force-app/main/default/namedCredentials/Slack_Hooks.namedCredential-meta.xml`
