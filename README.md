# Salesforce → Slack High-Priority Case Alerts

This service polls Salesforce for High-priority `Case` changes and sends alerts to Slack.

## Quick start

1) Create a Slack Incoming Webhook (recommended) or a Slack Bot token and target channel.

2) Create a Salesforce API user (or use an existing one) and obtain:
- Username
- Password
- Security token
- Domain: `login` (prod) or `test` (sandbox)

3) Configure environment variables:

```
cp .env.example .env
# Edit .env and fill in Salesforce + Slack values
```

4) Install dependencies and run locally:

```
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python -m src.main
```

The service will:
- On first run, look back `INITIAL_LOOKBACK_MINUTES` for recent High-priority Cases
- Poll every `POLL_INTERVAL_SECONDS`
- Send a Slack message per matching Case
- Persist progress to `STATE_FILE_PATH` to avoid duplicate alerts

## Configuration

Environment variables (see `.env.example`):
- `SF_USERNAME`, `SF_PASSWORD`, `SF_SECURITY_TOKEN`, `SF_DOMAIN`
- `SF_INSTANCE_DOMAIN` (optional). If omitted, inferred automatically.
- Slack (choose one):
  - `SLACK_WEBHOOK_URL` (simplest)
  - or `SLACK_BOT_TOKEN` + `SLACK_CHANNEL`
- `POLL_INTERVAL_SECONDS` (default 60)
- `INITIAL_LOOKBACK_MINUTES` (default 60)
- `STATE_FILE_PATH` (default `.state/case_alert_state.json`)

## Message format
Each alert includes Case number, subject, status, owner (if present), account (if present), and a direct Lightning link to the Case.

## Notes
- This uses Salesforce REST via `simple-salesforce` and a time-based query on `LastModifiedDate` for deduplication.
- If you prefer real-time delivery via Platform Events or Change Data Capture, we can add a CometD listener in a follow-up.
