# Reproducing the CX204Y software build locally

**Assessment date:** 2026-12-08 · **Target:** Asterfusion CX204Y-24GT-M-S
**Public sources checked:** `github.com/asterfusion/onie`, `asterfusion/asternos_patches`,
`asterfusion/asternos_binaries`, `asterfusion/asternos_sai`, `asterfusion/onie_legacy`,
plus `opencomputeproject/onie` tag 2023.05.

## Summary

| Component | Reproducible locally? | Public source |
|---|---|---|
| **GRUB 2.04** (`grubaa64.efi`) | **Yes** (functional; byte-identical core likely with the same toolchain) | `asterfusion/onie` + upstream grub 2.04 |
| **Platform driver** `x204y-24gt.ko` | **Yes** — source is public | `asternos_patches/platform/marvell-arm64/sonic-platform-asterfusion/x204y-24gt/modules/x204y-24gt.c` |
| **CPSS driver** `mvcpss.ko` | **Yes** — source is public | `asternos_patches/platform/marvell/sonic-platform-asterfusion/common/modules/cpss/mvcpss_main.c` |
| **Device/SKU configs** (`machine.conf`, `sai.profile`, `port_config.ini`, …) | **Yes** — exact files public | `asternos_patches/device/asterfusion/arm64-asterfusion_cx204y_24gt_c-r0/` |
| **SONiC/AsterNOS image** (exact switch build) | **No** — build commit/patches and matching binaries are private | — |
| **Newer SONiC image** for cx204y_24gt_c | **Yes** — community build flow | `sonic-buildimage` + `asternos_patches` 202311 + `asternos_binaries` |
| **ONIE installer** for this exact machine | **No** — machine config private | GRUB part is public |
| **U-Boot / TF-A** | **No** — binary only (SPI dump) | Marvell 2018.03, not published |

## 1. GRUB 2.04 — the bootloader build is public

