#!/bin/bash
set -euo pipefail

# Default LAN IP (avoids conflicting with 360 T7 on 192.168.6.1)
LAN_IP="${LAN_IP:-192.168.100.1}"
EMMC_FREQ="${EMMC_FREQ:-52000000}"

CONFIG_GEN="package/base-files/files/bin/config_generate"
echo ">>> Setting default LAN IP to ${LAN_IP} and hostname to UAX3000E"
sed -i "s/192\.168\.6\.1/${LAN_IP}/g" "$CONFIG_GEN"
sed -i "s/hostname='ImmortalWrt'/hostname='UAX3000E'/g" "$CONFIG_GEN"
grep -q "$LAN_IP" "$CONFIG_GEN"

# Patch mt7981b-cmcc-rax3000m-emmc-mtk.dts for this UAX3000E_V1.2 (1 GB RAM + 128 GB eMMC)
DTS="target/linux/mediatek/dts/mt7981b-cmcc-rax3000m-emmc-mtk.dts"
if [ ! -f "$DTS" ]; then
  echo "ERROR: DTS not found: $DTS"
  exit 1
fi

echo ">>> Patching $DTS (1GB RAM, no-sd/no-sdio, eMMC max-frequency=${EMMC_FREQ})"
python3 - "$DTS" "$EMMC_FREQ" <<'PYEOF'
import re, sys
path, freq = sys.argv[1], sys.argv[2]
with open(path, "r", encoding="utf-8") as f:
    text = f.read()

# 1. Explicitly declare 1 GB RAM (0x40000000)
new_text, n = re.subn(
    r'(memory\s*\{\s*reg\s*=\s*<0\s+0x40000000\s+0\s+)0x20000000(>)',
    r'\g<1>0x40000000\g<2>',
    text,
    count=1,
)
if n != 1:
    print("WARN: memory reg pattern did not match 0x20000000; leaving as-is")
    new_text = text

# 2. Ensure no-sd; and no-sdio; inside &mmc0
if "no-sd;" not in new_text:
    new_text, n2 = re.subn(
        r'(&mmc0\s*\{[^}]*?)(\s*non-removable;)',
        r'\1\n\tno-sd;\n\tno-sdio;\2',
        new_text,
        count=1,
        flags=re.S,
    )
    if n2 != 1:
        raise SystemExit("ERROR: failed to patch no-sd/no-sdio into &mmc0")

# 3. Set eMMC frequency (52MHz with cap-mmc-highspeed, or 26MHz legacy fallback)
if freq == "26000000":
    new_text = re.sub(r'\s*cap-mmc-highspeed;\s*\n', '\n', new_text)
    new_text, n3 = re.subn(
        r'(max-frequency\s*=\s*<)\d+(>;)',
        r'\g<1>26000000\g<2>',
        new_text,
        count=1,
    )
    if n3 != 1:
        raise SystemExit("ERROR: failed to set eMMC max-frequency to 26000000")
elif freq == "52000000":
    new_text, n3 = re.subn(
        r'(max-frequency\s*=\s*<)\d+(>;)',
        r'\g<1>52000000\g<2>',
        new_text,
        count=1,
    )
    if n3 != 1:
        raise SystemExit("ERROR: failed to set eMMC max-frequency to 52000000")
    if "cap-mmc-highspeed;" not in new_text:
        new_text = re.sub(r'(bus-width\s*=\s*<8>;)', r'\1\n\tcap-mmc-highspeed;', new_text, count=1)
else:
    raise SystemExit(f"ERROR: unsupported EMMC_FREQ={freq}")

with open(path, "w", encoding="utf-8") as f:
    f.write(new_text)
print("DTS patched successfully.")
PYEOF

echo ">>> Patched DTS memory & mmc0 snippet:"
grep -n -A3 -E "memory \{|&mmc0 \{" "$DTS"
