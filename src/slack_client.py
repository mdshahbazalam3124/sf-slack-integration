import os
import requests
from typing import Optional


class SlackClient:
    def __init__(self, webhook_url: Optional[str], bot_token: Optional[str], channel: Optional[str]) -> None:
        self.webhook_url = webhook_url
        self.bot_token = bot_token
        self.channel = channel

    def send_message(self, text: str) -> None:
        if self.webhook_url:
            self._post_via_webhook(text)
        elif self.bot_token and self.channel:
            self._post_via_bot(text)
        else:
            raise RuntimeError("No Slack configuration provided. Set SLACK_WEBHOOK_URL or SLACK_BOT_TOKEN + SLACK_CHANNEL.")

    def _post_via_webhook(self, text: str) -> None:
        resp = requests.post(self.webhook_url, json={"text": text})
        if resp.status_code >= 300:
            raise RuntimeError(f"Slack webhook error: {resp.status_code} {resp.text}")

    def _post_via_bot(self, text: str) -> None:
        headers = {
            "Authorization": f"Bearer {self.bot_token}",
            "Content-Type": "application/json; charset=utf-8",
        }
        payload = {
            "channel": self.channel,
            "text": text,
        }
        resp = requests.post("https://slack.com/api/chat.postMessage", headers=headers, json=payload)
        data = resp.json()
        if not data.get("ok"):
            raise RuntimeError(f"Slack API error: {data}")