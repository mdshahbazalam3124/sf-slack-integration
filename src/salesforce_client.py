import os
from datetime import datetime, timezone
from typing import Dict, List, Optional, Tuple

from simple_salesforce import Salesforce


def to_soql_datetime(dt: datetime) -> str:
    # Format: 2025-08-12T15:04:05Z (UTC)
    return dt.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def parse_sf_datetime(dt_str: str) -> datetime:
    # Salesforce returns like 2025-08-12T15:04:05.000+0000
    # Handle both Z and +0000
    try:
        if dt_str.endswith("Z"):
            return datetime.strptime(dt_str, "%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=timezone.utc)
        if dt_str.endswith("+0000"):
            return datetime.strptime(dt_str, "%Y-%m-%dT%H:%M:%S.000+0000").replace(tzinfo=timezone.utc)
    except Exception:
        pass
    # Fallback
    return datetime.fromisoformat(dt_str.replace("Z", "+00:00"))


class SalesforceClient:
    def __init__(self, username: str, password: str, security_token: str, domain: str) -> None:
        self.sf = Salesforce(username=username, password=password, security_token=security_token, domain=domain)
        # Derive instance domain from base_url if needed
        # base_url looks like: https://yourInstance.my.salesforce.com/services/data/vXX.X/
        base_url: str = self.sf.base_url
        self.instance_domain: str = base_url.split("//", 1)[-1].split("/", 1)[0]

    def get_instance_domain(self) -> str:
        return self.instance_domain

    def query_high_priority_cases_since(self, since_dt: datetime) -> List[Dict]:
        soql_since = to_soql_datetime(since_dt)
        soql = (
            "SELECT Id, CaseNumber, Subject, Priority, Status, Owner.Name, CreatedDate, LastModifiedDate, Account.Name "
            "FROM Case "
            f"WHERE Priority = 'High' AND LastModifiedDate > {soql_literal(soql_since)} "
            "ORDER BY LastModifiedDate ASC "
            "LIMIT 2000"
        )
        results = self.sf.query_all(soql)
        return results.get("records", [])


def soql_literal(value: str) -> str:
    # Wrap value in single quotes and escape as needed
    v = value.replace("'", "\\'")
    return f"'{v}'"