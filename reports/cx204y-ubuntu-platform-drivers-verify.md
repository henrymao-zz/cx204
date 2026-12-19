# CX204Y on Ubuntu 26.04 — `asterfusion-ac5x-modules-7.0.0-1002-sonic` install and platform driver verification

Executed 2026-12-14 against the target switch `admin@172.17.1.122` and compared with the
AsterNOS backup taken from the same unit on 2026-12-08 (serial `F03716BC349`; paths below
are relative to the backup root `backup/`).

---

## 1. Target and package

| Item | Value |
|---|---|
| Target | `ubuntu` (172.17.1.122), Ubuntu 26.04.1 LTS (resolute), kernel `7.0.0-1002-sonic` #2+cx204y1 (`7.0.0-1002.2+cx204y1`), aarch64 |
| Package | `asterfusion-ac5x-modules-7.0.0-1002-sonic` **1.0.2** (local file `/tmp/opencode/cx204y-debs/…_1.0.2_arm64.deb`, md5 `3dcbcd9337e0baf59f35dacc824c916a` — identical to the PPA build in `ppa-arm64-Packages.gz`, `tor-networking-team/nos`) |
| Install | `sudo apt-get install /tmp/asterfusion-ac5x-modules-7.0.0-1002-sonic_1.0.2_arm64.deb` → `Status: install ok installed`; dep ran in postinst |
| Files | `/usr/lib/modules/7.0.0-1002-sonic/extra/{mvcpss.ko,x204y-24gt.ko,x204y-48gt.ko}` (md5 verified against the deb); listed in `modules.dep`; `modprobe -n -v` resolves them |
| Signing | `CONFIG_MODULE_SIG_FORCE` off → the unsigned modules load, kernel tainted `O` + `E` |

Pre-install state: no `extra/` module dir, no `/dev/mv*`, I2C had only the muxes (`0-0075`,
`1-0076`), RTC (`0-0068`) and system EEPROM (`7-0050`); nothing in Ubuntu loads the platform
drivers at boot.

---

## 2. Driver bring-up (AsterNOS `asterProcess/main.py` sequence replicated by hand)

| Step | Ubuntu 7.0.0-1002-sonic result |
|---|---|
| `modprobe mvcpss` | OK — `Function PCI loaded`, `mvMbusDrv: Device created, major 234, minor 1`, `Function MBUS loaded`, `mvIntDrv: Device created, major 511, minor 1`, `Function INT loaded`; `/dev/mvIntDrv` + `/dev/mvMbusDrv` (0600 root:root); params `en_func_pci=en_func_int=en_func_mbus=1` |
| `modprobe optoe` + `echo optoe2 0x50 > …/i2c-1/1-0076/channel-{0..3}/new_device` | OK — `10..13-0050` `optoe2` 33152-byte EEPROMs (+ `dummy` 0x51) |
| `modprobe x204y-24gt` | OK — `x204y_24gt 6-0040: chip found`, `hwmon1: 'x204y_24gt'` (same deprecated `hwmon_device_register()` warning as AsterNOS), six `X204Y_24GT_*` sysfs groups |
| RSMU detect (`i2cdetect -y -r 8` equivalent) | **no device at 0x58 on i2c-8** (ENXIO). AsterNOS's own capture also shows no 0x58 on bus 8 and no `8-0058`, so `check_i2cdetect_rsmu()` skipped it there too. A forced `new_device` probe NACKed on every transfer (firmware `idtcm.bin` also missing) and was removed again. |

After bring-up the I2C device list is identical to AsterNOS `hardware/i2c_device_names.txt`:
`0-0068 0-0075 1-0076 10..13-0050/0051 6-0040 7-0050`.

---

## 3. `mvcpss` — factory (AsterNOS) vs PPA build

