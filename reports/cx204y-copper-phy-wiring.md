# CX204Y-24GT-M-S — copper port PHY wiring (Marvell 88E1780 on the AC5X)

Collected 2026-12-15 on the testbed `admin@172.17.1.122` (serial `F03716BC349`).
Sources: the AsterNOS SAI 1.6.3 from the backup running on the board
(`reports/cx204y-copper-ports-link-down/asternos-sai-on-ubuntu.log`) and the
XPS board profile of `canonical/sonic-buildimage` branch
`feat/resolute-cx204y`.

## 1. Topology

The 24 copper ports (Ethernet1–24, CPSS ports 0/0–0/23, lanes 0–23) are served
by three Marvell Alaska 88E1780 octal 10/100/1000BASE-T PHYs. Each PHY is
addressed on one of the AC5X's two SMI (MDIO) interfaces; the port-to-PHY
group, MDIO address and interface are what the XPS `ASK-Board` profile and the
legacy CPSS board tables describe.

| PHY | Ports | Linux names | CPSS ports | AsterNOS: SMI / addresses |
|---|---|---|---|---|
| 0 | 0–7 | Ethernet1–8 | 0/0–0/7 | SMI 0 / 8–15 |
| 1 | 8–15 | Ethernet9–16 | 0/8–0/15 | SMI 0 / 16–23 |
| 2 | 16–23 | Ethernet17–24 | 0/16–0/23 | SMI 1 / 8–15 |

Host interface mode on every copper port: `USX_OUSGMII` at 1G (CPSS
`CPSS_PORT_INTERFACE_MODE_USX_OUSGMII_E`, enum value 53 in CPSS 4.3.12);
MAC-side `Autoneg No` is normal for OUSGMII — the copper autonegotiation is done
by the PHY.

## 2. Per-port mapping: AsterNOS vs. the branch profile

`AsterNOS` is what the factory SAI programs on this board (legacy board tables,
`hwId=alleyCat5x`); `branch` is `ASK-Board-ac5x-cx204y-24x1G-4x25G.xml` from
`feat/resolute-cx204y`.

| CPSS port | Linux name | phyType | AsterNOS: phyNum / phyAddr / smiItf | branch: phyNum / phyAddr / smiItf | |
|---|---|---|---|---|---|
| 0/0 | Ethernet1 | alaska-88E1780 | 0 / 8 / 0 | 0 / 8 / 0 | same |
| 0/1 | Ethernet2 | alaska-88E1780 | 0 / 9 / 0 | 0 / 9 / 0 | same |
| 0/2 | Ethernet3 | alaska-88E1780 | 0 / 10 / 0 | 0 / 10 / 0 | same |
| 0/3 | Ethernet4 | alaska-88E1780 | 0 / 11 / 0 | 0 / 11 / 0 | same |
| 0/4 | Ethernet5 | alaska-88E1780 | 0 / 12 / 0 | 0 / 12 / 0 | same |
| 0/5 | Ethernet6 | alaska-88E1780 | 0 / 13 / 0 | 0 / 13 / 0 | same |
| 0/6 | Ethernet7 | alaska-88E1780 | 0 / 14 / 0 | 0 / 14 / 0 | same |
| 0/7 | Ethernet8 | alaska-88E1780 | 0 / 15 / 0 | 0 / 15 / 0 | same |
| 0/8 | Ethernet9 | alaska-88E1780 | 1 / 16 / 0 | 1 / **8 / 1** | differs |
| 0/9 | Ethernet10 | alaska-88E1780 | 1 / 17 / 0 | 1 / **9 / 1** | differs |
| 0/10 | Ethernet11 | alaska-88E1780 | 1 / 18 / 0 | 1 / **10 / 1** | differs |
| 0/11 | Ethernet12 | alaska-88E1780 | 1 / 19 / 0 | 1 / **11 / 1** | differs |
| 0/12 | Ethernet13 | alaska-88E1780 | 1 / 20 / 0 | 1 / **12 / 1** | differs |
| 0/13 | Ethernet14 | alaska-88E1780 | 1 / 21 / 0 | 1 / **13 / 1** | differs |
| 0/14 | Ethernet15 | alaska-88E1780 | 1 / 22 / 0 | 1 / **14 / 1** | differs |
| 0/15 | Ethernet16 | alaska-88E1780 | 1 / 23 / 0 | 1 / **15 / 1** | differs |
| 0/16 | Ethernet17 | alaska-88E1780 | 2 / 8 / 1 | 2 / **16 / 0** | differs |
| 0/17 | Ethernet18 | alaska-88E1780 | 2 / 9 / 1 | 2 / **17 / 0** | differs |
| 0/18 | Ethernet19 | alaska-88E1780 | 2 / 10 / 1 | 2 / **18 / 0** | differs |
| 0/19 | Ethernet20 | alaska-88E1780 | 2 / 11 / 1 | 2 / **19 / 0** | differs |
| 0/20 | Ethernet21 | alaska-88E1780 | 2 / 12 / 1 | 2 / **20 / 0** | differs |
| 0/21 | Ethernet22 | alaska-88E1780 | 2 / 13 / 1 | 2 / **21 / 0** | differs |
| 0/22 | Ethernet23 | alaska-88E1780 | 2 / 14 / 1 | 2 / **22 / 0** | differs |
| 0/23 | Ethernet24 | alaska-88E1780 | 2 / 15 / 1 | 2 / **23 / 0** | differs |

