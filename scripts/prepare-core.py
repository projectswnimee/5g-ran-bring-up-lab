"""Render lab-specific Open5GS configs and generate one local test subscriber."""

import json
import secrets
from pathlib import Path

import yaml


def main():
    root = Path("/var/lib/ran-lab")
    source = Path("/etc/open5gs")
    plmn = {"mcc": "001", "mnc": "01"}
    for nf in "nrf scp upf smf ausf udr udm pcf nssf bsf amf".split():
        config = yaml.safe_load((source / f"{nf}.yaml").read_text())
        config["logger"]["file"]["path"] = str(root / "logs" / f"{nf}.log")
        if nf == "amf":
            amf = config["amf"]
            for group in ("guami", "tai", "plmn_support"):
                amf[group][0]["plmn_id"] = plmn
            amf["tai"][0]["tac"] = 7
        if nf == "nrf":
            config["nrf"]["serving"][0]["plmn_id"] = plmn
        if nf in ("smf", "upf"):
            config[nf]["session"] = [
                {"subnet": "10.45.0.0/16", "gateway": "10.45.0.1"}
            ]
        (root / f"{nf}.yaml").write_text(yaml.safe_dump(config, sort_keys=False))

    profile = root / "subscriber.json"
    if not profile.exists():
        rate = {"value": 100, "unit": 2}
        ambr = {"downlink": rate, "uplink": rate}
        spare_digits = f"{secrets.randbelow(10**10):010d}"
        subscriber = {
            "schema_version": 1,
            "imsi": "00101" + spare_digits,
            "security": {
                "k": secrets.token_hex(16),
                "op": None,
                "opc": secrets.token_hex(16),
                "amf": "8000",
            },
            "slice": [{
                "sst": 1,
                "default_indicator": True,
                "session": [{
                    "name": "internet",
                    "type": 1,
                    "qos": {
                        "index": 9,
                        "arp": {
                            "priority_level": 8,
                            "pre_emption_capability": 1,
                            "pre_emption_vulnerability": 2,
                        },
                    },
                    "ambr": ambr,
                    "pcc_rule": [],
                }],
            }],
            "ambr": ambr,
            "access_restriction_data": 32,
            "network_access_mode": 0,
            "subscriber_status": 0,
            "operator_determined_barring": 0,
            "subscribed_rau_tau_timer": 12,
        }
        profile.write_text(json.dumps(subscriber, indent=2))

    subscriber = json.loads(profile.read_text())
    template = Path(__file__).resolve().parents[1] / "config" / "ue.example.conf"
    result = template.read_text()
    for name, value in {
        "IMSI": subscriber["imsi"],
        "IMEI": "000000000000000",
        "KEY": subscriber["security"]["k"],
        "OPC": subscriber["security"]["opc"],
    }.items():
        result = result.replace(f"@{name}@", value)
    (root / "ue.conf").write_text(result)


if __name__ == "__main__":
    main()
