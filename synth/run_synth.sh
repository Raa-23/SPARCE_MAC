#!/usr/bin/env bash
# run_synth.sh
# Run from sparse_mac/ root:
#   bash synth/run_synth.sh
#
# Runs synthesis, then parses cell count + area from each result.

set -e

echo "=========================================="
echo " SPARCITY — Synthesis Flow"
echo "=========================================="

# ── Run Yosys ─────────────────────────────────────────────────────────────────
yosys -c synth/synth_all.tcl 2>&1 | tee synth/synth_all.log

echo ""
echo "=========================================="
echo " RESULTS SUMMARY"
echo "=========================================="

# ── Parse stat blocks from log ────────────────────────────────────────────────
# Yosys stat prints lines like:
#   Number of cells:                123
#   sky130_fd_sc_hd__<cell> ...
#   Chip area for module ...: 456.789

python3 - <<'PYEOF'
import re, os

log_path = "synth/synth_all.log"
if not os.path.exists(log_path):
    print("Log not found — did synthesis run?")
    exit(1)

with open(log_path) as f:
    text = f.read()

# Split on ">>> DONE:" markers to associate stats with modules
sections = re.split(r">>> DONE: (\S+)", text)

results = {}
# sections: [pre, name, body, name, body, ...]
for i in range(1, len(sections), 2):
    label = sections[i]
    body  = sections[i+1] if i+1 < len(sections) else ""
    cells = re.search(r"Number of cells:\s+(\d+)", body)
    area  = re.search(r"Chip area for module[^:]+:\s+([\d.]+)", body)
    results[label] = {
        "cells": cells.group(1) if cells else "—",
        "area_um2": area.group(1) if area else "—"
    }

print(f"{'Module':<30} {'Cells':>8} {'Area (μm²)':>14}")
print("-" * 56)
for name, d in results.items():
    print(f"{name:<30} {d['cells']:>8} {d['area_um2']:>14}")

print("\nFull log: synth/synth_all.log")
print("Netlists: synth/results/")
PYEOF
