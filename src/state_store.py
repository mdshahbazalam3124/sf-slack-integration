import json
import os
from typing import Dict, List, Optional, Tuple


class JsonStateStore:
    def __init__(self, state_file_path: str) -> None:
        self.state_file_path = state_file_path
        state_dir = os.path.dirname(state_file_path)
        if state_dir and not os.path.exists(state_dir):
            os.makedirs(state_dir, exist_ok=True)

    def load_state(self) -> Tuple[Optional[str], List[str]]:
        if not os.path.exists(self.state_file_path):
            return None, []
        try:
            with open(self.state_file_path, "r", encoding="utf-8") as f:
                data: Dict = json.load(f)
            return data.get("last_checkpoint"), data.get("ids_at_checkpoint", [])
        except Exception:
            return None, []

    def save_state(self, last_checkpoint: str, ids_at_checkpoint: List[str]) -> None:
        payload = {
            "last_checkpoint": last_checkpoint,
            "ids_at_checkpoint": ids_at_checkpoint,
        }
        with open(self.state_file_path, "w", encoding="utf-8") as f:
            json.dump(payload, f)