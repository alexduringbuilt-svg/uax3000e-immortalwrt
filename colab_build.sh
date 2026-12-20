#!/bin/bash
# ==============================================================================
# One-Click Google Colab Pro Build Script for UMI UAX3000E_V1.2
# ImmortalWrt 24.10 (Linux 6.6) + MTK Closed-Source Wi-Fi + HNAT/WED + USB 3.0
# ==============================================================================
set -euo pipefail

EMMC_FREQ="${EMMC_FREQ:-52000000}"   # 52000000 (HighSpeed) or 26000000 (Legacy safe fallback)
LAN_IP="${LAN_IP:-192.168.100.1}"    # Avoids conflict with 360 T7 on 192.168.6.1
REPO_URL="https://github.com/padavanonly/immortalwrt-mt798x-6.6"
REPO_BRANCH="openwrt-24.10-6.6"

echo "============================================================"
echo " Host specs: $(nproc) vCPU | $(free -h | awk '/Mem:/{print $2}') RAM"
df -h / /content 2>/dev/null || df -h /
echo " Target: cmcc_rax3000m-emmc-mtk | eMMC=${EMMC_FREQ}Hz | LAN=${LAN_IP}"
echo "============================================================"

# 1. Install build dependencies (works on Ubuntu 22.04 & 24.04)
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq \
  ack antlr3 asciidoc autoconf automake autopoint binutils bison build-essential \
  bzip2 ccache clang cmake cpio curl device-tree-compiler flex gawk gcc-multilib \
  g++-multilib gettext git gperf haveged help2man intltool libc6-dev-i386 \
  libelf-dev libfuse-dev libglib2.0-dev libgmp3-dev libltdl-dev libmpc-dev \
  libmpfr-dev libncurses-dev libpython3-dev libreadline-dev libssl-dev libtool \
  lld llvm lrzsz msmtp ninja-build p7zip p7zip-full patch pkgconf python3 \
  python3-docutils python3-ply python3-pyelftools python3-setuptools qemu-utils \
  rsync scons squashfs-tools subversion swig texinfo unzip vim wget xmlto xxd \
  zlib1g-dev zstd

# 2. Create non-root builder user (OpenWrt refuses root build)
id -u builder >/dev/null 2>&1 || useradd -m -s /bin/bash builder
WORKDIR="/home/builder/build"
mkdir -p "$WORKDIR"

# 3. Write verified uax3000e.config (exact padavanonly MTK Wi-Fi/WARP/WED block)
cat <<'EOF' > "$WORKDIR/uax3000e.config"
CONFIG_TARGET_mediatek=y
CONFIG_TARGET_mediatek_filogic=y
CONFIG_TARGET_mediatek_filogic_DEVICE_cmcc_rax3000m-emmc-mtk=y
CONFIG_TARGET_ROOTFS_SQUASHFS=y
CONFIG_HAS_SUBTARGETS=y

CONFIG_DEVEL=y
CONFIG_CCACHE=y
CONFIG_TOOLCHAINOPTS=y
CONFIG_INCLUDE_CONFIG=y
CONFIG_JSON_OVERVIEW_IMAGE_INFO=y
# CONFIG_GDB is not set
# CONFIG_PKG_CHECK_FORMAT_SECURITY is not set
# CONFIG_PKG_FORTIFY_SOURCE_1 is not set
CONFIG_PKG_FORTIFY_SOURCE_2=y
# CONFIG_OPENSSL_ENGINE_BUILTIN is not set
# CONFIG_OPENSSL_PREFER_CHACHA_OVER_GCM is not set
CONFIG_OPENSSL_WITH_NPN=y
CONFIG_AFALG_UPDATE_CTR_IV=y
# CONFIG_AFALG_FALLBACK is not set

CONFIG_BUSYBOX_CUSTOM=y
CONFIG_BUSYBOX_CONFIG_BLKID=y
CONFIG_BUSYBOX_CONFIG_FEATURE_BLKID_TYPE=y
CONFIG_BUSYBOX_CONFIG_VOLUMEID=y

