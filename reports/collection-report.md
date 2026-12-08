# CX204Y-24GT-M-S — Collection Report

**Collected:** 2026-12-08 (UTC) · **Target:** `cx204` / 10.4.50.x · **Console:** `/dev/ttyUSB1` 115200 8N1
**Local backup root:** `/home/henrymao/asterfusion/cx204/backup/`
**Detailed hardware/driver document:** `reports/CX204Y-24GT-M-S_hardware_and_drivers.md`

---

## 1. Hardware

| Item | Detail |
|---|---|
| Product / SKU | **CX204Y-24GT-M-S**, part no. `GESP1U-M2-4Y24GT-HPW0-F1AC65`, board `SW-AC5X-C1-V2.0-25100C349` |
| SoC | Marvell **AC5X / Alleycat5X 98DX3510-A1**, Cortex-A55 (CPU part 0xd05), aarch64 |
| CPU / DDR | 1500 MHz CPU, 1200 MHz DDR, **4 GiB DRAM @ 0x200000000** (bank size 0x1_0000_0000) |
| Ports | **24 × 1G copper** (Ethernet1–24, lanes 0–23) + **4 × 25G fiber** (Ethernet25–28, lanes 48–51) |
| eMMC | 28.9 GiB, MMC 5.1, 8-bit, manufacturer `d6`, name `A3A55`, boot partition 4 MiB, RPMB 16 MiB, HS 52 MHz |
| SPI NOR | **Winbond w25q32bv**, 4 MiB, 4 KiB erase — holds TF-A + U-Boot + env |
| FPGA/CPLD | CPLD version **0x21**, board version **0x11** (I2C 6-0040) |
| Sensors | LM75 (`ac5x_lm75`) on I2C 6-0040; 2 fans (FAN1/2, ~3500 RPM), PSU1 OK |
| Ethernet | host `neta@7f020000` (mvneta), switch ports via Marvell CPSS; MDIO `orion-mdio` |
| Other DT nodes | ac5-sdhci, ac5-pinctrl, ac5-gpio, ac5-nand, ac5-wd, ac5-pcie, orion-ehci, ds1339 RTC, pca954x I2C mux |

**syseeprom (TlvInfo, checksum valid):** Product `CX204Y-24GT-M-S` · Serial `F03716BC349` ·
Base MAC `60:EB:5A:01:92:D3` · Manufacture date `26/11/2026` · Platform `arm64-asterfusion_cx204y_24gt_c-r0` ·
Vendor Asterfusion / Switch vendor Marvell · MAC addresses 2.

## 2. Boot chain (verified by live U-Boot session)

```
SPI flash mtd0 (4 MiB, HMIT header)
  └─ TF-A BL1/BL2/BL31 v2.1 (Marvell-devel-18.12.0)
  └─ U-Boot 2018.03-3.0.0 (Sep 05 2022), toolchain aarch64-elf-gcc 8.3.0 / ld 2.32
       env @ 0x3F0000, 64 KiB, CRC32 valid (little-endian 0xE0BD89D0)
       bootdelay=3, bootcmd=run bootefi
       bootefi=fatload mmc 0:1 $kernel_addr_r $efi_image; bootefi $kernel_addr_r
       efi_image=EFI/SONiC-OS/grubaa64.efi
       pse_auto_on=i2c dev 1 && i2c mw 0x7f 0x12 0x00 ... (PoE bring-up)
         └─ eMMC p1 (EFI System, vfat, 256 MiB, UUID 0000-0050)
              └─ EFI/SONiC-OS/grubaa64.efi (GRUB 2.04)
                   └─ /grub/grub.cfg on p1 → kernel/initrd/DTB on p3
```

- GRUB config uses `search --label SONiC-OS` (p3, UUID df815f57-…), loads
  `/image-V5.2R018P02-20261117.222917/boot/vmlinuz-5.10.34-103`,
  `initrd.img-5.10.34-103`, `devicetree ac5x-204.dtb`.
- U-Boot patches the DT memory node at boot; the EFI-partition DTB copy has 4 GiB,
  the p3 copy has a placeholder 1 GiB — use the EFI copy or rely on U-Boot.
- ONIE 2023.05 (kernel 4.19.67) is installed on p2 (128 MiB, ext4, UUID 3a80dd80-…);
  `EFI/BOOT/BOOTAA64.EFI` → `EFI/BOOT/grub.cfg` → ONIE partition `/grub/grub.cfg` (recovery path).
- UEFI variables are not used (no BootOrder); boot is entirely U-Boot env driven.
- **GRUB 2.04 provenance:** `EFI/SONiC-OS/grubaa64.efi` is **Asterfusion's ONIE 2023.05
  GRUB build** — same `.text`/`.data`/`.reloc` as the ONIE bootloader, only the embedded
  module set differs; the ESP `/grub/arm64-efi/modinfo.sh` shows the ONIE 2023.05
  crosstool-NG toolchain and Asterfusion's ONIE tree. The Debian 9 host packages
  (grub 2.02~beta3) are unrelated. `grubaa64-test.efi` is an Ubuntu 20.04
  `2.04-1ubuntu26` test image. See `reports/grub-provenance.md`.

