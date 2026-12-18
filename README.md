# Asterfusion CX204Y-24GT-M-S — Hardware and Driver Detail

Document generated from a live audit of `cx204` (SONiC AsterNOS `V5.2R018P02-20261117.222917`)
and its U-Boot/GRUB boot chain on 2026-12-08. Sources: running kernel, `/proc/device-tree`,
`dmesg`, U-Boot session, I2C scan, platform sysfs, SAI container, and raw flash/eMMC dumps.

---

## 1. Product identification

| Field | Value |
|---|---|
| Product name | **CX204Y-24GT-M-S** (SONiC SKU `arm64-asterfusion_cx204y_24gt_c-r0`) |
| Part number | `GESP1U-M2-4Y24GT-HPW0-F1AC65` |
| Main board | `SW-AC5X-C1-V2.0-25100C349` (board version `0x11`) |
| Serial / MAC | `F03716BC349` / base MAC `60:EB:5A:01:92:D3` |
| Manufacturer | Asterfusion (switch vendor Marvell, made in CN) |
| CPLD version | `0x21` |
| ONIE version | `2023.05` (installed on eMMC p2; syseeprom says "none") |
| NOS | SONiC / AsterNOS `V5.2R018P02-20261117.222917`, Debian 9.13 |

The system EEPROM (TlvInfo, checksum valid) reports 2 MAC addresses, device version 1,
platform `arm64-asterfusion_cx204y_24gt_c-r0`.

---

## 2. SoC, CPU and memory

| Item | Detail |
|---|---|
| SoC | **Marvell AC5X / Alleycat5X 98DX3510-A1** (integrated switch + CPU) |
| CPU cores | **2 × ARM Cortex-A55** (CPU part `0xd05`, implementer `0x41`), aarch64, PSCI `smc` |
| CPU clock | 1500 MHz (`bdinfo`), `core_clock` 400 MHz fixed-clock node, `axi_clock` 325 MHz |
| DDR | **4 GiB @ `0x200000000`** (`bdinfo` size `0x1_0000_0000`), DDR 1200 MHz |
| DT memory node | `reg = <0x02 0x00 0x00 0x40000000>` (1 GiB placeholder); **U-Boot rewrites it to 4 GiB at boot** |
| Reserved memory | `shared-dma-pool` 4 MiB @ `0x200000000`; `ramoops` 1 MiB @ `0x200400000` (record/console 16 KiB each) |
| Interrupts | GICv3 (`arm,gic-v3`), 128 SPIs, redistributor stride 0x20000 |
| DMA | `marvell,mv_dma` with the reserved pool; DMA ranges `0x0..0x1_0000_0000` |
| Cache | shared L2 (`cache` node), per-CPU `next-level-cache` |

`/proc/cpuinfo` shows 2 processors, features `fp asimd evtstrm aes pmull sha1 sha2 crc32 atomics …`.

---

## 3. Storage

### 3.1 eMMC (`/dev/mmcblk0`)

| Property | Value |
|---|---|
| Device | 28.9 GiB eMMC, **MMC 5.1**, 8-bit bus, DDR52 (actual clock 50 MHz, 52 MHz requested) |
| Name / IDs | `A3A55B`, manufacturer ID `0xd6`, OEM `0x103` |
| Boot partitions | `mmcblk0boot0`, `mmcblk0boot1` — **4 MiB each** (both dumped; all zeros on this unit) |
| RPMB | `mmcblk0rpmb` 16 MiB (chardev 239:0) |
| Partition table | GPT (PTUUID `1e010f13-f0d3-4ab2-8f4f-8df8588b4c76`) |

| Partition | Size | FS | Label / UUID | Use |
|---|---|---|---|---|
| p1 | 256 MiB | vfat | `EFI System` / `0000-0050` | GRUB EFI binaries, SONiC-OS `Image`+DTB fallback, ONIE grub |
| p2 | 128 MiB | ext4 | `ONIE-BOOT` / `3a80dd80-e4d2-4927-8bb3-141c245d2d2d` | ONIE 2023.05 (kernel 4.19.67) |
| p3 | 28.5 GiB | ext4 | `SONiC-OS` / `df815f57-6f38-4d91-ad2a-8ee621141b9e` | SONiC image(s), `/host`, `/boot` |

GPT type GUIDs: p1 `c12a7328-f81f-11d2-ba4b-00a0c93ec93b` (EFI),
p2 `7412f7d5-a156-4b13-81dc-867174929325` (ONIE), p3 `0fc63daf-…` (Linux filesystem).

### 3.2 SPI NOR (`/dev/mtd0`)

| Property | Value |
|---|---|
| Chip | **Winbond w25q32bv**, 4 MiB, 256-byte page, 4 KiB erase |
| MTD | `mtd0` = `spi_flash_part0`; kernel truncates the declared 8 MiB partition to 4 MiB and disables the (out-of-reach) `part1`/`part2` |
| Contents | Marvell `HMIT` boot header, **TF-A BL1/BL2/BL31 v2.1** (`Marvell-devel-18.12.0`), **U-Boot 2018.03-3.0.0** |
| U-Boot env | at **`0x3F0000`**, 64 KiB (`Environment size: 1636/65532`), CRC32 valid |
| Env CRC | stored little-endian `0xE0BD89D0`; computed CRC matches over bytes 4..0x10000 |

