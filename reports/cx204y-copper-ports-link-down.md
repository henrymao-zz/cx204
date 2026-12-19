# CX204Y-24GT-M-S on Ubuntu 26.04 — copper ports (Ethernet1/Ethernet2 loopback) never link

Investigated 2026-12-15 on the testbed `admin@172.17.1.122` (Ubuntu 26.04.1,
kernel `7.0.0-1002-sonic`, `asterfusion-ac5x-modules-7.0.0-1002-sonic` 1.0.2, `mrvllibsai`
1.18.1-11 / CPSS 4.5.11 "P8.0.1", device data from
`canonical/sonic-buildimage` branch `feat/resolute-cx204y`, switchdevd branch
`mrvl/prototype`).

## 1. Symptom

Ethernet1 and Ethernet2 (the two first 1G copper ports, CPSS ports 0/0 and
0/1) are connected to each other with a loopback cable. Both stay down:

```
$ ip -br link show Ethernet1
Ethernet1   DORMANT   60:eb:5a:01:92:d3 <NO-CARRIER,BROADCAST,MULTICAST,UP,LOWER_UP>
```

`ethtool` reports "Link detected: yes" / 10 Gb/s only because the netdev is the
Marvell SAI host-interfaces tap; the ASIC port itself has no link. The same is
true for all 24 copper ports; the loopback cable is not the cause.

## 2. What the Marvell diag shell shows

Commands via `mrvlcmd` (CPSS commander shell, TCP 127.0.0.1:12345, needs switchdevd running):

| Check (ports 0 and 1) | Result |
|---|---|
| `show interfaces status all` | `USX_OUSGMII Down 1G Full … Autoneg No … Mac-Link-Down` |
| `cpss-api call cpssDxChPortEnableGet devNum 0 portNum N` | `state=true` — admin up reaches the ASIC |
| `cpssDxChPortSpeedGet` / `cpssDxChPortInterfaceModeGet` | `CPSS_PORT_SPEED_1000_E` / `CPSS_PORT_INTERFACE_MODE_USX_OUSGMII_E` |
| `cpssDxChPortLinkStatusGet` | `isLinkUp=false` |
| `cpssDxChPortManagerStatusGet` | `portState=CPSS_PORT_MANAGER_STATE_MAC_LINK_DOWN_E`, `failure=NONE` |
| `cpssDxChPortSerdesSignalDetectGet` | `signalState=true` — the PHY's host SERDES is transmitting, but the MAC cannot decode it |
| switchdevd init log | `MPD PHY initialize is finished for dev 0` (no error), then `CPSS_PP_PORT_PCS_ALIGN_LOCK_LOST_E` for all 24 copper ports |

So the 88E1780 PHYs are configured over MDIO, the MAC↔PHY host link
(USX_OUSGMII at 1G) never achieves PCS alignment, and the port manager parks
in MAC-link-down before the copper side is even evaluated.

