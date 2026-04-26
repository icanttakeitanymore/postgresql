#!/usr/bin/env python3
import psycopg2
import time
import os
import re
import logging
import signal
import sys

DSN = "host=/var/run/postgresql dbname=postgres user=postgres"
METRIC_FILE = "/var/lib/node_exporter/sync_slots.prom"
SLEEP = 3

running = True


# ---------- Logging setup ----------
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
)

logger = logging.getLogger("sync_slots")


# ---------- Graceful shutdown ----------
def handle_signal(signum, frame):
    global running
    logger.info("Received signal %s, shutting down...", signum)
    running = False


signal.signal(signal.SIGTERM, handle_signal)
signal.signal(signal.SIGINT, handle_signal)


# ---------- Helpers ----------
def extract_sync_name(raw: str) -> str:
    if not raw:
        return ""
    match = re.search(r'([a-zA-Z0-9.\-_]+)', raw)
    return match.group(1) if match else ""


def normalize(name: str) -> str:
    return name.replace('.', '_').replace('-', '_')


def sanitize_label(value: str) -> str:
    if not value:
        return "none"
    return re.sub(r'[^a-zA-Z0-9_\-]', '_', value)


def write_metrics(alive, slot_match, is_primary, slot_value, sync_value):
    slot_value = sanitize_label(slot_value)
    sync_value = sanitize_label(sync_value)

    tmp = METRIC_FILE + ".tmp"
    with open(tmp, "w") as f:
        f.write(f"sync_slots_loop_alive {alive}\n")
        f.write(f"sync_slots_match {slot_match}\n")
        f.write(
            f'sync_slots_is_primary'
            f'{{slot="{slot_value}",sync_standby="{sync_value}"}} {is_primary}\n'
        )
    os.replace(tmp, METRIC_FILE)


# ---------- Main loop ----------
logger.info("Starting sync_slots daemon")

while running:
    try:
        conn = psycopg2.connect(DSN)
        conn.autocommit = True
        cur = conn.cursor()

        cur.execute("SELECT pg_is_in_recovery();")
        in_recovery = cur.fetchone()[0]

        cur.execute("SHOW synchronized_standby_slots;")
        current_slot = cur.fetchone()[0] or ""

        if not in_recovery:
            # PRIMARY
            cur.execute("SHOW synchronous_standby_names;")
            raw_sync = cur.fetchone()[0] or ""

            sync_name = extract_sync_name(raw_sync)
            normalized = normalize(sync_name) if sync_name else ""

            slot_exists = False
            if normalized:
                cur.execute(
                    "SELECT 1 FROM pg_replication_slots WHERE slot_name = %s;",
                    (normalized,)
                )
                slot_exists = cur.fetchone() is not None

            if normalized and slot_exists and current_slot != normalized:
                logger.warning(
                    "Updating synchronized_standby_slots: '%s' -> '%s'",
                    current_slot, normalized
                )
                cur.execute(
                    "ALTER SYSTEM SET synchronized_standby_slots = %s;",
                    (normalized,)
                )
                cur.execute("SELECT pg_reload_conf();")
                slot_match = 0
            else:
                slot_match = int(current_slot == normalized)

            write_metrics(
                alive=1,
                slot_match=slot_match,
                is_primary=1,
                slot_value=current_slot,
                sync_value=normalized
            )

        else:
            # STANDBY
            if current_slot != "":
                logger.warning(
                    "Clearing synchronized_standby_slots on standby (was '%s')",
                    current_slot
                )
                cur.execute("ALTER SYSTEM SET synchronized_standby_slots = '';")
                cur.execute("SELECT pg_reload_conf();")

            write_metrics(
                alive=1,
                slot_match=1,
                is_primary=0,
                slot_value=current_slot,
                sync_value=""
            )

        cur.close()
        conn.close()

    except Exception as e:
        logger.error("Error in loop: %s", str(e), exc_info=True)
        write_metrics(0, 0, 0, "error", "error")

    time.sleep(SLEEP)

logger.info("sync_slots daemon stopped")
sys.exit(0)