## 3. Software

| Component | Version / detail |
|---|---|
| NOS | **SONiC / AsterNOS `V5.2R018P02-20261117.222917`**, commit `dbddd3d17d`, built 2026-11-17 by jenkins@TaiShan2280 |
| Userland | Debian 9.13 (stretch), glibc 2.24, gcc 6.3.0 (no kernel headers/source on device) |
| Kernel | **5.10.34-103** (SMP preempt, aarch64), config + System.map + source map captured |
| Modules | 315 `.ko`; out-of-tree `mvcpss.ko` (**Marvell CPSS 4.3.12**, 1.16 MB) and `x204y-24gt.ko` (**Asterfusion i2c driver**, 470 KB); vermagic `5.10.34-103 SMP preempt mod_unload aarch64` |
| SAI/SDK | `mrvllibsai 1.6.3` (XPSAI for Marvell, SAI v1.6.3) → `/usr/lib/libsai.so` 84.6 MB aarch64; `libXdkCpss.so`; `libsairedis 1.0.0`, `libsaimetadata 1.0.0`, `syncd 1.0.0` |
| SAI deps | `libpython2.7.so.1.0`, `libnl-3/3.5`, `libcrypt.so.1`, `libz.so.1`, `libgcc_s.so.1`, `libc.so.6` |
| SDK extras | `/opt/marvell/firmware/*.fw` (AC5X/AC5P IPfix, Falcon, Bobcat2, Aldrin, …), `/usr/include/sai/*` headers, `iDebug_ac5x.xml`, `mrvlcmd` |
| Platform pkg | `sonic-platform-asterfusion-x204y-24gt 1.0.0`: `x204y-24gt.ko`, sensors script, `asterProcess` (install/uninstall, PoE), `platform_api_mgnt.sh`, `rsmu_ctl`, `idtcm.bin` |
| Platform API | I2C `6-0040` (`x204y_24gt` driver) exposes `X204Y_24GT_{FAN,Led,Reset,Sensor,SFP,SYS}` attrs; CPLD 0x21, board 0x11; fan/PSU/temp/LED/SFP control |
| Config | `/etc/sonic/config_db.json`, `sai.profile` (`mode=1`, `hwId=alleyCat5x`, `SAI_INIT_CONFIG_FILE=/usr/share/sonic/hwsku/profile.ini`), `port_config.ini` (28 ports), `profile.ini`, buffers/qos j2, PTP profiles, FRR, SNMP, `manufacturer.json`, `OEM` |
| Licenses | `/etc/sonic/lic/F03716BC349-20261126-license` (294 bytes) |
| Containers | 20 images (syncd-mrvl 604 MB, orchagent 419 MB, …); not archived locally on request — `libsai`/SDK files and syncd scripts are extracted in `sai-sdk/`, images can be regenerated with `docker save` |

## 4. What is in `backup/`

| Directory | Contents |
|---|---|
| `inventory/` | `inventory.txt` (52k lines: dpkg, lsblk/blkid/fdisk, i2c scans, sensors, ethtool, docker inspect), `docker_inspect_full.json`, SONiC `show` outputs, post-boot state |
| `boot/` | `boot_artifacts.tar.gz` (kernel, initrd, config, System.map, all DTBs, grub.cfg/grubenv, EFI binaries), EFI binaries, grub configs |
| `firmware/` | `spi_mtd0.bin.gz` (4 MiB SPI flash incl. TF-A+U-Boot), `uboot_env.bin`/`.txt`/`_live.txt` (CRC verified), eMMC boot0/boot1 dumps, p1 EFI + p2 ONIE raw images |
| `kernel/` | vmlinuz, initrd, config, System.map, `proc_config.gz`, `ac5x-204.dtb`, decompiled `dts/` (all 11 DTBs + ONIE 4.19 DTB) |
| `modules/` | `/lib/modules/5.10.34-103` tarball, extra `.ko` (mvcpss, x204y-24gt), modinfo |
| `sai-sdk/` | `sdk_libsai_extracts.tar.gz` (libsai + SDK + headers + firmware), runtime deps tar, hwsku `sai.profile`, syncd scripts/config, dpkg lists; docker image archive removed on request |
| `platform/` | platform package files, SKU configs (`port_config.ini`, `profile.ini`, `sai.profile`, buffers/qos) |
| `config/` | `/etc/sonic` tar (configs, PTP, FRR, SNMP, license), `running_config_all.txt`, `rc.local` |
| `filesystem/` | EFI p1 and ONIE p2 file extracts, `/var/log`, eMMC GPT head + backup (a full `/host` capture was skipped on request; docker images are saved separately) |
| `hardware/` | syseeprom, I2C platform attrs, dmesg pre/post boot, journal, kernel debug views, devicetree tar |
| `serial/` | U-Boot session transcript (`version`, `printenv`, `bdinfo`, `mmc info/part`, `sf probe`), full boot log (TF-A → U-Boot → GRUB → kernel → login) |
| `reports/` | this report, `MANIFEST.sha256` |

