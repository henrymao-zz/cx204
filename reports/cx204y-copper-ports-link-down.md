# CX204Y-24GT-M-S on Ubuntu 26.04 — copper ports (Ethernet1/Ethernet2 loopback) never link

Investigated 2026-12-15 on the testbed `admin@172.17.1.122` (Ubuntu 26.04.1,
kernel `7.0.0-1002-sonic`, `asterfusion-cx204y-modules` 1.0.2, `mrvllibsai`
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

## 4. Assessment

The copper PHY data path (AC5X MAC → USX_OUSGMII → 88E1780) does not come up
with the `feat/resolute-cx204y` XPS profiles: the MAC sees signal but cannot
align on it, on every copper port, independent of the cable. AsterNOS (SAI
1.6.3 with Marvell's legacy `alleyCat5x` board tables) brings the same hardware
up, so the host-interface parameters for this board (OUSGMII vs SGMII, SERDES
type, lane polarity/swap, reference clock) exist in a working form somewhere
in Asterfusion's/Marvell's configuration and need to be carried into the
CX204Y `ASK-L1` / `ASK-Board` profiles, or validated by Marvell.

Related gap on the switchdevd side (not the cause here, but relevant): the
daemon does not program port speed/autoneg from `port_config.ini`, so the
ports run with the profile defaults (1G, autoneg off).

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

## 6. Next steps

1. Obtain the 88E1780 host-interface settings for the CX204Y-24GT board from
   Asterfusion (AsterNOS SAI board configuration) or Marvell, and apply them to
   `ASK-L1-AC5X-CX204Y-24x1G-4x25G.xml` / `ASK-Board-ac5x-cx204y-24x1G-4x25G.xml`
   (regenerate the `.md5` sidecars with the formula above); verify with
   `show interfaces status all` (no `PCS_ALIGN_LOCK_LOST`) and a link on the loopback.
2. Add speed/autoneg programming from `port_config.ini` to switchdevd.
3. Keep the platform-init unit in sync between ubuntu-nos `feat-arm` and the testbed.