### 3.3 Other storage

- **NAND**: DT describes `marvell,ac5-nand-controller` at `0x805b0000` with a `nand@0`
  (hw ECC 12-bit/512 B). No NAND MTD device appears — the controller node is unused on this board.
- **PCIe**: `marvell,ac5-pcie` node at `0x800a0000` is `status = "disabled"`.
- **USB**: EHCI host at `0x7f080000` (`marvell,orion-ehci`, 480 Mbps) and ChipIdea
  peripheral controller at `0x7f0a0000` (`dr_mode = "peripheral"`); only the root hub is present.

---

## 4. Boot chain

```
SPI flash 0x0  HMIT header
  ├─ TF-A BL1/BL2/BL31 v2.1 (Marvell-devel-18.12.0)
  └─ U-Boot 2018.03-3.0.0 (Sep 05 2022; aarch64-elf-gcc 8.3.0, GNU ld 2.32)
       env @ 0x3F0000: bootdelay=3, bootcmd=run bootefi
       bootefi = fatload mmc 0:1 $kernel_addr_r $efi_image ; bootefi $kernel_addr_r
       efi_image = EFI/SONiC-OS/grubaa64.efi
         └─ eMMC p1 (EFI System, vfat)
              └─ EFI/SONiC-OS/grubaa64.efi (GRUB 2.04)
                   └─ /grub/grub.cfg on p1 (search --label SONiC-OS)
                        └─ p3: vmlinuz-5.10.34-103 + initrd + ac5x-204.dtb
```

Key U-Boot environment (live `printenv`; flash copy identical):

```
bootcmd=run bootefi
bootefi=fatload mmc 0:1 $kernel_addr_r $efi_image;bootefi $kernel_addr_r
efi_image=EFI/SONiC-OS/grubaa64.efi
bootdelay=3
ethaddr=00:51:82:11:22:00   eth1..4addr=00:51:82:11:22:01..04
ethprime=eth0  netdev=eth0  ipaddr=0.0.0.0  serverip=0.0.0.0
console=console=ttyS0,115200 earlycon=uart8250,mmio32,0xf0512000
kernel_addr_r=0x202000000  fdt_addr_r=0x201000000  initrd_addr=0x206000000
pse_auto_on=i2c dev 1 && i2c mw 0x7f 0x12 0x00 && i2c mw 0x7f 0x13 0x0f \
            && i2c mw 0x7f 0x14 0x00 && i2c mw 0x7f 0x1d 0xbc && i2c mw 0x7f 0xd7 0x10
```

`pse_auto_on` is the **PoE controller bring-up** sequence on I2C bus 1 at address `0x7f`
(PoE SKUs only; the M-S unit reports `device_type=0`, i.e. non-PoE).

U-Boot `bdinfo`:

```
DRAM bank 0: start 0x200000000, size 0x100000000 (4 GiB)
boot_params 0x200000100   relocaddr 0x27FF09000   TLB 0x27FFF0000
fdt_blob 0x27ffb7b30       baudrate 115200
```

GRUB 2.04 config (`/grub/grub.cfg` on p1, identical to `/host/grub/grub.cfg`):
timeout 5, `saved_entry` default, two SONiC entries (current and `image-0-…`), and an
`ONIE INSTALL` entry that chains `EFI/onie/grubaa64.efi`. Kernel command line:

```
root=UUID=df815f57-… rw console=tty0 console=ttyS0,115200n8 quiet net.ifnames=0
biosdevname=0 loop=/image-V5.2R018P02-…/fs.squashfs loopfstype=squashfs
default_hugepagesz=32M hugepagesz=32M hugepages=4 apparmor=1 security=apparmor
varlog_size=4096 usbcore.autosuspend=-1 efi_pstore.pstore_disable=1 pstore.backend=ramoops
```

**GRUB provenance:** the 2.04 binaries are **Asterfusion's ONIE 2023.05 build**, not
Debian/Ubuntu packages. `EFI/SONiC-OS/grubaa64.efi` and the ONIE bootloader
`EFI/BOOT/BOOTAA64.EFI` (= `EFI/onie/grubaa64.efi`) share byte-identical
`.text`/`.data`/`.reloc` sections (same core object) and differ only in the embedded
module set; the ESP `/grub/arm64-efi/modinfo.sh` shows the build toolchain
`aarch64-onie-linux-gnu-gcc (crosstool-NG 1.24.0 - ONIE-2023.05-dirty) 8.3.0` and
Asterfusion's ONIE tree path `/home/laiwenqi/work/marvell_src/onie/...`.
`grubaa64-test.efi` is a separate Ubuntu 20.04 `2.04-1ubuntu26` test image, not used by
`bootcmd`. The Debian 9 host packages are only `grub-common/grub2-common 2.02~beta3`
(host tools), unrelated to these EFI binaries. Details: `reports/grub-provenance.md`.

Recovery path: `EFI/BOOT/BOOTAA64.EFI` → `EFI/BOOT/grub.cfg` (fs UUID `3a80…`) →
ONIE partition `/grub/grub.cfg` → ONIE menu.

