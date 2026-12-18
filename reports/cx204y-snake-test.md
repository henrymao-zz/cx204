# CX204Y snake test — setup, configuration and results

Report date: 2026-12-18
Switch: Asterfusion CX204Y-24GT-M-S (Marvell AC5X), `admin@172.17.1.123`
Traffic generator: x99, `henrymao@172.17.1.60`

## 1. Objective

Exercise the whole L2 forwarding path of the CX204Y by driving a TRex stream
through a "snake": 24 copper ports chained across 13 VLAN bridges with 12
loopback cables, entering and leaving through the two 25G SFP28 ports.

## 2. Testbed setup

### 2.1 Traffic generator — x99

| Item | Value |
|---|---|
| OS / kernel | Ubuntu 26.04.1 LTS, `7.0.0-48-generic` |
| CPU | Intel Xeon E5-2686 v4 (18 C / 36 T) |
| Memory | 30 GB, 1024 x 2 MB hugepages (2 GB) |
| TRex | v3.06 (`~/trex/v3.06`) |
| TRex NICs | Mellanox ConnectX-4 Lx (MT27710, `15b3:1015`), 2 x 25G, `02:00.0`/`02:00.1` |
| TRex driver mode | `mlx5_core` kernel driver + TRex `--mlx5-so` (no vfio/DPDK bind) |
| Other NICs | 6 x Realtek RTL8111/8168/8211/8411 1G (not used in this test) |

TRex server is running as:

```
./t-rex-64 --no-ofed-check --no-scapy-server -i --mlx5-so
```

### 2.2 Switch under test

| Item | Value |
|---|---|
| Platform | `onie_platform=arm64-asterfusion_cx204y_24gt_c-r0`, `onie_machine=ac5x-24c62`, `onie_switch_asic=mvl` |
| OS / kernel | Ubuntu 26.04.1 LTS, `7.0.0-1002-sonic` |
| Stack | switchdevd running (`mrvl/prototype`, Marvell AC5X drivers) |

## 3. Configuration

### 3.1 TRex (`/etc/trex_cfg.yaml`)

```yaml
- port_limit   : 2
  version      : 2
  interfaces   : ["02:00.0","02:00.1"]
  port_info    :
      - dest_mac : [0x8c,0x2a,0x8e,0x0d,0xb5,0x8b]   # port 0
        src_mac  : [0x8c,0x2a,0x8e,0x0d,0xb5,0x8a]
      - dest_mac : [0x8c,0x2a,0x8e,0x0d,0xb5,0x8a]   # port 1
        src_mac  : [0x8c,0x2a,0x8e,0x0d,0xb5,0x8b]
```

### 3.2 Switch — VLAN bridges (all VLAN-unaware, named `Vlan<VID>`)

| Bridge | Members (Linux names) | Role |
|---|---|---|
| Vlan1000 | Ethernet1, Ethernet25 | entry island (TRex p0 → Eth25 → Eth1) |
| Vlan101  | Ethernet2, Ethernet3  | snake |
| Vlan102  | Ethernet4, Ethernet5  | snake |
| Vlan103  | Ethernet6, Ethernet7  | snake |
| Vlan104  | Ethernet8, Ethernet9  | snake |
| Vlan105  | Ethernet10, Ethernet11 | snake |
| Vlan106  | Ethernet12, Ethernet13 | snake |
| Vlan107  | Ethernet14, Ethernet15 | snake |
| Vlan108  | Ethernet16, Ethernet17 | snake |
| Vlan109  | Ethernet18, Ethernet19 | snake |
| Vlan110  | Ethernet20, Ethernet21 | snake |
| Vlan111  | Ethernet22, Ethernet23 | snake |
| Vlan2000 | Ethernet24, Ethernet26 | exit island (Eth24 → Eth26 → TRex p1) |

CPSS port numbering: CPSS `0/N` = Ethernet`N+1`; SFP28 cages are CPSS 0/48–0/51
(Ethernet25–28).

### 3.3 Cabling

Loopback cables on the copper ports, odd→even: (1,2), (3,4), (5,6), (7,8),
(9,10), (11,12), (13,14), (15,16), (17,18), (19,20), (21,22), (23,24).
The two Mellanox 25G ports are connected to SFP28 cages Ethernet25 and
Ethernet26. Ethernet27/28 are unused (link down).

### 3.4 Switch netplan (`/etc/netplan/`)