CONFIG_PACKAGE_firewall4=y
CONFIG_PACKAGE_nftables-json=y
CONFIG_PACKAGE_kmod-nft-nat=y
CONFIG_PACKAGE_kmod-nft-socket=y
CONFIG_PACKAGE_kmod-nft-tproxy=y
CONFIG_PACKAGE_kmod-nf-flow=y
CONFIG_PACKAGE_kmod-tcp-bbr=y

# MTK closed-source Wi-Fi + HNAT/WED (exact padavanonly defconfig block)
# CONFIG_PACKAGE_kmod-mt7915e is not set
CONFIG_PACKAGE_kmod-conninfra=y
CONFIG_CONNINFRA_AUTO_UP=y
CONFIG_CONNINFRA_EMI_SUPPORT=y
CONFIG_PACKAGE_kmod-mediatek_hnat=y
CONFIG_PACKAGE_kmod-mt_wifi=y
CONFIG_PACKAGE_kmod-warp=y
CONFIG_PACKAGE_wifi-dats=y
CONFIG_PACKAGE_wifi-profile=y
CONFIG_PACKAGE_mtwifi-cfg=y
CONFIG_PACKAGE_luci-app-mtwifi-cfg=y
CONFIG_PACKAGE_luci-i18n-mtwifi-cfg-zh-cn=y
CONFIG_PACKAGE_luci-app-turboacc-mtk=y
CONFIG_PACKAGE_luci-i18n-turboacc-mtk-zh-cn=y
CONFIG_PACKAGE_TURBOACC_INCLUDE_NO_FASTPATH=y
# CONFIG_PACKAGE_TURBOACC_INCLUDE_FLOW_OFFLOADING is not set
CONFIG_PACKAGE_mtk-smp=y
CONFIG_PACKAGE_mtkhqos_util=y
CONFIG_PACKAGE_mii_mgr=y
CONFIG_PACKAGE_switch=y
CONFIG_PACKAGE_datconf=y
CONFIG_PACKAGE_datconf-lua=y
CONFIG_PACKAGE_wifi-scripts=y
CONFIG_PACKAGE_wireless-regdb=y
CONFIG_PACKAGE_wireless-tools=y
CONFIG_PACKAGE_iw=y
CONFIG_PACKAGE_iwinfo=y

