import os
import time
import logging
from datetime import datetime, timedelta, timezone
from typing import List, Dict, Tuple

from dotenv import load_dotenv

from .state_store import JsonStateStore
from .salesforce_client import SalesforceClient, parse_sf_datetime
from .slack_client import SlackClient


def load_config() -> dict:
    load_dotenv()
    return {
        "sf_username": os.getenv("SF_USERNAME"),
        "sf_password": os.getenv("SF_PASSWORD"),
        "sf_security_token": os.getenv("SF_SECURITY_TOKEN"),
        "sf_domain": os.getenv("SF_DOMAIN", "login"),
        "sf_instance_domain": os.getenv("SF_INSTANCE_DOMAIN"),
        "slack_webhook_url": os.getenv("SLACK_WEBHOOK_URL"),
        "slack_bot_token": os.getenv("SLACK_BOT_TOKEN"),
        "slack_channel": os.getenv("SLACK_CHANNEL"),
        "poll_interval_seconds": int(os.getenv("POLL_INTERVAL_SECONDS", "60")),
        "state_file_path": os.getenv("STATE_FILE_PATH", ".state/case_alert_state.json"),
        "initial_lookback_minutes": int(os.getenv("INITIAL_LOOKBACK_MINUTES", "60")),
    }


def compute_initial_checkpoint(now_utc: datetime, initial_lookback_minutes: int) -> datetime:
    return now_utc - timedelta(minutes=initial_lookback_minutes)


def format_case_link(instance_domain: str, case_id: str) -> str:
    # Lightning record URL
    return f"https://{instance_domain}/lightning/r/Case/{case_id}/view"


def build_slack_message(case: Dict, instance_domain: str) -> str:
    case_id = case.get("Id")
    case_number = case.get("CaseNumber")
    subject = case.get("Subject") or "(no subject)"
    status = case.get("Status")
    owner_name = (case.get("Owner") or {}).get("Name")
    account_name = (case.get("Account") or {}).get("Name")

    link = format_case_link(instance_domain, case_id)
    parts = [
        f"High-priority Case alert: #{case_number}",
        f"Subject: {subject}",
        f"Status: {status}",
    ]
    if owner_name:
        parts.append(f"Owner: {owner_name}")
    if account_name:
        parts.append(f"Account: {account_name}")
    parts.append(f"Link: {link}")
    return "\n".join(parts)


def main() -> None:
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
    cfg = load_config()

    required = ["sf_username", "sf_password", "sf_security_token"]
    for k in required:
        if not cfg[k]:
            raise RuntimeError(f"Missing required config: {k}")

    state = JsonStateStore(cfg["state_file_path"])
    last_checkpoint_str, ids_at_checkpoint = state.load_state()

    now_utc = datetime.now(timezone.utc)
    if last_checkpoint_str:
        last_checkpoint = parse_sf_datetime(last_checkpoint_str)
    else:
        last_checkpoint = compute_initial_checkpoint(now_utc, cfg["initial_lookback_minutes"])
        ids_at_checkpoint = []

    sf_client = SalesforceClient(
        username=cfg["sf_username"],
        password=cfg["sf_password"],
        security_token=cfg["sf_security_token"],
        domain=cfg["sf_domain"],
    )

    instance_domain = cfg["sf_instance_domain"] or sf_client.get_instance_domain()

    slack = SlackClient(
        webhook_url=cfg["slack_webhook_url"],
        bot_token=cfg["slack_bot_token"],
        channel=cfg["slack_channel"],
    )

    logging.info("Starting Salesforce→Slack high-priority Case alert loop...")

    while True:
        try:
            cases = sf_client.query_high_priority_cases_since(last_checkpoint)
            new_last_checkpoint = last_checkpoint
            new_ids_at_checkpoint: List[str] = list(ids_at_checkpoint)

            for c in cases:
                lm = parse_sf_datetime(c["LastModifiedDate"])
                cid = c["Id"]

                if lm == last_checkpoint and cid in ids_at_checkpoint:
                    continue

                if lm > new_last_checkpoint:
                    new_last_checkpoint = lm
                    new_ids_at_checkpoint = [cid]
                elif lm == new_last_checkpoint:
                    if cid not in new_ids_at_checkpoint:
                        new_ids_at_checkpoint.append(cid)

                msg = build_slack_message(c, instance_domain)
                slack.send_message(msg)
                logging.info("Alert sent for Case %s (LastModified: %s)", c.get("CaseNumber"), c.get("LastModifiedDate"))

            # Persist checkpoint
            state.save_state(new_last_checkpoint.isoformat(), new_ids_at_checkpoint)
            last_checkpoint = new_last_checkpoint
            ids_at_checkpoint = new_ids_at_checkpoint
        except Exception as e:
            logging.exception("Error during polling: %s", e)

        time.sleep(cfg["poll_interval_seconds"])


if __name__ == "__main__":
    main()