## 5. Gaps / not available on the device

- **No kernel headers or source** on the switch (`/usr/src` empty, no `linux-headers-*`), so out-of-tree modules cannot be rebuilt on-device. Needed: Asterfusion kernel 5.10.34-103 source/headers (build commit `dbddd3d17d`), or a custom kernel build using `config-5.10.34-103`.
- **No source** for `mvcpss.ko` (CPSS 4.3.12) or `x204y-24gt.ko` — binary-only.
- `libsai.so` is **binary-only and requires Python 2.7**; Ubuntu 26.04 has no Python 2. Plan: run `syncd` in a Debian-9-based container (recommended) or ship `libpython2.7` + `libnl 3.5` compat libs (captured in `sai-sdk/sai_runtime_deps.tar.gz`).
- Kernel config is vendor-specific: `CONFIG_PINCTRL_AC5=y`, `marvell,ac5-*` DT compatibles — Ubuntu's generic arm64 kernel likely lacks AC5X pinctrl/GPIO/sdhci/switch drivers. Either keep the vendor 5.10.34 kernel + Ubuntu userland, or backport AC5X drivers.
- A full `/host` filesystem capture was intentionally skipped on request. The boot
  partition raw images (p1/p2), GPT head/backup, docker images, platform files and
  configs are all captured separately. Raw p3 (28.5 GiB) was not dumped; if needed:
  `sudo dd if=/dev/mmcblk0p3 bs=4M | gzip -1 > emmc_p3.img.gz`.
- **Boot test (2026-12-08):** Ubuntu's GRUB 2.14 (official signed `grubaa64.efi`
  2.14-2ubuntu1 and a minimal image built from Ubuntu 2.14 modules) **cannot be
  chain-loaded from the stock U-Boot 2018.03**. `bootefi` takes a `Synchronous Abort`
  (`ESR 0x96000007`, `FAR 0`) inside U-Boot before GRUB runs; U-Boot resets and the
  stock GRUB 2.04 boots. Use the stock GRUB 2.04 with an Ubuntu menuentry, or U-Boot
  `booti`/`bootm` directly. Evidence: `reports/grub214-test/`.

## 6. Ubuntu 26.04 bring-up notes

1. **Boot:** U-Boot always boots `EFI/SONiC-OS/grubaa64.efi` from eMMC p1. To boot Ubuntu either
   (a) install Ubuntu arm64 to p3 (or a new partition) and add a GRUB menuentry to
   `EFI/SONiC-OS/../grub/grub.cfg` on p1 (backup `grubaa64.efi` first), or
   (b) point `bootcmd`/`efi_image` at an Ubuntu grub binary. GRUB must load a DTB
   (`ac5x-204.dtb`) and use `console=ttyS0,115200`.
2. **Kernel:** build with `config-5.10.34-103` as baseline; ensure `CONFIG_PINCTRL_AC5`,
   `marvell,ac5-sdhci` (armada-ap806-sdhci), `marvell,ac5-gpio`, `marvell,ac5-pinctrl`,
   `marvell,armada-ac5-neta`, `marvell,ac5-wd`, `marvell,ac5-pcie`, `spi-armada-3700`,
   `i2c-mv64xxx`, `orion-ehci/mdio` are enabled, plus `MVPP2`/`MVNETA` and the Marvell PHYs.
3. **Drivers:** `mvcpss.ko` and `x204y-24gt.ko` must be rebuilt against the target kernel
   (matching `vermagic`); both are self-contained (no `depends`).
4. **SAI/SDK:** run `syncd` with the captured `libsai.so`, SDK firmware, hwsku `sai.profile`
   and `profile.ini`; keep the Debian 9 runtime (or compat libs) because of `libpython2.7`.
5. **Platform:** sensors/fans/PSU/LED/SFP depend on `x204y-24gt.ko`; CPLD is 0x21, board 0x11;
   the U-Boot `pse_auto_on` I2C sequence (PoE) must be replicated if PoE is used.
6. **Licensing:** copy `/etc/sonic/lic/*` and `manufacturer.json`/`OEM`; Asterfusion
   licensing daemons may expect them at the same paths.

## 7. Backup size

`backup/` totals ~285 MB across ~175 files (largest: `sai-sdk/sai_runtime_deps.tar.gz` 39 MB,
`platform/platform_files.tar.gz` 42 MB, `boot/boot_artifacts.tar.gz` 57 MB,
`firmware/emmc_p1_efi.img.gz` 27 MB). The 630 MB docker image archive was removed on request.