| Field | AsterNOS factory (`backup/modules/extra/mvcpss.ko`) | Ubuntu package |
|---|---|---|
| Size | 1 157 984 B | 1 318 312 B |
| `version` | `CPSS_4.3.12_030` | `CPSS_4.3.13_016` (Marvell-switching/mrvl-prestera `5607a8b`) |
| srcversion tag | `pt-gen-jenk@vvenus180:/local/store/cpss_regression/cpss_4.3.12_NIGHT_RUN/cpss` | `pnaregundi@cpss-pnaregundi:/local/store/xps_wb/sai_cpss/cpss` |
| srcversion | `E60B1FFA649BDA4ABEFE0B0` | `B8549B84197A570185A2BF2` |
| vermagic | `5.10.34-103 SMP preempt mod_unload aarch64` | `7.0.0-1002-sonic SMP preempt mod_unload modversions aarch64` |
| license / author / description | Dual BSD/GPL, Yuval Shaia, "Marvell's CPSS kernel module" | identical |
| depends | none | none |
| parms | `en_func_pci`, `en_func_int`, `en_func_mbus` (uint) | identical, default 1 |
| Functions (`aarch64-linux-gnu-nm`) | 31 | 31 — 30 in common (`mvcpss_init/exit`, `mvpci_*`, `mvpcidrv_probe/remove`, `mvIntDrv_{open,read,write,release}`, `mvintdrv_*`, `mvMbusDrv_{open,read,llseek,mmap,release}`, `mvmbusdrv_*`, `mvGetDeviceId`, `mvGetResourceInfo`, `mvGetSip6ResourceInfo`, `mvPresteraBh`, `prestera_tl_ISR`, `free_interrupt_slot`, `mvchrdev_devnode`, `init_module/cleanup_module`) |
| Only in… | `mvGetMbusInterrupt` | `find_interrupt_slot`, data `msi_used` |
| Data objects | `mvIntDrv_fops`, `mvMbusDrv_fops`, `mvIntDrv_slots`, `mvMbusResource{,Ac5,Ac5x,Iml}`, `target_map`, `mvpcidrv_pci_driver`, `chrdrv_ctx`, `en_func_*` | identical set |
| Probe messages | `Function PCI/MBUS/INT loaded`, `Device created, major 237/236` | identical text; majors 234/511 (dynamically allocated) |

Char-device interface (same two nodes, same fops) is unchanged, so `libsai` → CPSS access
works the same way. The SDK level is newer (CPSS 4.3.13 vs 4.3.12): pair it with a matching
`mrvllibsai` (the AsterNOS image ships `mrvllibsai 1.6.3` built for 4.3.12; `mrvllibsai_1.18.1-11_arm64.deb`
is in the home dir but is not installed on the target yet).

---

## 4. `x204y-24gt` — sysfs ABI and values

Attribute groups are created in the same order with the same paths under
`/sys/bus/i2c/devices/6-0040/`. **The port is based on the public `asternos_patches 202311 105a124`
source, which is older than the driver AsterNOS V5.2R018P02 actually ships**:

| Attribute | AsterNOS factory driver | Ubuntu port |
|---|---|---|
| `X204Y_24GT_FAN/fan_num` | present (`2`) | **missing** |
| `X204Y_24GT_SYS/device_type` | present (read/write, `0`) | **missing** |
| `X204Y_24GT_SYS/poe_percent` | present (read/write, `0`) | **missing** |
| `X204Y_24GT_SYS/cpld_version` | `21` | `CPLD version is 21` (text added) |
| `X204Y_24GT_SYS/board_version` | `11` | `Board version is 11` (text added) |
| all other 30 attributes (`fan1..3_*`, `fan_mode`, `fan_speed`, `led_*`, `hw_reset`, `pca9548_rst_ctl`, `phy1..6_rst_ctl`, `SFP_*`, `adc_status`, `eeprom_wp_ctrl`, `over_temp_ctrl`, `wdt_ctrl`, `ac5x_lm75`) | — | identical names and output format |

Factory binary strings contain `fan_num_get`, `device_type_get/set`, `poe_percent_get/set`,
`FAN_NUM`, `DEVICE_TYPE`, `POE_PERCENT`, `POE_CTL`, `POE_STAT` — none exist in the port.

Values read on the same unit:

| Attribute | AsterNOS (2026-12-08) | Ubuntu (2026-12-14) | Note |
|---|---|---|---|
| `cpld_version` / `board_version` | 0x21 / 0x11 | 0x21 / 0x11 | match |
| `adc_status` | all 8 rails normal | all 8 rails normal | match |
| `eeprom_wp_ctrl`, `over_temp_ctrl`, `wdt_ctrl` | 0x0, 0x0, 0x0 | 0x0, 0x0, 0x0 | match |
| `hw_reset`, `pca9548_rst_ctl`, `phy1..6_rst_ctl` | not set / 0x1 ×7 | not set / 0x1 ×7 | match |
| `SFP_present` / `SFP_rx_loss` / `SFP_tx_fault` / `SFP_tx_stat` / `SFP_tx_ctrl_49..52` | 25/26 present & signal OK, 27/28 absent; TX enabled, tx_disable 0x0 | identical | match |
| `fan_mode` / `fan_speed` | 0 / level 4 | 0 / level 4 | match |
| `fan1/2_outlet_rpm` | 59 / 58 (3540 / 3480 RPM) | 40 / 40 (2400 RPM) | dynamic: CPLD auto fan control, LM75 reads 30.5 °C now vs 34 °C then |
| `ac5x_lm75` | 68 → 34 °C | 61 → 30.5 °C | dynamic |
| `led_sys` | `green` | `green and blink` | AsterNOS `device.py` writes `led_sys=1` after init; Ubuntu has no platform init yet |

Consequences of the three missing attributes and the text prefix on AsterNOS user-space code
(`asterfusion_x204y_24gt_sensors.py`, `asterProcess/device.py`):
`fan_num` read returns `ERR` → the CLI falls back to 3 fans; `cpld version 0x{…}` prints
`0xCPLD version is 21`; `device.py` cannot write `device_type`, so the PoE/PSU-type logic is lost.
`platform-init` scripts or `switchdevd` platform code written against AsterNOS must be adjusted,
or the port rebased onto the newer Asterfusion driver revision.

---

## 5. Other observations

- **DT mismatch**: `cx204y-v3-DCA.dtb` reports `model = "Asterfusion CX204Y-48GT-M"`,
  `compatible = "asterfusion,cx204y-48gt"` on a `CX204Y-24GT-M-S` unit (syseeprom TLV is
  unchanged, serial `F03716BC349`). The driver to load must be selected from the syseeprom
  product name, not from the DT model.
- `x204y-48gt.ko` was load-tested too (`hwmon1: 'x204y_48gt'`, `X204Y_48GT_*` groups, same
  6-0040 CPLD) and then removed; it is not applicable to this 24GT hardware.
- SFP EEPROMs `10-0050`/`11-0050` are byte-identical to the AsterNOS dump (OEM `eSFP-10G-SR`,
  SN `022610210572` / `022610210567`); `12`/`13` have no module.
- `sensors` shows only the PHY temperature in both OSes (the driver's hwmon device has no
  attributes; values live in the i2c device sysfs groups).
- Nothing loads the drivers at boot on Ubuntu. Needed order: `mvcpss` → `optoe` +
  `optoe2 0x50` on `i2c-1/1-0076/channel-{0..3}` → `x204y-24gt` (the driver creates the
  `6-0040` client itself via `i2c_get_adapter(6)`, so mux `0-0075` must already be bound).
- Device nodes are `0600 root:root`; a containerised `syncd`/`switchdevd` needs root/privileged
  access to `/dev/mvIntDrv` and `/dev/mvMbusDrv`.

## 6. State left on the switch

Installed package 1.0.2; loaded `mvcpss`, `x204y-24gt`, `optoe` (plus optoe2 clients on
channels 0–3). The RSMU test client and the `rsmu_i2c`/`rsmu_core`/`ptp_clockmatrix` modules
were removed again. No writes were made to the CPLD, EEPROM, flash or boot configuration.

## 7. Raw captures

`reports/ubuntu-modules-verify/`: `before_install.txt`, `recon2.txt` (boot/DT/kernel config),
`after_install_pkg.txt`, `load_drivers.txt` (dmesg + sysfs values per step),
`runtime_id_rsmu.txt` (syseeprom/SFP EEPROM/RSMU probe), `rsmu.txt`, `cleanup_48gt.txt`,
`after_load_full.txt`, `mvcpss_{factory,ppa}_syms.txt`, `mvcpss_{factory,ppa}_functions.txt`.
