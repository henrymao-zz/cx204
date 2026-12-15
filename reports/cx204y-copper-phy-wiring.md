# CX204Y-24GT-M-S — copper port PHY wiring (Marvell 88E1780 on the AC5X)

Collected 2026-12-15 on the testbed `admin@172.17.1.122` (serial `F03716BC349`).
Sources: the AsterNOS SAI 1.6.3 from the backup running on the board
(`reports/cx204y-copper-ports-link-down/asternos-sai-on-ubuntu.log`) and the
XPS board profile of `canonical/sonic-buildimage` branch
`feat/resolute-cx204y`.

> **Correction (2026-12-15, later the same day):** an earlier version of this
> document claimed the branch profile had PHY groups 1 and 2 swapped and
> shipped a patch script. That was a misreading of the AsterNOS log and is
> withdrawn; see §3. The branch profile is correct and must stay as it is.

## 1. Topology

The 24 copper ports (Ethernet1–24, CPSS ports 0/0–0/23, lanes 0–23) are served
by three Marvell Alaska 88E1780 octal 10/100/1000BASE-T PHYs, each addressed on
one of the AC5X's two SMI (MDIO) interfaces:

| PHY | CPSS ports | Linux names | SMI interface | MDIO addresses |
|---|---|---|---|---|
| 0 | 0/0–0/7 | Ethernet1–8 | 0 | 8–15 (0x08–0x0f) |
| 1 | 0/8–0/15 | Ethernet9–16 | **1** | 8–15 (0x08–0x0f) |
| 2 | 0/16–0/23 | Ethernet17–24 | **0** | 16–23 (0x10–0x17) |

Host interface mode on every copper port: `USX_OUSGMII` at 1G (CPSS
`CPSS_PORT_INTERFACE_MODE_USX_OUSGMII_E`, enum value 53 in CPSS 4.3.12);
MAC-side `Autoneg No` is normal for OUSGMII — the copper autonegotiation is done
by the PHY.

## 2. Per-port mapping (branch profile = AsterNOS)

`ASK-Board-ac5x-cx204y-24x1G-4x25G.xml` from `feat/resolute-cx204y`, identical
to what the AsterNOS SAI programs on this board (its `Port Init:` lines, §3):

| CPSS port | Linux name | phyType | phyNumber | phyAddr | smiItf |
|---|---|---|---|---|---|
| 0/0–0/7 | Ethernet1–8 | alaska-88E1780 | 0 | 8–15 | 0 |
| 0/8–0/15 | Ethernet9–16 | alaska-88E1780 | 1 | 8–15 | **1** |
| 0/16–0/23 | Ethernet17–24 | alaska-88E1780 | 2 | 16–23 | **0** |

The 25G ports 48–51 (Ethernet25–28) have no PHY (`phyType NA`). Marvell's own
AC5X-RD board profile (same SoC, same PHY) puts all of its 88E1780s on SMI
interface 1 at addresses 0–31, which does not match this board: with the RD
wiring MPD fails its init on ports 0/1.

## 3. Evidence — and how the AsterNOS log must be read

The AsterNOS SAI's CPSS init on this board prints two different kinds of lines.

**(a) The MDIO blind scan** — an index, *not* a port number:

```
0)hostDevNum=0,portGroupId=0,phyAddr=0x8, smiInterface=0,phyType=0x2d
...
8)hostDevNum=0,portGroupId=0,phyAddr=0x10,smiInterface=0,phyType=0x2d
...
16)hostDevNum=0,portGroupId=0,phyAddr=0x8, smiInterface=1,phyType=0x2d
```

The vendor library (`cpssHalInit_gtAppDemoPhyMpdInit`, confirmed in the
AsterNOS `libsai.so`) first scans `for smiInterface in 0..1 / for phyAddr in
0..31`, and prints one line per PHY that answers with an 88E1780 ID
(vendorId 0x141, phyId 0x2d) using an incrementing counter. Since SMI 0 is
scanned before SMI 1, the three PHYs on the board appear as indices 0–7
(SMI 0, 0x08–0x0f), 8–15 (SMI 0, 0x10–0x17) and 16–23 (SMI 1, 0x08–0x0f).
This is valuable in itself — it is a direct proof of which PHYs the 24GT board
carries — but the index says nothing about which ports they serve.

**(b) The port mapping** — printed after the scan, when the ports are
initialised from the static table for `hwId=alleyCat5x` (devType 5):

```
Port Init: portNum=0  Speed=2 IF=53 IsPhy=1 PhyAddr=8  smiIf=0 xsmiif=0
Port Init: portNum=8  Speed=2 IF=53 IsPhy=1 PhyAddr=8  smiIf=1 xsmiif=0
Port Init: portNum=16 Speed=2 IF=53 IsPhy=1 PhyAddr=16 smiIf=0 xsmiif=0
Port Init: portNum=23 Speed=2 IF=53 IsPhy=1 PhyAddr=23 smiIf=0 xsmiif=0
```

This is the mapping that matters, and it is exactly the branch profile's:
ports 8–15 → SMI 1 addresses 8–15, ports 16–23 → SMI 0 addresses 16–23. The
disassembly of the same library confirms it
(`cpssHalInit_gtAppDemoPhyStaticPhyInfoGet` → `cpssHalInit_portToPhyArrayAc5x_1780`;
an unused `cpssHalInit_portToPhyArrayAc5x_24gt_1780` table with everything on
SMI 1 at 0x00–0x17 does not match the hardware and is not selected by the
factory `sai.profile`).

With the branch profile, the new SAI (1.18.1-11) loads the same database:

```
SMI Phy Number 0, Addr 0x8,  Port 0,  Type 15
SMI Phy Number 1, Addr 0x8,  Port 8,  Type 15
SMI Phy Number 2, Addr 0x10, Port 16, Type 15
```

and MPD finishes without errors. Swapping PHY 1 and 2 in the profile (as the
withdrawn "fix" did) is not detected by MPD — both groups reference PHYs that
exist on the board — but it makes the SerDes lanes of ports 8–15 drive the
PHYs of ports 16–23 and vice versa, so Ethernet9–24 would be controlled through
the wrong PHY.

## 4. Related facts confirmed on the 24GT

- The clock-cascade register write from the profile works on the 24GT: `p28r0
  = 0x0380` on every PHY group.
- The host-side OUSGMII of the 88E1780 is healthy: `p30r5 = 0x41a1` on every
  PHY group (MPD debug read, `shell-execute mpd_prvMpdMdioDebugCl22ReadRegister
  0 <cpssPort+1> <page> <reg>`).

## 5. Status

- Branch `feat/resolute-cx204y` and the PPA `device-data` package: unchanged,
  correct.
- Testbed: the board profile and its `.md5` are the branch originals again
  (sha256 `08d36e3c…`, sidecar `4d82681b…`); the withdrawn patch script was
  removed from the report directories.
