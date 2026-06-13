"""
gen_golden.py
Computes golden dot product from EXISTING weights.mem and values.mem.
Bitmap bit 0 is the RIGHTMOST character in the bitmap string (LSB first).
This matches RTL: priority_enc finds lowest set bit = rightmost 1 in string.
"""

import numpy as np

BITMAP_WIDTH = 16

# ── Load first bitmap word ─────────────────────────────────────────────────
with open("data/bitmap.mem") as f:
    first_line = f.readline().strip()

# RTL reads bit 0 as LSB — rightmost character in the string
# Reverse the string so index 0 = rightmost character
bitmap_bits = [int(b) for b in reversed(first_line)]
nonzero_count = sum(bitmap_bits)

print(f"Bitmap string : {first_line}  (left=bit15, right=bit0)")
print(f"Set positions : {[i for i,b in enumerate(bitmap_bits) if b==1]}")
print(f"Non-zeros     : {nonzero_count} / {BITMAP_WIDTH}")

# ── Load activation values (non-zeros in order) ───────────────────────────
nonzero_uint16 = []
with open("data/values.mem") as f:
    for i, line in enumerate(f):
        if i >= nonzero_count:
            break
        nonzero_uint16.append(int(line.strip(), 16))

act_int = np.array(nonzero_uint16, dtype=np.uint16).astype(np.int16)

# ── Load weights by position ───────────────────────────────────────────────
weight_uint16 = []
with open("data/weights.mem") as f:
    for line in f:
        weight_uint16.append(int(line.strip(), 16))

weight_int = np.array(weight_uint16, dtype=np.uint16).astype(np.int16)

# ── Compute golden ────────────────────────────────────────────────────────
dot    = np.int64(0)
nz_idx = 0

for i in range(BITMAP_WIDTH):
    if bitmap_bits[i] == 1:
        a = np.int64(act_int[nz_idx])
        w = np.int64(weight_int[i])
        print(f"  pos {i:2d}: act={int(act_int[nz_idx]):6d} (hex {nonzero_uint16[nz_idx]:04x})  "
              f"wgt={int(weight_int[i]):6d} (hex {weight_uint16[i]:04x})  product={a*w:12d}")
        dot += a * w
        nz_idx += 1

print(f"\nGolden dot product: {dot}")

with open("data/golden.txt", "w") as f:
    f.write(f"{dot}\n")

print("golden.txt written.")
