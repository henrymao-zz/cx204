# Asterfusion CX204Y-24GT-M-S — Software/Hardware Collection Plan

**Goal:** Back up every software and hardware artifact needed to bring up
**Ubuntu 26.04** on this switch, plus a full inventory for porting.
**Host:** `cx204` (`ssh admin@cx204`, password `asteros`, passwordless sudo on device).
**Console:** `/dev/ttyUSB1` @ 115200 8N1 (needs local `dialout` membership or sudo).
**Local backup root:** `/home/henrymao/asterfusion/cx204/backup/`
**Rule:** Collection is strictly read-only on the switch. No writes to flash,
eMMC, u-boot env, grub, or running config.

---

## 1. Target profile (verified by recon)

| Item | Value |
|---|---|
| Product | Asterfusion CX204Y-24GT-M-S (SKU dir `arm64-asterfusion_cx204y_24gt_c-r0`) |
| SoC / DT | Marvell AC5X ("Marvell AC5X 4G DB board", `marvell,armada3700`), aarch64 Cortex-A55 |
| RAM / Storage | ~3 GiB usable; eMMC 28.9 GiB (`mmcblk0`), SPI NOR 4 MiB (`mtd0`), eMMC boot0/boot1 4 MiB each |
| Boot chain | SPI flash (Marvell `HMIT` image + TF-A + U-Boot `Marvell-devel-18.12.0`) → U-Boot (EFI) → GRUB 2.02 on eMMC EFI partition → SONiC kernel + DTB + initrd |
| Partitions | `p1` 256 MiB vfat "EFI System"; `p2` 128 MiB ext4 "ONIE-BOOT"; `p3` 28.5 GiB ext4 "SONiC-OS" (mounted `/host`, `/boot`) |
| Running OS | SONiC build `V5.2R018P02-20261117.222917`, Debian 9.13 userland, kernel `5.10.34-103` |
| Boot files | `/boot`: `vmlinuz-5.10.34-103`, `initrd.img-5.10.34-103`, `config-5.10.34-103`, `System.map-5.10.34-103`, DTBs (`ac5x-204.dtb`, `ac5x-206-48mt.dtb`, ...) |
| Platform pkg | `sonic-platform-asterfusion-x204y-24gt 1.0.0` (`x204y-24gt.ko`, `mvcpss.ko`, sensors, `asterProcess`, `rsmu_ctl`) |
| SAI/SDK | Inside `docker-syncd-mrvl:V5.2R018P02-20261117.222917` (`/usr/lib/libsai.so`, `libsairedis`, `libsaimeta`, `libsaimetadata`) |
| Licenses | `/etc/sonic/lic/F03716BC349-20261126-license` |
| Config | `/etc/sonic/config_db.json`, `constants.yml`, `ptp/`, `frr/`, `snmp.mib`, `manufacturer.json`, `OEM`, ZTP |

## 2. Backup layout (local)

```
backup/
├── inventory/     # command output, package lists, sysfs trees, PCI/I2C, sensors
├── boot/          # grub.cfg, grubenv, grub EFI binaries, DTBs, kernel, initrd, config, System.map
├── firmware/      # mtd0 (SPI) dump, eMMC boot0/boot1 dumps, EFI partition image, ONIE partition image
├── kernel/        # kernel image, config, System.map, DTBs (decompiled + source), srcversion
├── modules/       # /lib/modules tarball, modules.builtin, modinfo for every module
├── sai-sdk/       # docker images (docker save), libsai.so + deps, SDK version strings
├── platform/      # platform package, sensors scripts, platform API, port map, CPLD/FPGA FW versions
├── config/        # /etc/sonic tarball, licenses, frr, ptp, snmp, OEM, manufacturer.json
├── filesystem/    # /host tarball, rootfs squashfs, ONIE fs tarball, eMMC partition images
├── hardware/      # DT decompile, i2c scans, eeproms, SFP, PSU/fan, ASIC IDs, clocks, registers
├── serial/        # boot log, u-boot banner/version, printenv, boot menu transcripts
└── reports/       # MANIFEST.sha256, collection report, porting notes
```

## 3. Phases

### Phase 0 — Local prep
- [x] Create directory tree, SSH askpass helper (`/tmp/opencode/askpass.sh`).
- [ ] Confirm serial access (`dialout` re-login or sudo).