UEFI variables are not used (no BootOrder); the boot order is entirely U-Boot environment.

### 4.1 What selects the GRUB binary — and how ONIE changes it

`efi_image` is the only boot-order control. The path is relative to eMMC p1 (no leading
`/`), and anything that edits it changes what the next reboot runs:

| Action | Effect on `efi_image` |
|---|---|
| Factory SONiC | `EFI/SONiC-OS/grubaa64.efi` |
| ONIE uninstaller (`/lib/onie/uninstall-arch`, `uninstall_system`) | `fw_setenv -f efi_image EFI/onie/grubaa64.efi` |
| Ubuntu-nos installer (`install.aarch64.sh`) | `fw_setenv -f efi_image EFI/SONiC-OS/grubaa64.efi` |

**Observed 2026-12-10:** after an uninstall and a reinstall with an installer that did
not restore `efi_image`, the install itself completed (`Installation complete.`, ONIE
printed `NOS install successful`) but the next reboot ran `EFI/onie/grubaa64.efi` →
ONIE menu → `Booting 'ONIE: Install OS'` → install mode again, even though
`onie-nos-mode -g` reported `yes` and `onie-boot-mode` reported `ONIE mode: unknown`.
Setting the variable back to the NOS loader made the very next reboot load `Ubuntu NOS`.
The installer now restores `efi_image` (ubuntu-nos `39a97a7`, generalized in `1b400a7`:
it acts whenever `fw_setenv` exists and the firmware environment defines `efi_image`).
Verified by reinstalling from ONIE with `efi_image` pointed at ONIE: the installer
logged `Pointed U-Boot efi_image at EFI/SONiC-OS/grubaa64.efi` and the reboot loaded
`Ubuntu NOS 39a97a7`; repeated with the same result for `1b400a7`.

Notes on the tools and on ONIE's own menu:

- The environment lives at `/dev/mtd0` offset `0x3F0000`, size `0x10000`
  (`/etc/fw_env.config` in ONIE). `fw_setenv`/`fw_printenv` are BusyBox 1.25.1 applets.
- BusyBox `fw_setenv` prints `End of range reached, aborting` and
  `Error: can't write fw_env to flash` and exits 255 **even though the variable and
  its CRC are written** — confirm with `fw_printenv` or by reading the flash, not with
  `$?`. ONIE's uninstaller hides this with `> /dev/null`.
- ONIE's GRUB on p2 cannot run `serial` or `load_env` in this build
  (`error: can't find command 'load_env'`), so its `grub.cfg` never reads
  `onie_mode`/`onie_nos_mode` and the menu always defaults to its first entry,
  `ONIE: Install OS`. The ONIE image embeds only
  `boot chainloader configfile echo ext2 gzio linux normal part_gpt search terminal test`;
  `loadenv.mod` and `serial.mod` exist under `/grub/arm64-efi/` on p2 but the config
  never `insmod`s them. Selecting `ONIE` from the NOS menu therefore lands in install
  mode; move the menu cursor to reach Rescue or Uninstall. `onie-nos-mode -s` itself
  works (`onie-nos-mode -g` prints `yes`), it just has no effect on that menu.

---

## 5. Network ports and switching

### 5.1 Front-panel ports (28 total)

| Ports | Media | Speed | Lanes / lanes in SDK | Notes |
|---|---|---|---|---|
| Ethernet1–24 | 1G copper (RJ45) | 1000BASE-T | 0–23 | 6 external PHY reset controls (`phy1..6_rst_ctl`) |
| Ethernet25–28 | 25G fiber (SFP28) | 25G | 48–51 | 4 SFP cages, EEPROMs on I2C mux channels |

`port_config.ini` (SKU `CX204Y-24GT-M-S`) lists all 28 ports with alias = name,
autoneg off, FEC none, MTU 9216 in the running config.

### 5.2 SFP cages

- Cages 25–28 are on I2C mux **1-0076 channels 0–3** (`i2c-10..i2c-13`), EEPROM driver
  `optoe2` at `0x50` and a `dummy` page at `0x51`.
- Status/controls exported by the platform driver: `SFP_present`, `SFP_rx_loss`,
  `SFP_tx_fault`, `SFP_tx_stat`, `SFP_tx_ctrl_49..52` (lane numbers 49–52 = cages 25–28).
- On this unit cages 25 and 26 have optics (one `eSFP-10G-SR` OEM), 27/28 are empty.

### 5.3 Management Ethernet

| Item | Detail |
|---|---|
| Interface | `eth0` |
| Controller | `marvell,armada-ac5-neta` @ `0x7f020000`, driver **mvneta** |
| PHY | **Marvell 88E1510** at MDIO address `0x01` (`7f022004.mdio-mii:01`), SGMII |
| Speed | 1 Gbps full duplex, flow control rx/tx |
| MAC | hardware/uboot `00:51:82:11:22:00`; system base MAC `60:EB:5A:01:92:D3` |
| hwmon | PHY temperature is `hwmon0` (`7f022004mdiomii01`, temp1_input) |

### 5.4 Switch ASIC and data-plane driver model

The AC5X integrates the switch function. In this SONiC build the data plane is **not** a
kernel Ethernet driver:

- DT node `prestera` (`marvell,armada-ac5-switch`, interrupt 0x23) exists, and
  `CONFIG_PRESTERA=m`/`PRESTERA_PCI=m` are built, but **no prestera driver binds** on this system.
- **`mvcpss.ko`** (Marvell CPSS **4.3.12**, 1.16 MiB, out-of-tree, GPL) is loaded
  (`srcversion` build path `.../cpss_4.3.12_NIGHT_RUN/cpss`). It registers
  "Function PCI/MBUS/INT" and creates:
  - `/dev/mvIntDrv` (char 236:1)
  - `/dev/mvMbusDrv` (char 237:1)
- `libsai.so` (Marvell XPSAI) talks to CPSS through these nodes; `syncd` runs in a
  **privileged** container so it can access `/dev` (no explicit device cgroup).
- Front-panel netdevs `Ethernet1..28` are **TUN/TAP devices** (driver `tun`, bus `tap`)
  created by SONiC; they are host-facing interfaces, not hardware ports. The actual
  forwarding is done by CPSS/ASIC via SAI.

SAI/SDK stack (inside `docker-syncd-mrvl`):

| Component | Version / file |
|---|---|
| `mrvllibsai` | **1.6.3** — "XPSAI for Marvell based on SAI v1.6.3" |
| `libsai.so` | 84.6 MB, AArch64 ELF64, links `libXdkCpss.so` (6.7 KB), `libpython2.7.so.1.0`, `libnl-3.so.200`, `libnl-route-3.so.200`, `libcrypt.so.1`, `libz.so.1`, `libgcc_s.so.1`, `libc.so.6` |
| `syncd` | 1.0.0, started as `/usr/bin/syncd -u -p /usr/share/sonic/hwsku/sai.profile` |
| `libsairedis` | 1.0.0 |
| `libsaimetadata` | 1.0.0 |
| `sai.profile` | `mode=1`, `hwId=alleyCat5x`, `SAI_INIT_CONFIG_FILE=/usr/share/sonic/hwsku/profile.ini` |
| `profile.ini` | `portListWithCableLen` ports 000–051, `platformConfigFile=/usr/share/sonic/hwsku/platform.ini`, `lpm_fdb_em_profile=MAX_L3_MIN_L2_NO_EM` |
| `platform.ini` | present but **empty (0 bytes)** in this build |
| SDK firmware | `/opt/marvell/firmware/*.fw` (AC5X/AC5P IPfix, Falcon, Bobcat2, Aldrin2, BC3, …) |
| SAI headers | `/usr/include/sai/*.h` (sai.h, saiacl.h, saibfd.h, …) |
| Tools | `mrvlcmd`, `iDebug_ac5x.xml`, `saidump`, `saiplayer` |

`syncd` container mounts: `/etc/sonic` (rw), `/usr/share/sonic/hwsku` (ro, SKU dir),
`/usr/share/sonic/platform` (ro), `/var/run/redis` (rw), `/host/warmboot` (rw),
`/host/machine.conf` → `/etc/machine.conf` (rw).

---

## 6. Platform controller and I2C

### 6.1 I2C masters and muxes

| Bus | Master | Devices |
|---|---|---|
| `i2c-0` | `mv64xxx` @ `0x7f011000` | `ds1339` RTC `0x68`; `pca9548` mux `0x75` |
| `i2c-1` | `mv64xxx` @ `0x7f011100` | `pca9548` mux `0x76` |
| `i2c-2..9` | mux 0-0075 channels 0–7 | channel 4 → `i2c-6` = `x204y_24gt` @ `0x40`; channel 5 → `i2c-7` = `24c64` EEPROM @ `0x50`; channel 6 → `i2c-8` = RSMU `0x58` |
| `i2c-10..17` | mux 1-0076 channels 0–7 | channels 0–3 = SFP EEPROMs `optoe2` @ `0x50` (+ `dummy` `0x51`); channels 4–7 idle |

Platform-init module list (`asterProcess/main.py`): `i2c_dev`, `i2c-mux`,
`i2c-mux-pca9541`, `i2c-mux-pca954x force_deselect_on_exit=1`, `rsmu-i2c`, `rsmu`,
`ptp_clockmatrix`, `at24`, `optoe`, `mvcpss`; then `modprobe x204y_24gt`, then RSMU
detection (`i2cdetect -y -r 8` expects `0x58`) and `echo 8a34000 0x58 > .../i2c-8/new_device`.

### 6.2 Platform driver `x204y_24gt` (`x204y-24gt.ko`)

- Bound to I2C **6-0040** (mux0 channel 4), `i2c:x204y_24gt`, "Asterfusion X204Y-24GT-M i2c Driver".
- Registers an hwmon device and exposes these sysfs attribute groups under
  `/sys/bus/i2c/devices/6-0040/`:

| Group | Attributes | Values on this unit |
|---|---|---|
| `X204Y_24GT_SYS` | `cpld_version`, `board_version`, `device_type`, `eeprom_wp_ctrl`, `over_temp_ctrl`, `adc_status`, `poe_percent` | CPLD `0x21`, board `0x11`, `device_type=0`; power-good rails `vdd_core_0v8`, `vcc3v3`, `vcc1v2`, `vcc1v15`, `vcc1v5`, `vcc2v5`, `vcc5v`, `vtt_ddr` all normal |
| `X204Y_24GT_FAN` | `fan1..3_outlet_rpm`, `fan1..3_status`, `fan_num`, `fan_mode`, `fan_speed` | 2 fans (`fan_num=2`), raw 59/58 → **3540/3480 RPM**, mode level 4 |
| `X204Y_24GT_Sensor` | `ac5x_lm75` | raw `68` → 34 °C (value/2) |
| `X204Y_24GT_Led` | `led_loc`, `led_sys` | locator off, system LED green |
| `X204Y_24GT_Reset` | `hw_reset`, `pca9548_rst_ctl`, `phy1..6_rst_ctl` | all `0x1`; 6 copper-port PHY resets |
| `X204Y_24GT_SFP` | `SFP_present`, `SFP_rx_loss`, `SFP_tx_fault`, `SFP_tx_stat`, `SFP_tx_ctrl_49..52` | cages 25/26 present, 27/28 absent; TX enabled |

The companion user-space helper `/usr/local/bin/asterfusion_x204y_24gt_sensors.py`
(click CLI) reads these paths and implements `show environment fans/temps/system`.
It is **Python 2** code (`print` statements) — relevant for an Ubuntu port.

### 6.3 Fans, PSU, thermal, PoE

- **Fans**: 2 × exhaust fans, ~3.5 kRPM; `fan_mode` 0, level 4.
- **PSU**: `show platform psu` reports **PSU 1 OK** (single PSU on this SKU).
  `asterProcess/device.py` sets `PSU_max_power` to **740 W** by default (or 370 W for
  `CX204Y-24GT-HPW1-M-AC` / `CX204Y-24GT-M-SWP2`, 740 W for `HPW2-M-AC` / `SWP4`).
- **Thermal**: one LM75 sensor (`ac5x_lm75`), 34 °C; `over_temp_ctrl` = 0.
- **PoE**: platform supports PoE (U-Boot `pse_auto_on` on I2C 1 @ `0x7f`,
  `poe_percent` sysfs, `PSU_max_power` handling). This `M-S` SKU reports `device_type=0`
  (non-PoE).

### 6.4 Clocks, RTC, watchdog

| Item | Detail |
|---|---|
| Clock generator | **IDT/Renesas 8A34000** (RSMU) at I2C `i2c-8` `0x58`; drivers `rsmu-i2c`, `rsmu`, `ptp_clockmatrix`; firmware `/lib/firmware/idtcm.bin` |
| Fixed clocks | `core_clock` 400 MHz, `axi_clock` 325 MHz, `spi_clock` 200 MHz |
| RTC | **DS1339** at I2C `0-0068`; kernel driver `rtc-ds1307` → `rtc0` |
| Watchdog | DT node `marvell,ac5-wd` @ `0x80216000`, timeout 30 s — **no `/dev/watchdog` is registered** (driver not bound) |
| PTP | `ptp_clockmatrix` module, `/etc/sonic/ptp/*.conf` profiles; `/lib/firmware/idtcm.bin` |

---

## 7. Kernel and driver inventory

### 7.1 Kernel

| Item | Value |
|---|---|
| Version | **5.10.34-103** (SMP preempt, aarch64), built 2026-10-28 by `root@aaee67673eb4` |
| Toolchain | gcc 6.3.0 (Debian 9), GNU ld 2.28 |
| vermagic | `5.10.34-103 SMP preempt mod_unload aarch64` |
| Modules | 315 `.ko` in `/lib/modules/5.10.34-103` |
| Config | `/boot/config-5.10.34-103`, `/proc/config.gz` (captured) |
| Devicetree | `ac5x-204.dtb` (the one GRUB loads); 10 other DTBs in `/boot` |

### 7.2 Relevant kernel config

```
CONFIG_ARCH_MVEBU=y            CONFIG_PINCTRL_AC5=y          CONFIG_GPIO_MVEBU=y
CONFIG_ARMADA_37XX_CLK=y      CONFIG_ARMADA_THERMAL=y       CONFIG_ARMADA_AP806_SYSCON=y
CONFIG_MMC_SDHCI=y            CONFIG_MMC_SDHCI_XENON=y      CONFIG_MMC_SDHCI_PXAV3=y
CONFIG_SPI_ARMADA_3700=y      CONFIG_MTD_SPI_NOR=y          CONFIG_MTD_SPI_NOR_USE_4K_SECTORS=y
CONFIG_I2C_MV64XXX=m          CONFIG_I2C_MUX_PCA954x=m     CONFIG_I2C_MUX_PCA9541=m
CONFIG_GPIO_PCA953X=m         CONFIG_SENSORS_LM75=m        CONFIG_EEPROM_OPTOE=y
CONFIG_MVNETA=m               CONFIG_MVPP2=y               CONFIG_MARVELL_PHY=y
CONFIG_MARVELL_10G_PHY=y      CONFIG_NET_VENDOR_MARVELL=y  CONFIG_PRESTERA=m
CONFIG_PRESTERA_PCI=m        CONFIG_NET_DSA=y              CONFIG_NET_DSA_MV88E6XXX=y
CONFIG_PHY_MVEBU_A3700_COMPHY=y CONFIG_PHY_MVEBU_A3700_UTMI=y
CONFIG_RTC_CLASS=y            CONFIG_RTC_DRV_ARMADA38X=y    CONFIG_SERIAL_MVEBU_UART=y
CONFIG_USB_EHCI_HCD=y         CONFIG_USB_EHCI_HCD_ORION=y  CONFIG_USB_CHIPIDEA=y
CONFIG_WATCHDOG=y             CONFIG_ARMADA_37XX_WATCHDOG=m CONFIG_REGULATOR_GPIO=y
CONFIG_USB_PHY=y              CONFIG_NET_SWITCHDEV=y
```

