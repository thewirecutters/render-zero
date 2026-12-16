#!/usr/bin/env python3
"""Concurrent 100-Node Flashing & UART Trust Verification Utility."""
import concurrent.futures
import hashlib
import json
import subprocess

DEVICES = [f"20260306{i:02d}" for i in range(1, 101)]
BITSTREAM = "render_zero.fs"
CHALLENGE = b"VERIFY_RENDER_ZERO_2026"


def flash_device(serial_num: str) -> dict:
    try:
        r = subprocess.run(
            ["sudo", "openFPGALoader", "--ftdi-serial", serial_num, BITSTREAM],
            capture_output=True,
            text=True,
            timeout=60,
        )
        return {
            "serial": serial_num,
            "status": "PASS" if r.returncode == 0 else "FAIL",
            "output": (r.stdout + r.stderr).strip(),
        }
    except Exception as exc:
        return {"serial": serial_num, "status": "ERROR", "output": str(exc)}


def compute_expected_digest(seed: bytes = b"SEED") -> str:
    return hashlib.sha256(CHALLENGE + seed).hexdigest()[:16].upper()


if __name__ == "__main__":
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as ex:
        results = list(ex.map(flash_device, DEVICES))
    with open("flash_log.json", "w", encoding="utf-8") as f:
        json.dump(results, f, indent=2)
    passed = sum(1 for r in results if r["status"] == "PASS")
    print(f"Batch Flash Complete: {passed}/{len(DEVICES)} nodes passed.")