CONFIG_MTK_ACK_CTS_TIMEOUT_SUPPORT=y
CONFIG_MTK_AIR_MONITOR=y
CONFIG_MTK_AMPDU_CONF_SUPPORT=y
CONFIG_MTK_ANTENNA_CONTROL_SUPPORT=y
CONFIG_MTK_APCLI_SUPPORT=y
CONFIG_MTK_ATE_SUPPORT=y
CONFIG_MTK_BACKGROUND_SCAN_SUPPORT=y
CONFIG_MTK_CAL_BIN_FILE_SUPPORT=y
CONFIG_MTK_CFG_SUPPORT_FALCON_MURU=y
CONFIG_MTK_CFG_SUPPORT_FALCON_PP=y
CONFIG_MTK_CFG_SUPPORT_FALCON_SR=y
CONFIG_MTK_CFG_SUPPORT_FALCON_TXCMD_DBG=y
CONFIG_MTK_CHIP_MT7981=y
CONFIG_MTK_CONNINFRA_APSOC=y
CONFIG_MTK_CONNINFRA_APSOC_MT7981=y
CONFIG_MTK_CON_WPS_SUPPORT=y
CONFIG_MTK_DBDC_MODE=y
CONFIG_MTK_DOT11K_RRM_SUPPORT=y
CONFIG_MTK_DOT11R_FT_SUPPORT=y
CONFIG_MTK_DOT11W_PMF_SUPPORT=y
CONFIG_MTK_DOT11_HE_AX=y
CONFIG_MTK_DOT11_N_SUPPORT=y
CONFIG_MTK_DOT11_VHT_AC=y
CONFIG_MTK_FAST_NAT_SUPPORT=y
CONFIG_MTK_FIRST_IF_EEPROM_FLASH=y
CONFIG_MTK_FIRST_IF_IPAILNA=y
CONFIG_MTK_FIRST_IF_MT7981=y
CONFIG_MTK_GREENAP_SUPPORT=y
CONFIG_MTK_G_BAND_256QAM_SUPPORT=y
CONFIG_MTK_HDR_TRANS_RX_SUPPORT=y
CONFIG_MTK_HDR_TRANS_TX_SUPPORT=y
CONFIG_MTK_ICAP_SUPPORT=y
CONFIG_MTK_IGMP_SNOOP_SUPPORT=y
CONFIG_MTK_INTERWORKING=y
CONFIG_MTK_MAP_SUPPORT=y
CONFIG_MTK_MAP_R2_VER_SUPPORT=y
CONFIG_MTK_MAP_R3_VER_SUPPORT=y
CONFIG_MTK_MAP_R2_6E_SUPPORT=y
CONFIG_MTK_MAP_R3_6E_SUPPORT=y
CONFIG_MTK_MBO_SUPPORT=y
CONFIG_MTK_MBSS_DTIM_SUPPORT=y
CONFIG_MTK_MBSS_SUPPORT=y
CONFIG_MTK_MCAST_RATE_SPECIFIC=y
CONFIG_MTK_MEMORY_SHRINK=y
CONFIG_MTK_MEMORY_SHRINK_AGGRESS=y
CONFIG_MTK_MGMT_TXPWR_CTRL=y
CONFIG_MTK_MLME_MULTI_QUEUE_SUPPORT=y
CONFIG_MTK_MT_AP_SUPPORT=m
CONFIG_MTK_MT_DFS_SUPPORT=y
CONFIG_MTK_MT_MAC=y
CONFIG_MTK_MT_WIFI=m
CONFIG_MTK_MT_WIFI_PATH="mt_wifi"
CONFIG_MTK_MUMIMO_SUPPORT=y
CONFIG_MTK_MU_RA_SUPPORT=y
CONFIG_MTK_OFFCHANNEL_SCAN_FEATURE=y
CONFIG_MTK_OWE_SUPPORT=y
CONFIG_MTK_QOS_R1_SUPPORT=y
CONFIG_MTK_RA_PHY_RATE_SUPPORT=y
CONFIG_MTK_RED_SUPPORT=y
CONFIG_MTK_RTMP_FLASH_SUPPORT=y
CONFIG_MTK_RT_FIRST_CARD_EEPROM="flash"
CONFIG_MTK_RT_FIRST_IF_RF_OFFSET=0xc0000
CONFIG_MTK_SCS_FW_OFFLOAD=y
CONFIG_MTK_SECOND_IF_NONE=y
CONFIG_MTK_SMART_CARRIER_SENSE_SUPPORT=y
CONFIG_MTK_SPECTRUM_SUPPORT=y
CONFIG_MTK_SUPPORT_OPENWRT=y
CONFIG_MTK_THIRD_IF_NONE=y
CONFIG_MTK_TPC_SUPPORT=y
CONFIG_MTK_TXBF_SUPPORT=y
CONFIG_MTK_UAPSD=y
CONFIG_MTK_VLAN_SUPPORT=y
CONFIG_MTK_VOW_SUPPORT=y
CONFIG_MTK_WARP_V2=y
CONFIG_MTK_WDS_SUPPORT=y
CONFIG_MTK_WHNAT_SUPPORT=m
CONFIG_MTK_WIFI_BASIC_FUNC=y
CONFIG_MTK_WIFI_DRIVER=y
CONFIG_MTK_WIFI_EAP_FEATURE=y
CONFIG_MTK_WIFI_FW_BIN_LOAD=y
CONFIG_MTK_WIFI_MODE_AP=m
CONFIG_MTK_WIFI_MT_MAC=y
CONFIG_MTK_WIFI_TWT_SUPPORT=y
CONFIG_MTK_WLAN_HOOK=y
CONFIG_MTK_WLAN_SERVICE=y
CONFIG_MTK_WNM_SUPPORT=y
CONFIG_MTK_WPA3_SUPPORT=y
CONFIG_MTK_WSC_INCLUDED=y
CONFIG_MTK_WSC_V2_SUPPORT=y
CONFIG_MTK_MT7981_NEW_FW=y
CONFIG_WARP_CHIPSET="mt7981"
CONFIG_WARP_DBG_SUPPORT=y
CONFIG_WARP_VERSION=2
CONFIG_WED_HW_RRO_SUPPORT=y
CONFIG_first_card=y
CONFIG_first_card_name="MT7981"
# CONFIG_MTK_BAND_STEERING is not set
# CONFIG_MTK_DEFAULT_5G_PROFILE is not set
# CONFIG_MTK_MAC_REPEATER_SUPPORT is not set
# CONFIG_MTK_MULTI_PROFILE_SUPPORT is not set
# CONFIG_MTK_PCIE_ASPM_DYM_CTRL_SUPPORT is not set
# CONFIG_MTK_PRE_CAL_TRX_SET1_SUPPORT is not set
# CONFIG_MTK_PRE_CAL_TRX_SET2_SUPPORT is not set
# CONFIG_MTK_RLM_CAL_CACHE_SUPPORT is not set
# CONFIG_MTK_SNIFFER_RADIOTAP_SUPPORT is not set