### Phase 1 — Inventory (read-only, fast)
- OS, kernel, cmdline, uptime, `uname -a`, `/proc/version`, `/proc/cpuinfo`.
- `dpkg -l`, `dpkg -S` for platform files, apt sources, `pip list`, Python version.
- `lsblk`, `blkid`, `fdisk -l`, `df`, `mount`, `/proc/mtd`, `/proc/cmdline`.
- PCI/USB/platform device trees, `/sys/class/net`, `/sys/bus/platform/devices`.
- Docker: `docker images`, `docker ps -a`, `docker info`, image digests.

### Phase 2 — Boot artifacts
- Copy `/boot/*` (kernel, initrd, config, System.map, all DTBs) and
  `/host/grub/{grub.cfg,grubenv,arm64-efi/}`, `/host/efi-part-mnt/EFI/**`.
- Record grub.cfg on EFI partition vs `/host/grub/grub.cfg`; diff against `grub.cfg.bak`.
- Decompile `ac5x-204.dtb` with `dtc` locally (fallback: `fdtdump`).
- Copy `/host/image-V5.2R018P02-*/boot/` (the exact files grub loads) and the
  squashfs manifest (`unsquashfs -l`), not necessarily the 316 MiB squashfs.

### Phase 3 — Firmware / bootloader
- `dd` dump of `/dev/mtd0` (4 MiB) → `firmware/spi_flash_mtd0.bin`.
- `dd` dumps of `/dev/mmcblk0boot0` and `boot1` (4 MiB each).
- Raw image of `mmcblk0p1` (EFI, 256 MiB) and `mmcblk0p2` (ONIE, 128 MiB).
- Parse the Marvell `HMIT` header; locate TF-A/U-Boot offsets inside mtd0; extract strings.
- U-Boot environment: serial `printenv` capture (Phase 9) + attempt `fw_printenv`
  (install `u-boot-tools` only if needed, or parse env from flash offline).
- Backup `/host/efi-part-mnt/EFI/**` binaries (`BOOTAA64.EFI`, `grubaa64.efi`, ONIE grub).

### Phase 4 — Kernel & modules
- Copy `/lib/modules/5.10.34-103` (tar), `modules.builtin`, `modules.dep`.
- `modinfo` for every `.ko`; `lsmod`; `cat /sys/module/*/srcversion`.
- `/proc/config.gz` (authoritative running config), `/boot/config-*`.
- Check for out-of-tree module build artifacts (`*.ko`, `build/`, `source/`).
- Kernel source/version hints: `linux-image-*` package contents, `/usr/src`.

### Phase 5 — SAI / SDK / docker
- `docker save` all images → `sai-sdk/images/*.tar.gz` (syncd-mrvl is the critical one).
- From `docker-syncd-mrvl`: extract `/usr/lib/libsai.so*`, `libsairedis*`,
  `libsaimeta*`, `libsaimetadata*`, Marvell SDK shared libs, `saiPreInit*`,
  SDK config/`.soc` files, `dpkg -l` inside the image.
- `ldd` closure of `libsai.so` and `syncd`; `strings` version banners
  (SAI version, Marvell SDK release, CPSS version).
- `docker inspect` (config, env, mounts, entrypoint) for every image.
- Host-side: `/usr/share/sonic/device/**`, `sai.profile`, ASIC config files.

### Phase 6 — Platform drivers & hardware
- Full contents of `sonic-platform-asterfusion-x204y-24gt` (scripts, systemd units,
  `asterProcess`, `platform_api_mgnt.sh`, `rsmu_ctl`, sensors).
- `modinfo`/`strings` of `mvcpss.ko`, `x204y-24gt.ko`; dependency and vermagic.
- Port map (`/usr/share/sonic/device/.../port_config.ini`), LED/CPLD/FPGA
  firmware versions, `idtcm.bin` (IDT clock), EEPROM dumps, SFP EEPROMs.
- `i2cdetect -y` for all buses, sensor readings, PSU/fan status, thermal zones.
- ASIC identification: `/sys/bus/platform/devices`, `/proc/device-tree`,
  `lspci -vv`, MDIO PHY IDs, `ethtool -i` per port.

### Phase 7 — Configuration & licenses
- Tar `/etc/sonic` (includes `lic/`, `config_db.json*`, `ptp/`, `frr/`, `snmp.mib`,
  `manufacturer.json`, `OEM`, ZTP, `constants.yml`).
- `/etc/frr`, `/etc/snmp`, `/etc/ssh`, cron, systemd units for platform services.
- Running state: `show interface`, `show version`, `show platform`,
  `docker ps`, `ip link`, `bridge link`, `ip addr`, routes — as text snapshots.