### 7.3 Driver map (DT compatible → kernel driver)

| DT node | Compatible | Driver / config | Status on this system |
|---|---|---|---|
| `serial@12000`, `serial@12200` | `snps,dw-apb-uart` | `8250_dw` / `SERIAL_MVEBU_UART` | console `ttyS0`, `ttyS1` |
| `ethernet@20000` | `marvell,armada-ac5-neta` | `mvneta` (`CONFIG_MVNETA=m`) | `eth0`, 1G, PHY 88E1510 |
| `mdio@20000` | `marvell,orion-mdio` | `orion-mdio` | `7f022004.mdio` |
| `sdhci@805c0000` | `marvell,ac5-sdhci`, `marvell,armada-ap806-sdhci` | `sdhci-xenon` (`CONFIG_MMC_SDHCI_XENON=y`) | eMMC, DDR52, 8-bit |
| `spi@805a0000` | `marvell,armada-3700-spi` | `spi-armada-3700` | `w25q32` 4 MiB |
| `spi-flash@0` | `spi-nor` | `spi-nor` / `m25p80` | `mtd0` (3 declared partitions) |
| `i2c@11000`, `i2c@11100` | `marvell,mv78230-i2c` | `i2c-mv64xxx` (`CONFIG_I2C_MV64XXX=m`) | `i2c-0`, `i2c-1` |
| `gpio@18100` | `marvell,ac5-gpio` | `CONFIG_GPIO_MVEBU=y` present | **not bound** on this build (no driver claims the compatible); pin muxing is done by `pinctrl-ac5` |
| `pinctrl@80020100` | `marvell,ac5-pinctrl` | `pinctrl-ac5` (`CONFIG_PINCTRL_AC5=y`) | registered (`ac5-pinctrl`), I2C on mpp26/27 |
| `watchdog@80216000` | `marvell,ac5-wd` | (vendor) | **not bound**, no `/dev/watchdog` |
| `nand@805b00` | `marvell,ac5-nand-controller` | (vendor) | **not bound**; no NAND device present |
| `pcie@800a0000` | `marvell,ac5-pcie`, `snps,dw-pcie` | `pcie-armada-8k` | disabled in DT |
| `usb@80000` | `marvell,orion-ehci` | `ehci-orion` / `USB_EHCI_HCD_ORION` | root hub only |
| `usb@A0000` | `chipidea,usb2` | `ci_hdrc` (peripheral mode) | no device |
| `rtc@68` (I2C) | `dallas,ds1339` | `rtc-ds1307` | `rtc0` |
| `prestera` | `marvell,armada-ac5-switch` | `prestera` (`CONFIG_PRESTERA=m`) | **not bound**; CPSS used instead |
| I2C `6-0040` | `i2c:x204y_24gt` | `x204y-24gt.ko` (out-of-tree) | platform controller, hwmon |
| I2C `0-0075`, `1-0076` | `i2c:pca9548` | `i2c-mux-pca954x` | 2 × 8-channel muxes |
| I2C `*-0050` | `i2c:optoe2`, `i2c:24c64` | `optoe` (built-in), `at24` | SFP EEPROMs, system EEPROM |
| I2C `i2c-8` `0x58` | — | `rsmu-i2c`, `rsmu`, `ptp_clockmatrix` | IDT 8A34000 clock |
| `cp2112_i2c` | platform device | `cp2112` (USB HID I2C bridge) | **not bound**; no USB device attached |

### 7.4 Out-of-tree modules

| Module | Size | Description | vermagic |
|---|---|---|---|
| `mvcpss.ko` | 1.16 MB | Marvell CPSS 4.3.12 kernel module (PCI/MBUS/INT functions, `/dev/mvIntDrv`, `/dev/mvMbusDrv`) | `5.10.34-103 SMP preempt mod_unload aarch64` |
| `x204y-24gt.ko` | 470 KB | Asterfusion X204Y-24GT-M i2c platform driver (fans, LEDs, resets, SFP, sensors, CPLD) | same |

Both are self-contained (`depends:` empty), GPL/Dual BSD/GPL, and were built outside the
kernel tree (no `/lib/modules/.../build` link, no headers on the device).

### 7.5 What is missing on the device

- No kernel headers/source (`/usr/src` empty, no `linux-headers-*`, no `/lib/modules/.../build`).
- No source for `mvcpss.ko`, `x204y-24gt.ko`, or the platform CPLD/FPGA bitstream.
- `libsai.so` and the Marvell SDK are binary-only.
- U-Boot/TF-A source is not on the device (binary in the SPI dump only).

---

## 8. SONiC integration summary