# USB 3.0 & storage filesystems
CONFIG_PACKAGE_kmod-usb-core=y
CONFIG_PACKAGE_kmod-usb2=y
CONFIG_PACKAGE_kmod-usb3=y
CONFIG_PACKAGE_kmod-usb-xhci-hcd=y
CONFIG_PACKAGE_kmod-usb-xhci-mtk=y
CONFIG_PACKAGE_kmod-usb-storage=y
CONFIG_PACKAGE_kmod-usb-storage-extras=y
CONFIG_PACKAGE_kmod-usb-storage-uas=y
CONFIG_PACKAGE_kmod-fs-autofs4=y
CONFIG_PACKAGE_kmod-fs-ext4=y
CONFIG_PACKAGE_kmod-fs-exfat=y
CONFIG_PACKAGE_kmod-fs-ntfs3=y
CONFIG_PACKAGE_kmod-fs-f2fs=y
CONFIG_PACKAGE_kmod-fs-vfat=y
CONFIG_PACKAGE_kmod-nls-base=y
CONFIG_PACKAGE_kmod-nls-cp437=y
CONFIG_PACKAGE_kmod-nls-iso8859-1=y
CONFIG_PACKAGE_kmod-nls-utf8=y
CONFIG_PACKAGE_automount=y
CONFIG_PACKAGE_blockd=y
CONFIG_PACKAGE_block-mount=y
CONFIG_PACKAGE_blkid=y
CONFIG_PACKAGE_lsblk=y
CONFIG_PACKAGE_fdisk=y
CONFIG_PACKAGE_parted=y
CONFIG_PACKAGE_e2fsprogs=y
CONFIG_PACKAGE_f2fsck=y
CONFIG_PACKAGE_mkf2fs=y
CONFIG_PACKAGE_exfat-fsck=y
CONFIG_PACKAGE_zram-swap=y
CONFIG_PACKAGE_kmod-zram=y

# Core plugins
CONFIG_PACKAGE_luci-app-homeproxy=y
CONFIG_PACKAGE_luci-i18n-homeproxy-zh-cn=y
CONFIG_PACKAGE_sing-box=y
CONFIG_PACKAGE_adguardhome=y

# Clean utilities + Samba4
CONFIG_PACKAGE_luci=y
CONFIG_PACKAGE_luci-ssl=y
CONFIG_PACKAGE_luci-theme-argon=y
CONFIG_PACKAGE_luci-app-argon-config=y
CONFIG_PACKAGE_luci-i18n-argon-config-zh-cn=y
CONFIG_PACKAGE_luci-i18n-base-zh-cn=y
CONFIG_PACKAGE_luci-i18n-firewall-zh-cn=y
CONFIG_PACKAGE_luci-app-ttyd=y
CONFIG_PACKAGE_luci-i18n-ttyd-zh-cn=y
CONFIG_PACKAGE_luci-app-diskman=y
CONFIG_PACKAGE_luci-i18n-diskman-zh-cn=y
CONFIG_PACKAGE_luci-app-diskman_INCLUDE_lsblk=y
CONFIG_PACKAGE_luci-app-nlbwmon=y
CONFIG_PACKAGE_luci-i18n-nlbwmon-zh-cn=y
CONFIG_PACKAGE_luci-app-samba4=y
CONFIG_PACKAGE_luci-i18n-samba4-zh-cn=y