### Phase 8 — Full filesystem captures
- `tar` of `/host` (≈4.3 GiB used) excluding nothing → `filesystem/host.tar.gz`.
- `tar` of the running rootfs (overlay upperdir `/root/host//image-*/rw`) or a
  squashfs copy; capture `/image-*/fs.squashfs` if space permits.
- Optional: gzip'd `dd` of `mmcblk0p3` (28.5 GiB, mostly empty → compresses well).
- Verify every tarball with `tar -tzf` / `gzip -t` and record sizes.

### Phase 9 — Serial console (needs dialout/sudo)
- Capture full boot log from power-on to login (115200 8N1).
- Interrupt boot, record U-Boot banner, `version`, `printenv`, `bdinfo`,
  `mmc info/part`, `sf probe`, `iminfo` where available.
- Save transcripts to `serial/`; never run `saveenv`, `erase`, `write`, or boot commands.

### Phase 10 — Verification & report
- `sha256sum` of every file → `reports/MANIFEST.sha256`.
- `reports/collection-report.md`: inventory summary, versions, gaps, porting notes.
- Porting notes for Ubuntu 26.04:
  - Kernel: 5.10.34-103 config + DTB are the baseline; out-of-tree
    `mvcpss.ko`/`x204y-24gt.ko` must be rebuilt against the Ubuntu 26.04 kernel
    (or vendor kernel retained). Record `vermagic`, compiler, and source availability.
  - SAI: `libsai.so` + Marvell SDK are binary-only, aarch64, glibc from Debian 9 —
    Ubuntu 26.04 needs ABI compatibility (glibc 2.4x) or containerized syncd.
  - Boot: SPI `HMIT`/TF-A/U-Boot + eMMC grub chain must be preserved or replicated;
    Ubuntu arm64 installer must boot via the same U-Boot → grub path.
  - Platform: sensors/fan/PSU depend on i2c/CPLD drivers and `x204y-24gt.ko`.

## 4. Execution status (2026-12-08)

| Phase | Status | Notes |
|---|---|---|
| 0 — Local prep | ✅ | SSH via askpass; serial via `sudo` on `/dev/ttyUSB1` (PL2303 needs DTR/RTS asserted) |
| 1 — Inventory | ✅ | `backup/inventory/inventory.txt` (52k lines), docker inspect, `show` outputs |
| 2 — Boot artifacts | ✅ | kernel/initrd/config/System.map, 11 DTBs decompiled, grub.cfg/grubenv, EFI binaries |
| 3 — Firmware | ✅ | `spi_mtd0.bin.gz` (TF-A+U-Boot), U-Boot env @0x3F0000 (CRC valid), boot0/boot1, p1/p2 raw |
| 4 — Kernel/modules | ✅ | `/lib/modules` tar, extra `mvcpss.ko`/`x204y-24gt.ko`, modinfo, proc config |
| 5 — SAI/SDK | ✅ | 20 docker images, `libsai.so` + `libXdkCpss` + headers + firmware, runtime deps, hwsku profile |
| 6 — Platform | ✅ | platform package, I2C attrs (CPLD 0x21, board 0x11), sensors, syseeprom |
| 7 — Config/license | ✅ | `/etc/sonic` tar, running config, license, sai.profile, port_config |
| 8 — Filesystem | ⚠️ | EFI/ONIE file extracts + GPT saved; full `/host` capture skipped per request (docker images saved separately) |
| 9 — Serial/U-Boot | ✅ | Live `version`, `printenv`, `bdinfo`, `mmc info/part`, `sf probe`; full boot log |
| 10 — Verification | ⏳ | `reports/collection-report.md` written; `MANIFEST.sha256` after host tar completes |

Reboot was performed twice (first capture script mistook the SONiC CLI prompt for U-Boot);
the switch is back up and ports Ethernet1/2 are link-up.

## 5. Risks & safeguards
- Read-only: only `cat`, `ls`, `dd` **from** block devices, `tar` of filesystems,
  `docker save`, `cp` to `/tmp` if unavoidable (never to flash).
- Never run `saveenv`, `fw_setenv`, `dd ... of=/dev/mtd*`, `mkfs`, or installer commands.
- `docker save` and partition dumps can be large: stream over SSH, verify checksums.
- Serial console is the only path to U-Boot; capture env before any reboot.