Not usable on AC5X for further PHY-level debugging: `cpssDxChPhyPortSmiRegisterRead`
(`GT_NOT_INITIALIZED`), `cpssDxChPhyPortAddrGet` / `SmiInterfaceGet`
(`GT_NOT_SUPPORTED` / 65535), debug-mode `phy register read` ("Error reading
from device 0"), `mdio c122/c145` (Lua nil), `cpssDxChPortMacPcsStatusGet`
(`GT_NOT_INITIALIZED` for every port).

## 3. Profile experiments (signature = `md5(hex(md5(xml)) . "PresteraSaiMd5Secret")`)

| Change to the XPS profiles | Result |
|---|---|
| Marvell AC5X-RD PHY wiring in `ASK-Board` (SMI interface 1, addresses 0–23) | MPD init Fatal on ports 0/1 (`prvMpdPortListInitSequence`, `mpd_prvMpdDriverInitHw`) → `cpssHalPhyMpdInit failed`, switch creation aborted. The branch wiring (SMI 0, addresses 8–15 / 8–15 / 16–23, `alaska-88E1780`) is the one the PHYs answer on. |
| `ASK-L1`: host SERDES `AVAGO` instead of `COMPHY_C28G`, `phySysSideSerdes` removed | unchanged: `PCS_ALIGN_LOCK_LOST` on all copper ports |
| `ASK-L1`: `1000MR1` = SGMII/1G instead of USX_OUSGMII/1G | the SAI rejects the profile (`Failed to create switch retval=-1`); would need a consistent change in the SAI XML as well — not pursued |

Other checks that are *not* the cause: CPLD `RST_CTL` reset bits (0x1 on
AsterNOS and Ubuntu alike; the AsterNOS copy of the unit had Ethernet1/2
link-up with the same values), in-band autoneg setting (CPSS shows the
MAC-side `Autoneg No`, which is normal for OUSGMII; the copper autoneg is done
by the PHY), port admin state and speed.

## 4. Root cause (confirmed 2026-12-15 on the testbed)

The AC5X↔88E1780 USX_OUSGMII host link was never broken: `MAC_LINK_DOWN` is the
normal state of a healthy copper port without a link partner, and the
init-time `PCS_ALIGN_LOCK_LOST` is the port-manager CREATE event. The copper
ports were down for two reasons, both on the switchdevd side, plus the way the
Marvell SAI initialises copper ports:

1. **The Marvell SAI leaves copper ports with auto-negotiation disabled.**
   `cpssHalInitializePort` runs `cpssHalMpdAutoNeg(enable=0)`, forces 1000M full
   duplex and powers the PHY down; `cpssHalMacMgrPortEnable` only clears the
   power-down bit. SONiC re-enables auto-negotiation through
   `SAI_PORT_ATTR_AUTO_NEG_MODE` (portsorch, from `port_config.ini`), switchdevd
   never did. Read over the MPD debug interface (`shell-execute
   mpd_prvMpdMdioDebugCl22ReadRegister 0 <cpssPort+1> <page> <reg>`):
   `p0r0 = 0x0940` (1000M forced, AN_EN=0, power down), `p0r1 = 0x7949`
   (no link), while `p28r0 = 0x0380` (clock cascade) and `p30r5 = 0x41a1`
   (host-side OUSGMII) were healthy on all four PHY groups. Two ports in
   that state cannot link over a loopback cable: 1000BASE-T needs
   auto-negotiation to pick the master/slave clock roles.
2. **switchdevd ignored every link update of the Marvell host interfaces.**
   The SAI creates `Ethernet1..28` as tuntap devices, and `netlinksync` only
   dispatched link type `device`, so `ip link set EthernetN up` was logged as
   "LinkUpdate unsupported" and the admin state never reached the SAI.

Fix (switchdevd `mrvl/prototype`, commits `6cdb013`, `110dd55`): dispatch
tuntap links to the physical-port handler; parse the `speed`/`autoneg` columns of
`port_config.ini` (auto-negotiation defaults to on for ≤1G ports) and set
`SAI_PORT_ATTR_AUTO_NEG_MODE=true` before the admin-state update of such ports
(faster ports keep the SAI default, as Clause 73 autoneg on 25G breaks 10G
optics). Verified on the testbed: `p0r0` becomes `0x1140` (1G, AN on),
`p0r1 = 0x7969` (link up, AN complete), CPSS reports `Link-Up`, Ethernet1/2 show
carrier and a 10.255.255.1/30 ↔ 10.255.255.2/30 ping over the loopback succeeds
(4/4, 0.13 ms). Admin down powers the PHY down again (`p0r0 = 0x1940`).

Device data: the `feat/resolute-cx204y` board profile is correct. The earlier
claim in this report that its PHY groups were swapped against AsterNOS was a
misreading of the AsterNOS MDIO scan lines (discovery indices, not port
numbers); the vendor's own `Port Init:` lines map ports 8–15 to SMI 1 addresses
8–15 and ports 16–23 to SMI 0 addresses 16–23, exactly as in the branch. See
`cx204y-copper-phy-wiring.md`. The testbed profile was restored to the branch
original. The AsterNOS SAI run on Ubuntu (§6) failed for the same reason 1 plus
its PTP dependency; it was not evidence of a host-link problem.

## 5. Side issue fixed during the investigation: platform drivers after reboot

Nothing on Ubuntu loaded `mvcpss`/`optoe`/`x204y-24gt` at boot, so switchdevd
segfaulted right after a reboot (`ERROR : in [mmap failed]` ×3 in CPSS).
ubuntu-nos `feat-arm` (`onie-build/runtime/asterfusion-platform.{service,-init.sh}`,
commits `67b494b`, `d5dbcef`) now ships a oneshot unit that waits for the I2C
muxes, loads `mvcpss`, instantiates the SFP EEPROMs on mux 1-0076 channels 0–3
and loads `x204y-24gt` last; `firstboot.sh` enables it. Verified on the testbed:
after a reboot the unit finishes at ~33 s with `/dev/mvIntDrv`, `/dev/mvMbusDrv`,
CPLD `6-0040` and the SFP EEPROMs present, and switchdevd starts without mmap
errors (28 ports). Loading `x204y-24gt` before I2C bus 6 exists oopses the
driver (`i2c_get_adapter(6)` is not checked for NULL) and leaves the module
stuck until the next reboot — the unit now waits for the bus.

## 6. Cross-check with AsterNOS (2026-12-15, PHY wiring evidence)

The AsterNOS SAI from the backup (`mrvllibsai` 1.6.3 / CPSS 4.3.12,
`backup/sai-sdk/sdk_libsai_extracts.tar.gz`) was run on the Ubuntu testbed with
its own hwsku (`hwId=alleyCat5x`, `profile.ini`, `platform.ini`) and the
Python 2.7/libnl runtime from `sai_runtime_deps.tar.gz`, using the same kernel
and the same `mvcpss` module (test program `saitest_old.c`, dlopen + CPSS APIs).

Findings:

1. **Real PHY wiring of this board** (CPSS init log, legacy board tables):
   three 88E1780s — SMI0 addresses 8–15, SMI0 addresses 16–23 and SMI1
   addresses 8–15 (`phyType 0x2d`) — and the `Port Init:` lines map ports
   0–7 → SMI0 8–15, ports 8–15 → SMI1 8–15, ports 16–23 → SMI0 16–23, with
   speed 1000 and interface mode 53 =
   `CPSS_PORT_INTERFACE_MODE_USX_OUSGMII_E` (decoded from the library's enum
   table). This is exactly the branch's `ASK-Board-ac5x-cx204y-24x1G-4x25G.xml`.
   (The scan lines `0)..23)` are discovery indices ordered SMI0-then-SMI1, not
   port numbers; an earlier version of this report read them as ports and
   wrongly derived a "swapped" wiring. That reading has been retracted and the
   testbed profile restored — see `cx204y-copper-phy-wiring.md`.)
2. **The AsterNOS SAI on Ubuntu shows the same failure**: after its init,
   `cpssDxChPortEnableGet`=1, speed 1000, ifMode USX_OUSGMII, PHY addresses as
   above, yet `cpssDxChPortLinkStatusGet` stays 0 for ports 0/1 while the MAC
   SERDES signal detect is 1 — identical to the new SAI. (Its
   `sai_create_switch` fails separately in `xpSaiPtpInit` (#331), an AsterNOS
   PTP dependency that Ubuntu cannot satisfy; irrelevant for the link.)
3. The AsterNOS SAI on Ubuntu behaved the same way because my test program
   enabled the ports through CPSS only (`cpssDxChPortEnableSet`), which — like
   switchdevd before the fix — never re-enabled copper auto-negotiation. The
   earlier conclusion that the host link itself was broken (drawn from
   `MAC_LINK_DOWN`, `PCS_ALIGN_LOCK_LOST` and signal detect) was wrong; see §4.

## 7. Remaining items

1. The device-data branch needs no change: its board profile matches the
   AsterNOS port mapping (see `cx204y-copper-phy-wiring.md`).
2. `cmd/switchdevd/main.go` still sets the Broadcom SAI vendor on Marvell
   (`VendorMarvell` exists); it only affects CoPP trap priority today.
3. Keep the platform-init unit in sync between ubuntu-nos `feat-arm` and the
   testbed.

## 8. Next steps

Verify the remaining copper ports (3–24) with the fixed switchdevd, ideally with
loopback cables on Ethernet9/10 (PHY 1) and Ethernet17/18 (PHY 2); the SFP28
ports are covered by `cx204y-sfp28-uplinks-bond-members.md`.