# Diagnostics & CLI tools
CONFIG_PACKAGE_mmc-utils=y
CONFIG_PACKAGE_smartmontools=y
CONFIG_PACKAGE_iperf3=y
CONFIG_PACKAGE_ethtool=y
CONFIG_PACKAGE_coremark=y
CONFIG_PACKAGE_htop=y
CONFIG_PACKAGE_nano=y
CONFIG_PACKAGE_curl=y
CONFIG_PACKAGE_ca-bundle=y
CONFIG_PACKAGE_ca-certificates=y
CONFIG_PACKAGE_openssh-sftp-server=y
CONFIG_PACKAGE_usbutils=y
EOF

# 4. Write diy-part2.sh
cat <<'EOF' > "$WORKDIR/diy-part2.sh"
#!/bin/bash
set -euo pipefail
LAN_IP="${LAN_IP:-192.168.100.1}"
EMMC_FREQ="${EMMC_FREQ:-52000000}"

CONFIG_GEN="package/base-files/files/bin/config_generate"
sed -i "s/192\.168\.6\.1/${LAN_IP}/g" "$CONFIG_GEN"
sed -i "s/hostname='ImmortalWrt'/hostname='UAX3000E'/g" "$CONFIG_GEN"
grep -q "$LAN_IP" "$CONFIG_GEN"

DTS="target/linux/mediatek/dts/mt7981b-cmcc-rax3000m-emmc-mtk.dts"
python3 - "$DTS" "$EMMC_FREQ" <<'PYEOF'
import re, sys
path, freq = sys.argv[1], sys.argv[2]
text = open(path, encoding="utf-8").read()
text = re.sub(r'(memory\s*\{\s*reg\s*=\s*<0\s+0x40000000\s+0\s+)0x20000000(>)', r'\g<1>0x40000000\g<2>', text, count=1)
if "no-sd;" not in text:
    text = re.sub(r'(&mmc0\s*\{[^}]*?)(\s*non-removable;)', r'\1\n\tno-sd;\n\tno-sdio;\2', text, count=1, flags=re.S)
if freq == "26000000":
    text = re.sub(r'\s*cap-mmc-highspeed;\s*\n', '\n', text)
    text = re.sub(r'(max-frequency\s*=\s*<)\d+(>;)', r'\g<1>26000000\g<2>', text, count=1)
else:
    text = re.sub(r'(max-frequency\s*=\s*<)\d+(>;)', r'\g<1>52000000\g<2>', text, count=1)
    if "cap-mmc-highspeed;" not in text:
        text = re.sub(r'(bus-width\s*=\s*<8>;)', r'\1\n\tcap-mmc-highspeed;', text, count=1)
open(path, "w", encoding="utf-8").write(text)
PYEOF
grep -n -A5 -E "memory \{|&mmc0 \{" "$DTS"
EOF
chmod +x "$WORKDIR/diy-part2.sh"
chown -R builder:builder "$WORKDIR"

# 5. Run the entire OpenWrt build as non-root user 'builder'
su - builder -c "
set -euo pipefail
export EMMC_FREQ='${EMMC_FREQ}'
export LAN_IP='${LAN_IP}'
cd '${WORKDIR}'

if [ ! -d openwrt/.git ]; then
  git clone --depth=1 --single-branch --branch='${REPO_BRANCH}' '${REPO_URL}' openwrt
fi
cd openwrt
./scripts/feeds update -a
./scripts/feeds install -a
cp ../uax3000e.config .config
../diy-part2.sh
make defconfig

