# CX204Y-24GT-M-S backup

Collected 2026-12-08 from `admin@cx204` (SONiC AsterNOS V5.2R018P02-20261117.222917)
and the U-Boot/GRUB boot chain over `/dev/ttyUSB1` (115200 8N1).

## Quick map

- `reports/collection-report.md` — full inventory, versions, gaps, Ubuntu 26.04 bring-up notes.
- `reports/MANIFEST.sha256` — checksums of every file.
- `PLAN.md` (one level up) — the collection plan and status.

## Restore / usage hints

- **Firmware**: `firmware/spi_mtd0.bin.gz` is the complete 4 MiB SPI flash
  (Marvell HMIT header + TF-A BL1/BL2/BL31 + U-Boot + env). Do not flash it back
  unless recovering; `uboot_env.bin` is the 64 KiB env block at 0x3F0000.
- **Boot**: eMMC p1 (EFI, 256 MiB) is dumped as `firmware/emmc_p1_efi.img.gz`;
  GRUB config is `boot/efi_grub_cfg.txt` (same as `/host/grub/grub.cfg`).
  p2 (ONIE 2023.05) is `firmware/emmc_p2_onie.img.gz`.
- **Kernel**: `kernel/vmlinuz-5.10.34-103`, `initrd.img-5.10.34-103`,
  `config-5.10.34-103`, `System.map-5.10.34-103`, DTBs in `kernel/dts/`.
- **Modules**: `modules/lib_modules.tar.gz` (315 modules) and
  `modules/extra/{mvcpss.ko,x204y-24gt.ko}`.
- **SAI/SDK**: `sai-sdk/sdk_libsai_extracts.tar.gz` (libsai.so, libXdkCpss.so,
  /opt/marvell firmware, SAI headers), `sai-sdk/sai_runtime_deps.tar.gz`
  (Python 2.7/libnl/zlib), `sai-sdk/syncd_init_common.sh`, hwsku `sai.profile`.
  The docker image archive was removed on request; regenerate from the switch with
  `docker save $(docker images -q | sort -u) | gzip -1`.
- **Config/license**: `config/etc_sonic.tar.gz` (contains `lic/`), `config/running_config_all.txt`.
- **Filesystem**: `filesystem/` has the EFI p1 and ONIE p2 file extracts, `/var/log`
  and the eMMC GPT head/backup. A full `/host` capture and the docker image archive
  were intentionally skipped; the SONiC platform/config files are in `platform/` and `config/`.
- **Hardware**: `hardware/syseeprom_leds.txt`, `hardware/i2c_platform_details.txt`,
  `hardware/devicetree.tar.gz`, dmesg/journal pre- and post-boot.
- **Serial**: `serial/uboot_session_clean.txt` (live `printenv`, `bdinfo`,
  `mmc info`, `sf probe`), `serial/uboot_grub_kernel_boot_clean.txt` (full boot log).

## Verify

```sh
cd /home/henrymao/asterfusion/cx204/backup
sha256sum -c reports/MANIFEST.sha256
for f in $(find . -name '*.tar.gz' -o -name '*.img.gz'); do gzip -t "$f" || echo "BAD $f"; done
```