The switch's GRUB 2.04 binaries come from Asterfusion's **ONIE 2023.05** tree
(see `reports/grub-provenance.md`). The public fork
[`asterfusion/onie`](https://github.com/asterfusion/onie) contains everything needed:

- `build-config/make/grub.make`: `GRUB_VERSION = 2.04`.
- `upstream/grub-2.04.tar.xz.sha1` = `3ed21de7be5970d7638b9f526bca3292af78e0fc`,
  which matches the upstream GNU grub 2.04 tarball (verified locally).
- `build-config/scripts/mk-grub-efi-image`: builds a monolithic arm64-efi image with an
  embedded config that reads `$cmdpath/grub.cfg`, plus a module list.
- `build-config/conf/crosstool/gcc-8.3.0/glibc-2.29/crosstool.armv8a.config`:
  **crosstool-NG 1.24.0, gcc 8.3.0, glibc 2.29** — exactly the toolchain recorded in the
  switch's `/grub/arm64-efi/modinfo.sh`
  (`aarch64-onie-linux-gnu-gcc (crosstool-NG 1.24.0 - ONIE-2023.05-dirty) 8.3.0`).

Module sets extracted from the switch binaries (`.modname` of each embedded module):

- ONIE `grubaa64.efi` (`EFI/BOOT/BOOTAA64.EFI`): **68 modules**
- SONiC `grubaa64.efi`: **67 modules** — the same set **minus `test`**
  (`only in ONIE: test`). The rest of the 12,288-byte difference comes from the
  embedded memdisk/config objects (both images have one memdisk, type 2, and one
  embedded config, type 3).
- Both are standalone images built the same way as `mk-grub-efi-image`
  (embedded config reads `$cmdpath/grub.cfg`).

**Caveat:** Asterfusion's tree is "dirty" (local patches not all published) and the build
path (`/home/laiwenqi/work/marvell_src/onie/...`) is embedded in the module build flags.
A local build with the published crosstool config and grub 2.04 source will produce a
functionally identical bootloader; byte-identical `.text` requires matching the exact
source revision, patches, and build paths.

## 2. Platform drivers — sources are public

`asterfusion/asternos_patches` (branch `202311`) publishes:

- `platform/marvell-arm64/sonic-platform-asterfusion/x204y-24gt/modules/x204y-24gt.c`
  (654 lines) — the exact source for the switch's `x204y-24gt.ko`
  (`Asterfusion_i2c_probe`, `X204Y_24GT_SYS_group`, etc.).
- `platform/marvell/sonic-platform-asterfusion/common/modules/cpss/mvcpss_main.c`
  — the Marvell CPSS kernel-module source (`mvcpss.ko`).
- `device/asterfusion/arm64-asterfusion_cx204y_24gt_c-r0/` — the exact device config,
  including `machine.conf` (identical to the switch's
  `onie_platform=arm64-asterfusion_cx204y_24gt_c-r0`, `onie_vendor_id=42623`,
  `onie_secure_boot=yes`) and SKU directories `CX204Y-24GT-M-S/…` with
  `sai.profile`, `profile.ini`, `port_config.ini`, buffers/qos templates.
- `install.sh` pins `sonic-buildimage` commit `88617c7765e90837e5ff8f1a9d16984e977675a3`
  (branch 202311) and copies `device/`, `files/`, `platform/`, `rules/` into the build tree.

To rebuild the modules you need matching kernel headers for the running kernel
(`5.10.34-103`). The public `asternos_binaries` provides headers for **5.10.218**
(`linux-headers-5.10.0-30-2-arm64`), not 5.10.34-103, so either build the vendor
kernel/headers or use the public 5.10.218 packages for a newer image.

## 3. Prebuilt binaries published by Asterfusion

`asterfusion/asternos_binaries/marvell/arm64/`:

- `sai/mrvllibsai_1.13.3-5_arm64.deb` (+ debug package)
- `kernel/linux-image-5.10.0-30-2-arm64-unsigned`, `linux-headers-5.10.0-30-2-arm64`,
  `linux-headers-5.10.0-30-2-common`, `-common-rt`

These are **newer** than the switch's software (`mrvllibsai 1.6.3`, kernel `5.10.34-103`),
so they cannot reproduce the exact running image, but they can build a newer
SONiC/AsterNOS image for the same hardware.

`asterfusion/asternos_sai` is the SAI source tree (SONiC SAI); `asterfusion/asternos_binaries`
carries the Marvell prebuilt objects.

## 4. What is not reproducible from public sources

- **The exact AsterNOS build on the switch**: `V5.2R018P02-20261117.222917`, commit
  `dbddd3d17d`, Debian 9.13, kernel 5.10.34-103, `mrvllibsai 1.6.3`, CPSS 4.3.12.
  The public patch branch is 202311 (SONiC 202311) and the public binaries are
  5.10.218/1.13.3 — a different generation.
- **The exact ONIE installer**: the switch's ONIE initrd reports
  `onie_version=2023.05`, `onie_build_machine=ac5x-24c62`,
  `onie_build_platform=arm64-ac5x-24c62-r0`, build date `2026-11-13T17:24+08:00`.
  That machine config is not in `asterfusion/onie` (default branch has
  `machine/asterfusion/{cx308p,cx312p,cx532p,cx564p,cx732q,x308p,…}`, no cx204y)
  nor in `onie_legacy`. The GRUB toolchain/build is public; the machine-specific ONIE
  installer is not.
- **U-Boot 2018.03-3.0.0 and TF-A v2.1**: binary-only in the SPI flash dump
  (`firmware/spi_mtd0.bin.gz`); no public source in the Asterfusion repos.

## 5. Suggested local reproduction steps

1. **GRUB 2.14? no — 2.04**: build grub 2.04 with the ONIE crosstool config
   (`build-config/conf/crosstool/gcc-8.3.0/glibc-2.29/crosstool.armv8a.config`),
   then run `build-config/scripts/mk-grub-efi-image` with the ONIE module list
   (and minus `search_label`, `test`, `video_colors` for the SONiC variant).
   Compare `.text`/`.data`/`.reloc` hashes with `reports/grub-provenance/pe-section-hashes.txt`.
2. **Platform driver**: compile `x204y-24gt.c` and `mvcpss_main.c` against matching
   kernel headers; verify the sysfs groups (`X204Y_24GT_SYS/FAN/LED/Reset/SFP/Sensor`).
3. **Newer SONiC image**: `sonic-buildimage` at commit `88617c77…` + `asternos_patches`
   branch `202311` + `asternos_binaries`; follow `asternos_patches/README.md`
   (`make init`, copy patches, `sudo ./install.sh`).
4. **Exact switch image**: not possible from public sources; use the captured
   `backup/` (kernel, modules, libsai 1.6.3, SDK firmware, config, licenses) as the
   reference/artifact store.