echo '>>> Verifying all critical config symbols (Fail-Fast)...'
for sym in \
  CONFIG_TARGET_mediatek_filogic_DEVICE_cmcc_rax3000m-emmc-mtk=y \
  CONFIG_PACKAGE_firewall4=y \
  CONFIG_PACKAGE_kmod-mt_wifi=y \
  CONFIG_MTK_WPA3_SUPPORT=y \
  CONFIG_MTK_OWE_SUPPORT=y \
  CONFIG_MTK_WLAN_HOOK=y \
  CONFIG_MTK_WHNAT_SUPPORT=m \
  CONFIG_MTK_WIFI_FW_BIN_LOAD=y \
  CONFIG_MTK_WLAN_SERVICE=y \
  CONFIG_MTK_MT_MAC=y \
  CONFIG_MTK_WIFI_MT_MAC=y \
  CONFIG_MTK_MEMORY_SHRINK=y \
  CONFIG_PACKAGE_kmod-mediatek_hnat=y \
  CONFIG_PACKAGE_kmod-warp=y \
  CONFIG_PACKAGE_luci-app-mtwifi-cfg=y \
  CONFIG_PACKAGE_luci-app-turboacc-mtk=y \
  CONFIG_PACKAGE_kmod-usb3=y \
  CONFIG_PACKAGE_kmod-usb-storage-uas=y \
  CONFIG_PACKAGE_luci-app-homeproxy=y \
  CONFIG_PACKAGE_sing-box=y \
  CONFIG_PACKAGE_adguardhome=y \
  CONFIG_PACKAGE_luci-app-samba4=y \
  CONFIG_PACKAGE_luci-app-diskman=y \
  CONFIG_PACKAGE_luci-app-nlbwmon=y \
  CONFIG_PACKAGE_luci-app-ttyd=y \
  CONFIG_PACKAGE_luci-theme-argon=y \
  CONFIG_PACKAGE_mmc-utils=y \
  CONFIG_PACKAGE_smartmontools=y \
  CONFIG_PACKAGE_iperf3=y
do
  grep -qx \"\$sym\" .config || { echo \"MISSING: \$sym\"; exit 1; }
done
if grep -qx 'CONFIG_PACKAGE_kmod-mt7915e=y' .config; then
  echo 'CONFLICT: open-source kmod-mt7915e enabled!'; exit 1
fi
echo 'ALL 29 CRITICAL SYMBOLS VERIFIED OK!'

echo '>>> Downloading sources...'
make download -j\$(nproc) || make download -j1
find dl -size -1024c -delete

echo '>>> Step 1/3: Building tools & toolchain...'
make -j\$(nproc) tools/compile toolchain/compile

echo '>>> Step 2/3: Fail-Fast check on Linux 6.6 kernel + MTK closed-source Wi-Fi...'
make -j\$(nproc) target/linux/compile
make -j\$(nproc) package/kernel/linux/compile package/mtk/drivers/conninfra/compile package/mtk/drivers/warp/compile package/mtk/drivers/wifi-profile/compile
make -j\$(nproc) package/mtk/drivers/mt_wifi/compile V=s
echo '>>> FAIL-FAST PASSED: kernel + MTK Wi-Fi + HNAT/WED built cleanly!'

echo '>>> Step 3/3: Building remaining packages & packaging sysupgrade.bin...'
make -j\$(nproc) || make -j1 V=s
"

# 6. Collect finished firmware & verify SHA256
OUTDIR="/content/uax3000e_out"
mkdir -p "$OUTDIR"
BIN_DIR="$WORKDIR/openwrt/bin/targets/mediatek/filogic"
cp "$BIN_DIR"/*sysupgrade* "$BIN_DIR"/sha256sums "$BIN_DIR"/config.buildinfo "$BIN_DIR"/*.manifest "$OUTDIR/"
cd "$OUTDIR"
echo "============================================================"
echo " BUILD COMPLETE! Output files in $OUTDIR:"
ls -lh
sha256sum *sysupgrade*
if [ -d "/content/drive/MyDrive" ]; then
  GDIR="/content/drive/MyDrive/UAX3000E_Firmware_$(date +%Y%m%d-%H%M)"
  mkdir -p "$GDIR"
  cp -a "$OUTDIR"/* "$GDIR/"
  echo " Also saved permanently to Google Drive: $GDIR"
fi
echo "============================================================"