```yaml
### /etc/netplan/50-cloud-init.yaml
network:
  version: 2
  ethernets:
    eth0:
      match:
        macaddress: "00:51:82:11:22:00"
      dhcp4: true
      dhcp6: true
      set-name: "eth0"

### /etc/netplan/90-nos.yaml
network:
  version: 2
  renderer: networkd
  ethernets:
    Ethernet1:
       link-local: []
    Ethernet2:
       link-local: []
    Ethernet3:
       link-local: []
    Ethernet4:
       link-local: []
    Ethernet5:
       link-local: []
    Ethernet6:
       link-local: []
    Ethernet7:
       link-local: []
    Ethernet8:
       link-local: []
    Ethernet9:
       link-local: []
    Ethernet10:
       link-local: []
    Ethernet11:
       link-local: []
    Ethernet12:
       link-local: []
    Ethernet13:
       link-local: []
    Ethernet14:
       link-local: []
    Ethernet15:
       link-local: []
    Ethernet16:
       link-local: []
    Ethernet17:
       link-local: []
    Ethernet18:
       link-local: []
    Ethernet19:
       link-local: []
    Ethernet20:
       link-local: []
    Ethernet21:
       link-local: []
    Ethernet22:
       link-local: []
    Ethernet23:
       link-local: []
    Ethernet24:
       link-local: []
    Ethernet25:
       link-local: []
    Ethernet26:
       link-local: []
    Ethernet27:
       link-local: []
    Ethernet28:
       link-local: []
  bridges:
    Vlan1000: 
      interfaces:
           - Ethernet1
           - Ethernet25
    Vlan2000:
      interfaces:
           - Ethernet24
           - Ethernet26
    Vlan101: 
      interfaces:
           - Ethernet2
           - Ethernet3
    Vlan102: 
      interfaces:
           - Ethernet4
           - Ethernet5
    Vlan103: 
      interfaces:
           - Ethernet6
           - Ethernet7
    Vlan104: 
      interfaces:
           - Ethernet8
           - Ethernet9
    Vlan105: 
      interfaces:
           - Ethernet10
           - Ethernet11          
    Vlan106: 
      interfaces:
           - Ethernet12
           - Ethernet13
    Vlan107: 
      interfaces:
           - Ethernet14
           - Ethernet15
    Vlan108: 
      interfaces:
           - Ethernet16
           - Ethernet17
    Vlan109: 
      interfaces:
           - Ethernet18
           - Ethernet19
    Vlan110: 
      interfaces:
           - Ethernet20
           - Ethernet21   
    Vlan111: 
      interfaces:
           - Ethernet22
           - Ethernet23
```

`90-nos.yaml` defines the 28 Ethernet ports (link-local disabled) and the 13
VLAN-unaware bridges; switchdevd maps each `Vlan<VID>` bridge name to VLAN
`<VID>`. `50-cloud-init.yaml` configures `eth0` (management) via DHCP.

## 4. Snake topology

```
TRex p0 ──25G── Eth25 ─[Vlan1000]─ Eth1 ──(1,2)── Eth2 ─[Vlan101]─ Eth3 ──(3,4)── Eth4 ─[Vlan102]─ Eth5
  ──(5,6)── Eth6 ─[Vlan103]─ Eth7 ──(7,8)── Eth8 ─[Vlan104]─ Eth9 ──(9,10)── Eth10 ─[Vlan105]─ Eth11
  ──(11,12)── Eth12 ─[Vlan106]─ Eth13 ──(13,14)── Eth14 ─[Vlan107]─ Eth15 ──(15,16)── Eth16 ─[Vlan108]─ Eth17
  ──(17,18)── Eth18 ─[Vlan109]─ Eth19 ──(19,20)── Eth20 ─[Vlan110]─ Eth21 ──(21,22)── Eth22 ─[Vlan111]─ Eth23
  ──(23,24)── Eth24 ─[Vlan2000]─ Eth26 ──25G── TRex p1
```

26 ports, 13 VLANs, 12 loopback cables; every hop is an untagged 1G copper
link except the 25G SFP28 entry/exit.

## 5. Results

### 5.1 TRex port statistics (authoritative)

`trex-console` `stats` (captured while the stream was running):

```
Global Statistics
connection   : localhost, Port 4501     total_tx_L2  : 2.18 Gbps
version      : STL @ v3.06              total_tx_L1  : 2.3 Gbps
cpu_util.    : 12.64% @ 1 cores         total_rx     : 2.07 Gbps
total_pps    : 750.6 Kpps               drop_rate    : 0 bps
                                        queue_full   : 0 pkts

Port Statistics
port    | 0 | 1 | total
link    | UP | UP
state   | TRANSMITTING | TRANSMITTING
speed   | 25 Gb/s | 25 Gb/s
Tx bps L2 | 1.09 Gbps | 1.09 Gbps | 2.18 Gbps
Tx pps    | 375.29 Kpps | 375.3 Kpps | 750.6 Kpps
Rx bps    | 1.03 Gbps | 1.03 Gbps | 2.07 Gbps
Rx pps    | 356.02 Kpps | 355.79 Kpps | 711.81 Kpps
opackets  | 12068 | 12068 | 24136
ipackets  | 11437 | 11467 | 22904
oerrors   | 0 | 0
ierrors   | 0 | 0
```