| Item | Value |
|---|---|
| Platform package | `sonic-platform-asterfusion-x204y-24gt 1.0.0` |
| Platform init | `x204y_24gt-platform-init.service` → `/usr/local/bin/asterProcess/main.py install` |
| Init actions | depmod; modprobe i2c/mux/rsmu/ptp/at24/optoe/mvcpss; instantiate muxes/optoe via `new_device`; `modprobe x204y_24gt`; RSMU detect/install; `platform_api_mgnt.sh install`; device init (enable SFP TX, LED green, PSU type from syseeprom); platform status thread |
| Config | `/etc/sonic/config_db.json`, `constants.yml`, `ptp/*.conf`, `frr/`, `snmp.mib`, `manufacturer.json`, `OEM` |
| License | `/etc/sonic/lic/F03716BC349-20261126-license` (294 B) |
| SKU data | `/usr/share/sonic/device/arm64-asterfusion_cx204y_24gt_c-r0/CX204Y-24GT-M-S/{sai.profile,profile.ini,port_config.ini,platform.ini,buffers*,qos*}` |
| Containers | `syncd`, `swss`, `orchagent`, `fpm-frr`, `database`, `pmon`, `ptp`, `lldp`, `snmp`, `sflow`, `dhcp_relay`, `teamd`, `mstpd`, `bgp`, `macsec`, `telemetry`, `nat`, `router-advertiser`, … (20 images) |
| Data-plane netdevs | `Ethernet1..28` are `tun` devices; host-facing only |

---

## 9. Ubuntu 26.04 bring-up notes

1. **Boot path**: U-Boot always loads `EFI/SONiC-OS/grubaa64.efi` from eMMC p1.
   **Verified 2026-12-08: Ubuntu's GRUB 2.14 cannot be chain-loaded from this
   U-Boot** — both the official signed `grubaa64.efi` and a minimal image built
   from Ubuntu's 2.14 modules make `bootefi` take a `Synchronous Abort`
   (`ESR 0x96000007`, `FAR 0`) inside U-Boot before GRUB starts; U-Boot resets
   and the stock GRUB 2.04 boots normally. Details: `reports/grub214-test/`.
   Options: (a) install Ubuntu to p3 (or a new partition) and add a menuentry to the
   **stock GRUB 2.04** config on p1 (`/grub/grub.cfg`), which is proven to work;
   (b) bypass GRUB with U-Boot `booti`/`bootm` (both present in the U-Boot binary)
   using the Ubuntu `Image` + DTB + initramfs; or (c) upgrade U-Boot and retest.
   Whichever path is used, load `ac5x-204.dtb` and use `console=ttyS0,115200`.
   **Status 2026-12-10:** option (a) is implemented in `henrymao-zz/ubuntu-nos`
   (branch `feat-arm`): the installer ships the stock GRUB 2.04 loader, writes the
   menu to `EFI/SONiC-OS/grubaa64.efi` + `/grub/grub.cfg` on p1 with an ONIE entry,
   boots `cx204y-v3-DCA.dtb` (`ac5x-204.dtb` above is the factory DTB and is no longer
   used), labels p3 `SONiC-OS`, and restores `efi_image` after the install (§4.1).
2. **Kernel**: use `config-5.10.34-103` as the baseline. Ensure the AC5X/Marvell
   drivers are present: `pinctrl-ac5`, `gpio-mvebu`, `sdhci-xenon`, `spi-armada-3700`,
   `mtd/spi-nor`, `i2c-mv64xxx`, `i2c-mux-pca954x`, `optoe`, `lm75`, `at24`,
   `rtc-ds1307`, `mvneta`, `marvell-phy`, `usb ehci/chipidea`. `CONFIG_PINCTRL_AC5` is
   vendor-specific and must be carried (or the AC5 pinctrl driver backported).
3. **Switch/SAI**: run `syncd` in a container with the captured `libsai.so`,
   `/opt/marvell/firmware`, hwsku `sai.profile`/`profile.ini`, and `/dev/mvIntDrv`
   + `/dev/mvMbusDrv` (privileged container or explicit device nodes). Keep the
   Debian 9 runtime (glibc 2.24, libnl 3.5, **Python 2.7**) or ship the captured
   compat libs — `libsai.so` has `NEEDED libpython2.7.so.1.0`.
