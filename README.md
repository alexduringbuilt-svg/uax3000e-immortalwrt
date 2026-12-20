# UAX3000E ImmortalWrt 24.10 Cloud Build

专为这台 **UMI UAX3000E_V1.2（智博通代工，1 GB RAM + 128 GB eMMC + USB 3.0，LED 绿=9/蓝=12/红=35）** 定制的云端编译仓库。

- 源码：`padavanonly/immortalwrt-mt798x-6.6`（`openwrt-24.10-6.6`，Linux 6.6 + MTK 闭源无线驱动 + HNAT/WED）
- 机型：`cmcc_rax3000m-emmc-mtk`（不改动 BL2 / GPT / U-Boot / factory，只出 `sysupgrade.bin`）
- 定制补丁：显式 1 GB RAM、补充 `no-sd`/`no-sdio`、支持一键切换 eMMC `52 MHz` / `26 MHz`
- 默认后台：`http://192.168.100.1`（`root`，空密码）
- 预装插件：HomeProxy (`sing-box`)、AdGuardHome (默认关闭避免抢 53 端口，后台 `:3000`)、Samba4、Argon 主题、DiskMan、NLBWmon、TTYD、USB 3.0 & 存储/诊断工具
- 排除项：无 Docker、无 DDNS、无远程组网、无 UPnP、无 WoL、无 KMS、无 PCDN
