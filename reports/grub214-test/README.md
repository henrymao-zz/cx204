# Ubuntu GRUB 2.14 on CX204Y — bootefi test (FAILED)

**Date:** 2026-12-08 · **Target:** Asterfusion CX204Y-24GT-M-S (Marvell AC5X, U-Boot 2018.03-3.0.0)

## Goal

Load Ubuntu's GRUB 2.14 arm64 EFI image from the stock U-Boot via `bootefi`, to see
whether Ubuntu 26.04's bootloader can run on this hardware.

## Images tested

| Image | Size | Notes |
|---|---|---|
| `grub-efi-arm64-signed` 1.215+2.14-2ubuntu1 `grubaa64.efi` | 2,967,432 B | Official Ubuntu 26.04 (resolute) signed image |
| Minimal image built with Ubuntu's 2.14 modules (`grub-mkimage -O arm64-efi`) | 696 KB | prefix `/ubuntutest`, config on the ESP |
| Stock `grubaa64.efi` (GRUB 2.04) | 1.2 MB | Known-good, booted by `bootcmd` |

## Procedure (U-Boot prompt, serial 115200)

```
# interrupt autoboot (Hit any key), then:
fatload mmc 0:1 0x202000000 EFI/ubuntu-test/grubaa64.efi
bootefi 0x202000000
```

`fatload` succeeded in both cases (e.g. `2967432 bytes read in 146 ms`).

## Result

Both GRUB 2.14 images crash U-Boot immediately in `bootefi` — before GRUB prints
anything. U-Boot then resets the CPU and the normal SONiC boot continues:

```
## Starting EFI application at 202000000 ...
WARNING: using memory device/image path, this may confuse some payloads!
Scanning disk sdhci@805c0000.blk...
Found 4 disks
WARNING: Invalid device tree, expect boot to fail
"Synchronous Abort" handler, esr 0x96000007     <-- data abort, FAR=0 (NULL deref)
MPIDR: 81000000
FAR:  0
SPSR: a00003c9
Rel. offs: 7ff09000
elr: 0000000280090c48 lr : 0000000280090c48 (reloc)
...
Resetting CPU ...
```

The `elr` is inside U-Boot (relocation base `0x27ff09000`), so the abort happens in
U-Boot's EFI boot-services/runtime path, not in GRUB code. GRUB 2.14 never reaches
its first output ("Welcome to GRUB!").

The same manual `fatload` + `bootefi` path with the **stock GRUB 2.04** image works
(the system boots SONiC normally through `bootcmd`).

## PE comparison

The 2.04 and 2.14 images have essentially identical PE32+ headers: Machine 0xaa64,
Subsystem 0xa (EFI application), SectionAlignment/FileAlignment 0x1000, ImageBase 0,
4 sections (`.text`, `.data`, `mods`, `.reloc`; the signed image adds `.sbat`).
The failure is therefore not caused by size, signing or section layout, but by
GRUB 2.14's use of U-Boot EFI boot services that the Marvell U-Boot 2018.03
implementation mishandles.

## Conclusion and options

**Ubuntu GRUB 2.14 cannot be chain-loaded from the stock U-Boot 2018.03 on this board.**

Workarounds:

1. **Use the stock GRUB 2.04** to boot Ubuntu: install the Ubuntu arm64 rootfs/kernel
   on eMMC (p3 or a new partition) and add a menuentry to the p1 `/grub/grub.cfg`
   loading the Ubuntu kernel, initrd and DTB. GRUB 2.04 is proven to work here.
2. **Bypass GRUB with U-Boot `booti`**: the U-Boot binary contains `booti`/`bootm`.
   Load the Ubuntu arm64 `Image`, DTB (`ac5x-204.dtb` or Ubuntu's) and initramfs to
   memory and run `booti <kernel> <initrd> <dtb>` with the Ubuntu root= parameters.
3. **Upgrade/replace U-Boot** with a build whose EFI implementation supports what
   GRUB 2.14 uses (a newer mainline U-Boot for AC5X/Alleycat5X, if available), then
   re-test `bootefi`.

## Files

- `grub214-small.efi` — minimal GRUB 2.14 image built from Ubuntu 2.14 modules
- `test-grub.cfg` — its embedded-prefix config
- `crash-register-dump.txt` — U-Boot synchronous-abort dump
- `SHA256SUMS` — image checksum
- Full serial logs: `../../serial/grub214_test_raw.bin`, `../../serial/grub214_small_raw.bin.gz`
