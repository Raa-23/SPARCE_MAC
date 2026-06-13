"""
gen_golden_multi.py
Selects 8 bitmap words across sparsity buckets, computes goldens,
saves offsets_multi.txt so RTL knows where each word's activations start.
"""

import numpy as np

BITMAP_WIDTH = 16
N_BUCKETS    = 8
BUCKET_SIZE  = 100.0 / N_BUCKETS

# Load all bitmaps
all_bitmaps = []
with open("data/bitmap.mem") as f:
    for line in f:
        line = line.strip()
        if not line: continue
        bits = [int(b) for b in reversed(line)]
        all_bitmaps.append(bits)

print(f"Total bitmap words: {len(all_bitmaps)}")

# Pick one per sparsity bucket (skip all-zero)
selected_indices = {}
for idx, bits in enumerate(all_bitmaps):
    nz       = sum(bits)
    if nz == 0: continue
    sparsity = (BITMAP_WIDTH - nz) / BITMAP_WIDTH * 100.0
    bucket   = min(int(sparsity / BUCKET_SIZE), N_BUCKETS - 1)
    if bucket not in selected_indices:
        selected_indices[bucket] = idx

selected = [(selected_indices[b], all_bitmaps[selected_indices[b]])
            for b in sorted(selected_indices.keys())]

# Cumulative non-zero offsets
cum_nz = [0]
for bits in all_bitmaps:
    cum_nz.append(cum_nz[-1] + sum(bits))

# Load activations and weights
all_nonzero_uint16 = []
with open("data/values.mem") as f:
    for line in f:
        all_nonzero_uint16.append(int(line.strip(), 16))
all_act_int = np.array(all_nonzero_uint16, dtype=np.uint16).astype(np.int16)

weight_uint16 = []
with open("data/weights.mem") as f:
    for line in f:
        weight_uint16.append(int(line.strip(), 16))
weight_int = np.array(weight_uint16, dtype=np.uint16).astype(np.int16)

# Compute goldens and collect offsets
goldens      = []
offsets      = []
bitmap_lines = []

print(f"\n{'Word':>4} | {'Line':>5} | {'Bitmap':<18} | {'Sparsity':>8} | {'NZ':>3} | {'Offset':>6} | {'Golden':>14}")
print("-" * 80)

for w, (line_idx, bits) in enumerate(selected):
    nz       = sum(bits)
    sparsity = (BITMAP_WIDTH - nz) / BITMAP_WIDTH * 100.0
    offset   = cum_nz[line_idx]
    act_ptr  = offset

    dot = np.int64(0)
    for i in range(BITMAP_WIDTH):
        if bits[i] == 1:
            a    = np.int64(all_act_int[act_ptr])
            w_   = np.int64(weight_int[i])
            dot += a * w_
            act_ptr += 1

    goldens.append(int(dot))
    offsets.append(offset)
    bitmap_str = ''.join(str(b) for b in reversed(bits))
    bitmap_val = int(bitmap_str, 2)
    bitmap_lines.append(bitmap_val)

    print(f"{w:>4} | {line_idx:>5} | {bitmap_str:<18} | {sparsity:>7.1f}% | {nz:>3} | {offset:>6} | {int(dot):>14}")

# Save files
with open("data/golden_multi.txt", "w") as f:
    for g in goldens:
        f.write(f"{g}\n")

with open("data/offsets_multi.txt", "w") as f:
    for o in offsets:
        f.write(f"{o}\n")

with open("data/selected_bitmaps.mem", "w") as f:
    for bv in bitmap_lines:
        f.write(f"{bv:016b}\n")

print(f"\ngolden_multi.txt, offsets_multi.txt, selected_bitmaps.mem written")