4. **Modules**: rebuild `mvcpss.ko` and `x204y-24gt.ko` against the Ubuntu kernel
   (matching vermagic). Sources are not on the device; obtain them from Asterfusion
   or keep the vendor 5.10.34 kernel with the Ubuntu userland.
   **Status 2026-12-14:** `asterfusion-cx204y-modules-7.0.0-1002-sonic` 1.0.2
   (`mvcpss` CPSS 4.3.13 from mrvl-prestera, plus `x204y-24gt` and `x204y-48gt`)
   is installed on the Ubuntu 26.04 / `7.0.0-1002-sonic` target; `mvcpss` and
   `x204y-24gt` load and bind as on AsterNOS. The ported `x204y-24gt` comes from the
   public 202311 source, so it lacks `fan_num`, `device_type` and `poe_percent`
   and prints `CPLD version is 21` instead of `21`.
   Details: `reports/cx204y-ubuntu-platform-drivers-verify.md`.
   **Status 2026-12-15:** with the device data from
   `canonical/sonic-buildimage` branch `feat/resolute-cx204y` (XPS
   `SAI/ASK-*.xml` profiles) the Marvell SAI creates the switch and 28 ports.
   The copper ports initially never linked (Ethernet1/Ethernet2 loopback down):
   the Marvell SAI leaves the 88E1780 at 1000M forced with auto-negotiation
   disabled, and switchdevd neither set `SAI_PORT_ATTR_AUTO_NEG_MODE` nor
   processed the tuntap link updates of the host interfaces, so admin up never
   reached the SAI. Both fixed in switchdevd `mrvl/prototype`; the loopback
   now links (p0r0 0x1140, ping over the cable OK). The device-data board profile of the
   branch matches the AsterNOS port mapping and needs no change.
   Details: `reports/cx204y-copper-ports-link-down.md`.
   **Status 2026-12-18:** the Marvell SAI pre-creates a bridge port for every
   port on the default 1Q bridge at switch init (and adds none to the default
   VLAN); switchdevd now discovers those in `loadDefaultVLANMembers` and removes
   them at port creation, so VLAN bridges program cleanly on Marvell. Verified
   with a TRex (Mellanox ConnectX-4 Lx, 2x25G, `--mlx5-so`) snake test through
   all 24 copper ports across 13 VLAN bridges and 12 loopback cables:
   ~27M packets per port per iteration, zero bridge drops.
   Details: `reports/cx204y-snake-test.md`.
5. **Platform scripts**: `asterProcess` and the sensors CLI are **Python 2**; install
   Python 2.7 (or containerize/port them) and keep the sysfs layout
   `6-0040/X204Y_24GT_*` (provided by `x204y-24gt.ko`).
6. **Licensing/config**: restore `/etc/sonic/lic/*`, `manufacturer.json`, `OEM`,
   `config_db.json` and `sai.profile` at the same paths.
7. **Not needed / unused**: `prestera` node, NAND controller, PCIe controller,
   `ac5-gpio` controller, `ac5-wd` watchdog and `cp2112_i2c` — none are bound on the
   stock system; the watchdog is not registered, so Ubuntu should not rely on it.
   Pin muxing is provided by `pinctrl-ac5`, and the platform I/O is driven over I2C by
   `x204y-24gt.ko`.

### Reproducing the build locally

Asterfusion publishes most of the pieces: `github.com/asterfusion/onie` has the
**GRUB 2.04 build** with the exact toolchain recorded on the switch
(crosstool-NG 1.24.0, gcc 8.3.0, glibc 2.29) and the `mk-grub-efi-image` recipe;
`github.com/asterfusion/asternos_patches` (branch `202311`) has the **exact device
config** (`device/asterfusion/arm64-asterfusion_cx204y_24gt_c-r0/`) and the
**platform driver sources** (`x204y-24gt.c`, `mvcpss_main.c`), plus the SONiC build
integration (`install.sh`, pinned sonic-buildimage commit `88617c77…`).
`asternos_binaries` publishes newer prebuilt kernel 5.10.218 and `mrvllibsai 1.13.3`.
The **exact switch image** (AsterNOS `V5.2R018P02`, Debian 9.13, kernel 5.10.34-103,
`mrvllibsai 1.6.3`, CPSS 4.3.12) and the exact ONIE installer
(`arm64-ac5x-24c62-r0`, built 2026-11-13) are **not** reproducible from public
sources; U-Boot/TF-A are binary-only. Details and module-set evidence:
`reports/reproducibility.md` and `reports/grub-provenance.md`.

---

## 10. Key files in the backup

| Topic | Path under `backup/` |
|---|---|
| Device trees (decompiled) | `kernel/dts/ac5x-204.dts`, `onie-4.19.67-ac5x.dts` |
| Kernel config / image | `kernel/config-5.10.34-103`, `kernel/vmlinuz-5.10.34-103`, `kernel/initrd.img-5.10.34-103` |
| Modules | `modules/lib_modules.tar.gz`, `modules/extra/{mvcpss.ko,x204y-24gt.ko}` |
| SPI flash / U-Boot env | `firmware/spi_mtd0.bin.gz`, `firmware/uboot_env*.txt`, `firmware/uboot_env.bin` |
| eMMC images | `firmware/emmc_p1_efi.img.gz`, `firmware/emmc_p2_onie.img.gz`, GPT head/backup |
| SAI/SDK | `sai-sdk/sdk_libsai_extracts.tar.gz`, `sai-sdk/sai_runtime_deps.tar.gz`, `sai-sdk/syncd_init_common.sh` |
| Platform | `platform/platform_files.tar.gz`, `platform/sku_config/device_tree/CX204Y-24GT-M-S/` |
| Config / license | `config/etc_sonic.tar.gz`, `config/etc_full.tar.gz`, `config/running_config_all.txt` |
| Hardware evidence | `hardware/dmesg_postboot.txt`, `hardware/i2c_device_names.txt`, `hardware/x204y_sysfs_values.txt`, `hardware/syseeprom_leds.txt` |
| Serial / boot log | `serial/uboot_session_clean.txt`, `serial/uboot_grub_kernel_boot_clean.txt` |