- Both ports UP and `TRANSMITTING` at 25G; `oerrors`/`ierrors` = 0 and TRex
  `drop_rate` = 0, `queue_full` = 0.
- TX 750.6 Kpps (2.18 Gbps) vs RX 711.8 Kpps (2.07 Gbps) — a ~5 % TX/RX gap,
  matching the switch-side 25G-ingress-vs-copper delta: TRex paces at ~1.09 Gbps
  per port, slightly above what the 1G copper snake drains, so the excess is
  dropped at the 25G-to-1G ingress. The copper snake itself is lossless
  (uniform per-hop counts, zero bridge drops).

### 5.2 Link status

| Ports | Mode | Speed | Link |
|---|---|---|---|
| 0/0–0/23 (Ethernet1–24) | USX_OUSGMII | 1G | Up (all 24) |
| 0/48, 0/49 (Ethernet25, 26) | SR_LR | 25G | Up |
| 0/50, 0/51 (Ethernet27, 28) | SR_LR | 25G | Down (unused) |

### 5.3 Forwarding counters (Marvell MIB, one iteration)

| Port | UC received | UC sent | Octets received |
|---|---|---|---|
| Ethernet25 (0/48) | 28 320 906 | 26 977 930 | 10 266 327 958 |
| Ethernet26 (0/49) | 28 320 907 | 26 979 836 | 10 266 332 734 |
| Ethernet1 (0/0)  | 26 977 519 | 26 979 417 | 9 751 402 222 |
| Ethernet24 (0/23)| 26 980 045 | 26 978 127 | 9 751 591 490 |
| Ethernet2–23     | ~26 980 000 each (uniform) | ~26 980 000 each | ~9.75 GB each |

Key points:

- **Every copper port carries the same ~26.98M unicast packets** — the stream
  traversed the full snake end-to-end with a uniform count at every hop, i.e.
  lossless through the 24-port copper chain.
- An earlier iteration reached ~91.9M packets per copper port / ~96.4M on the
  25G ports (the test runs in repeated iterations and clears counters between
  them).
- The 25G ingress count (~28.32M) is ~4.7 % higher than the copper count
  (~26.98M): the 25G ports receive faster than the 1G copper chain drains, so
  a small excess at the entry 25G port does not make it into the snake
  (25G → 1G rate mismatch; not observed inside the copper chain).

### 5.4 Drops / errors

- `show counters bridge-drop device 0`: **Bridge Ingress Drop Counter = 0**.
- No bridge-port/VLAN programming errors from switchdevd.

### 5.5 Marvell diag shell capture (raw)

The full `mrvlcmd` output — `show interfaces status all`,
`show interfaces link-UP-status all`, the raw `show interfaces mac counters
all` tables, and the per-VLAN `cpssDxChBrgVlanEntryRead` results — is in
`reports/cx204y-snake-test-diag.log`. The VLAN member bitmaps decode to the
same pairs as the Linux bridges (all untagged):

| VLAN | CPSS ports | Linux ports |
|---|---|---|
| Vlan1000 | 0, 48 | Ethernet1, Ethernet25 |
| Vlan101  | 1, 2  | Ethernet2, Ethernet3 |
| Vlan102  | 3, 4  | Ethernet4, Ethernet5 |
| Vlan103  | 5, 6  | Ethernet6, Ethernet7 |
| Vlan104  | 7, 8  | Ethernet8, Ethernet9 |
| Vlan105  | 9, 10 | Ethernet10, Ethernet11 |
| Vlan106  | 11, 12 | Ethernet12, Ethernet13 |
| Vlan107  | 13, 14 | Ethernet14, Ethernet15 |
| Vlan108  | 15, 16 | Ethernet16, Ethernet17 |
| Vlan109  | 17, 18 | Ethernet18, Ethernet19 |
| Vlan110  | 19, 20 | Ethernet20, Ethernet21 |
| Vlan111  | 21, 22 | Ethernet22, Ethernet23 |
| Vlan2000 | 23, 49 | Ethernet24, Ethernet26 |

## 6. Notes

- TRex uses the Mellanox mlx5 PMD in "shared object" mode (`--mlx5-so`); the
  ConnectX-4 Lx stays on the kernel `mlx5_core` driver (no vfio/DPDK binding).
- The earlier attempt to drive TRex on the Broadcom BCM57404 (`14e4:16d1`) was
  abandoned: TRex v3.06's `bnxt` PMD does not list that device ID, and even a
  patched ID fails `bnxt_hwrm_vnic_qcaps` (PMD/firmware mismatch). The Mellanox
  NIC is the supported path.
- Counter reads between iterations can show a negative delta because the test
  clears the MIB counters at the start of each iteration; absolute values are
  the reliable metric.
