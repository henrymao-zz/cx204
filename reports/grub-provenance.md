# Where the GRUB 2.04 on the CX204Y comes from

**Finding (2026-12-08):** The GRUB 2.04 binaries on the switch are **Asterfusion's
ONIE 2023.05 build**, not Debian or Ubuntu packages. The Debian 9 userland only has
`grub-common`/`grub2-common 2.02~beta3-5+deb9u2`, which is unrelated to the EFI binaries.

## 1. The three EFI GRUB binaries on the ESP (eMMC p1, `EFI System`)

| File | Size | SHA-256 | Version | Role |
|---|---|---|---|---|
| `EFI/SONiC-OS/grubaa64.efi` | 1,224,704 | `5f67b5e293e913982db5884337901696cf757dc2d391daf4fa82e6fa955a826c` | 2.04 | **Active SONiC bootloader** — U-Boot env `efi_image=EFI/SONiC-OS/grubaa64.efi` |
| `EFI/BOOT/BOOTAA64.EFI` | 1,236,992 | `d4c9d1f35e1358d321a8d3b7d8213f14a19b3267791cf7a2b5463e12f66fd386` | 2.04 | ONIE recovery path (`EFI/BOOT/grub.cfg` → ONIE partition) |
| `EFI/onie/grubaa64.efi` | 1,236,992 | `d4c9d1f35e1358d321a8d3b7d8213f14a19b3267791cf7a2b5463e12f66fd386` | 2.04 | ONIE 2023.05's own GRUB (byte-identical to `BOOTAA64.EFI`) |
| `EFI/SONiC-OS/grubaa64-test.efi` | 507,904 | `fb5c8b2448a3b440c00e2ecc8203d86f755a4b9f46f9743706b895d595b2c3ba` | **2.04-1ubuntu26** | Test artifact; **not** used by `bootcmd` |

All are unsigned (PE certificate table size 0) and carry GRUB's fixed build timestamp
(2015-01-01), with no debug directory.

## 2. Proof that the SONiC GRUB and the ONIE GRUB come from the same build

PE section hashes (SHA-256 prefixes):

| Section | `EFI/SONiC-OS/grubaa64.efi` | `EFI/BOOT/BOOTAA64.EFI` (ONIE) |
|---|---|---|
| `.text` | `180e64b019e83022` | `180e64b019e83022` |
| `.data` | `9bb45b0af3620ac4` | `9bb45b0af3620ac4` |
| `.reloc` | `9899ae53a1425283` | `9899ae53a1425283` |
| `mods` | `0608a0254ed3bdd5` | `8b26ed219dbb2fd0` |

`.text`, `.data` and `.reloc` are **byte-identical**; only the `mods` section differs
(module set + embedded memdisk/config). Both images were therefore produced from the
same GRUB 2.04 core object — i.e. the same build tree/toolchain. The SONiC image's
module set is the ONIE set minus `test` (68 vs 67 modules; see
`grub-provenance/grub-module-sets.txt`).

`EFI/SONiC-OS/grubaa64-test.efi` has completely different section hashes (a different
core build) and carries the Ubuntu package version string `2.04-1ubuntu26`, which is
Ubuntu 20.04 (focal) `grub-efi-arm64-bin 2.04-1ubuntu26`.

## 3. The build tree: Asterfusion ONIE 2023.05

The ESP's GRUB prefix `/grub/arm64-efi/` (used by SONiC's `grub.cfg` for
`insmod gzio`, `insmod part_msdos`, `insmod ext2`) contains `modinfo.sh` with:

```
grub_target_cc='aarch64-onie-linux-gnu-gcc'
grub_target_cc_version='aarch64-onie-linux-gnu-gcc (crosstool-NG 1.24.0 - ONIE-2023.05-dirty) 8.3.0'
grub_target_cppflags='... -isystem /home/laiwenqi/work/marvell_src/onie/build/x-tools/armv8a-g8.3.0-lnx4.19.67-glibc-2.29/install/aarch64-onie-linux-gnu/lib/gcc/aarch64-onie-linux-gnu/8.3.0/include ...'
```

This is Asterfusion's (dirty) **ONIE 2023.05** source tree on the build host
`/home/laiwenqi/work/marvell_src/onie/...`, using crosstool-NG `aarch64-onie-linux-gnu-gcc 8.3.0`
and glibc 2.29. The SONiC image build bundles this GRUB module tree and installs it
as `/grub` on the EFI partition.

## 4. Corroborating metadata

- `onie_version=2023.05`, `onie_kernel_version=4.19.67` — ONIE GRUB config on the
  ESP (`EFI/onie/grub.cfg` → `grub-machine.cfg` on the ONIE partition).
- `machine.conf` (platform `arm64-asterfusion_cx204y_24gt_c-r0`):
  `onie_uefi_boot_loader=grubaa64.efi`, `onie_grub_image_name=grubaa64.efi`,
  `onie_secure_boot=yes` (but the binaries are unsigned; U-Boot does not verify them).
- SONiC image build: `AsterNOS V5.2R018P02-20261117.222917`, commit `dbddd3d17d`,
  built 2026-11-17 by `jenkins@TaiShan2280` — the build that installed
  `EFI/SONiC-OS/grubaa64.efi` and the ESP `/grub` modules.
- Host packages: `grub-common 2.02~beta3-5+deb9u2`, `grub2-common 2.02~beta3-5+deb9u2`
  (Debian 9) — host-side tools only; no 2.04 package is installed.
- `/usr/lib/grub` on the host contains only a `grub-mkconfig_lib` symlink, no EFI modules.
- The SONiC image's `platform/x86_64-grub/` directory is empty (the rc.local
  migration path that would install a grub `.deb` is not populated on this image).

## 5. Answer

- **The GRUB 2.04 used to boot SONiC is Asterfusion's ONIE 2023.05 GRUB build**
  (same core object as ONIE's own bootloader, SONiC-specific module set), installed
  by the AsterNOS/SONiC image build. It is **not** from Debian 9's grub 2.02 packages
  and **not** from Ubuntu.
- **The ONIE recovery GRUB** (`EFI/BOOT/BOOTAA64.EFI` = `EFI/onie/grubaa64.efi`) is
  ONIE 2023.05's own GRUB 2.04 with the ONIE module set.
- **`grubaa64-test.efi`** is an Ubuntu 20.04 `2.04-1ubuntu26` build left as a test
  artifact; it is not referenced by the U-Boot environment.