PHY groups 1 and 2 are swapped between the two SMI interfaces in the branch
profile: the branch puts PHY 1 on SMI 1 at addresses 8–15 and PHY 2 on SMI 0 at
addresses 16–23, AsterNOS the other way around. The 25G ports 48–51
(Ethernet25–28) have no PHY (`phyType NA`).

## 3. Evidence

AsterNOS CPSS initialisation on this board (`sai-sdk` 1.6.3, run on the Ubuntu
testbed):

```
0)hostDevNum=0,portGroupId=0,phyAddr=0x8, smiInterface=0,phyType=0x2d   -> port 0
1)hostDevNum=0,portGroupId=0,phyAddr=0x9, smiInterface=0,phyType=0x2d   -> port 1
8)hostDevNum=0,portGroupId=0,phyAddr=0x10,smiInterface=0,phyType=0x2d   -> port 8
16)hostDevNum=0,portGroupId=0,phyAddr=0x8, smiInterface=1,phyType=0x2d   -> port 16
Port Init: portNum=0 Speed=2 IF=53 IsPhy=1 PhyAddr=8 smiIf=0 xsmiif=0
```

The branch XML for the same ports (`ASK-Board-ac5x-cx204y-24x1G-4x25G.xml`):

```xml
<!-- port 8 -->
<askboardplt:phyNumber askboardplt:type="uint32">1</askboardplt:phyNumber>
<askboardplt:phyAddr   askboardplt:type="uint32">8</askboardplt:phyAddr>
<askboardplt:smiItf    askboardplt:type="phy-smi-interface-type">1</askboardplt:smiItf>

<!-- port 16 -->
<askboardplt:phyNumber askboardplt:type="uint32">2</askboardplt:phyNumber>
<askboardplt:phyAddr   askboardplt:type="uint32">16</askboardplt:phyAddr>
<askboardplt:smiItf    askboardplt:type="phy-smi-interface-type">0</askboardplt:smiItf>
```

Marvell's own AC5X-RD board profile (same SoC, same PHY) uses SMI interface 1
for all of its 88E1780s, which does not match this board either: with the RD
wiring MPD fails its init on ports 0/1.

## 4. Corrected profile

`cx204y-copper-phy-wiring.py` (next to this document) rewrites the `phyAddr`/`smiItf`
of ports 8–23 to the AsterNOS mapping, keeps `phyNumber`, and regenerates the
`.md5` sidecar (`md5(hex(md5(xml)) . "PresteraSaiMd5Secret")`). With the
corrected profile the new SAI (1.18.1-11) loads the same PHY database as
AsterNOS (`Port 0, Addr 0x8`, `Port 8, Addr 0x10`, `Port 16, Addr 0x8` on SMI 1)
and MPD finishes without errors.

Status: applied on the testbed only (`/usr/share/sonic/hwsku/`); the branch
`feat/resolute-cx204y` and the PPA `device-data` package still carry the
swapped mapping. The file in the branch to change:
`device/asterfusion/arm64-asterfusion_cx204y_24gt_c-r0/CX204Y-24GT-M-S/ASK-Board-ac5x-cx204y-24x1G-4x25G.xml`
(and its `.md5`).
