import os
import sys
from pathlib import Path

APP_DIR = Path(__file__).resolve().parents[1] / "app"
os.chdir(APP_DIR)
sys.path.insert(0, str(APP_DIR))
os.environ.setdefault("ADMIN_API_TOKEN", "ci-admin-token-that-is-at-least-32-characters")
os.environ.setdefault("PDNS_API_KEY", "ci-pdns-api-key")

import pytest
from pydantic import ValidationError
from main import RecordChange, ZoneCreate, record_fqdn


def test_zone_name_normalizes_to_fqdn():
    zone = ZoneCreate(name="Example.COM", nameservers=["ns1.example.net", "ns2.example.net"])
    assert zone.name == "example.com."
    assert zone.nameservers[0] == "ns1.example.net."


def test_zone_rejects_invalid_domain():
    with pytest.raises(ValidationError):
        ZoneCreate(name="not a domain", nameservers=["ns1.example.net", "ns2.example.net"])


def test_record_fqdn_relative_and_apex():
    assert record_fqdn("www", "example.com.") == "www.example.com."
    assert record_fqdn("@", "example.com.") == "example.com."


def test_record_fqdn_blocks_zone_escape():
    with pytest.raises(ValueError):
        record_fqdn("attacker.example.net.", "example.com.")


def test_record_rejects_multiline_content():
    with pytest.raises(ValidationError):
        RecordChange(name="@", type="TXT", content="line one\nline two")
