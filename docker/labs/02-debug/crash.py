"""Deliberately fragile app for Lab 2.

It refuses to start unless GREETING is set.
That is on purpose: you practise reading docker logs,
finding the missing setting, and fixing it with -e.
"""

import os
import sys
import time

greeting = os.environ.get("GREETING")

if not greeting:
    print("ERROR: GREETING is not set. I need a GREETING to start.", file=sys.stderr)
    print("Fix: docker run -e GREETING='hello' ...", file=sys.stderr)
    sys.exit(1)

print(f"Started OK: {greeting}", flush=True)
while True:
    time.sleep(3600)
