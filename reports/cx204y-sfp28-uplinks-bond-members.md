# CX204Y-24GT-M-S on Ubuntu 26.04 — SFP28 uplinks Ethernet25/26 down (bond members)

Troubleshooting note, 2026-12-15, testbed `admin@172.17.1.122`.

## 1. Symptom

Ethernet25 and Ethernet26 (SFP28 cages 25/26, CPSS ports 0/48 and 0/49, lanes
48/49) are the members of `PortChannel100` (802.3ad, peer 172.17.0.4); Ethernet27/28
belong to `PortChannel101`. Both ports stayed down although the optics (Dell
`W4GPP` 25G SFP28) were present and the ports were administratively up in Linux:

```
Ethernet25  DORMANT  <NO-CARRIER,BROADCAST,MULTICAST,SLAVE,UP,LOWER_UP>
0/48  SR_LR  Down  25G  ...  Force-Link-Down     (CPSS port manager)
portState = CPSS_PORT_MANAGER_STATE_FORCE_LINK_DOWN_E
```

`Force-Link-Down` in the Marvell port manager means the SAI port is still
administratively down: the admin state from Linux never reached the SAI.

## 2. Cause

switchdevd never managed to add the ports to the LAG. For every bond member
the HAL logged `Cannot create bond member err="SAI status 0xffffffef"`
(`SAI_STATUS_OBJECT_IN_USE`), the SAI explained in syslog:

```
xpSaiLag.c:2009 LAG OID 562949953425408 portid 281474976710705 is still is use. Please remove all references to this object.
xpSaiLag.c:2048 Bridge port object found for port 48
xpSaiLag.c:2049 Bridge port cannot be LAG member
```

switchdevd creates a router interface (RIF) for every routed physical port at
creation, and the Marvell SAI in turn creates a bridge port for that RIF on the
default 1Q bridge. The Marvell SAI refuses a LAG member that still has either
of them (SONiC never creates a RIF on a port that is a bond member; the L3
interface of a bonded port lives on the bond). The failed member update left
the bond node in `StatePendingUpdateReply`, every later update of the member
ports was deferred ("Node Program, parent not ready"), so their admin state was
never programmed and they stayed in `Force-Link-Down`.

The bond is also why the copper-port fix (tuntap link updates) did not reach
these ports: the link updates were processed, but the member program waited
for a parent that never became active.

## 3. Fix (switchdevd `mrvl/prototype`, commit `7336289`)

When the SAI refuses a LAG member with `SAI_STATUS_OBJECT_IN_USE`, the HAL now
removes the port's router interface and the bridge port the SAI created for it on
the default 1Q bridge (looked up through `SAI_BRIDGE_ATTR_PORT_LIST`, since the
SAI does not expose the bridge port by port), retries the member creation, and
restores the router interface when the port leaves the bond. The Broadcom path
is unchanged (its SAI accepts the member directly). New SAI helpers:
`BridgePortList` / `BridgePortPortID` (the Marvell SAI rejects the two-call
count query, so the list is fetched with one call). Tests: `TestBondMemberWithRouterInterface`
with a fake SAI that mimics the refusal.

## 4. Result on the testbed

| Check | Before | After |
|---|---|---|
| HAL | `Cannot create bond member ... 0xffffffef` for all 4 members | first attempt refused, then `removing the bridge port of the bond member` and the member is created |
| CPSS 0/48, 0/49 | `Force-Link-Down` | `SR_LR Up 25G`, `CPSS_PORT_MANAGER_STATE_LINK_UP_E`, `isLinkUp=true` |
| Linux | `DORMANT`, no carrier | `Ethernet25/26 UP <SLAVE,UP,LOWER_UP>` |
| LACP | `Partner Churn State: churned`, ARP `FAILED` | partner `ae:15:a9:7f:a5:59` `REACHABLE`, `Partner Churn State: monitoring` |
| Traffic | none | `PortChannel100` RX 25 690 B / TX 229 880 B |

Ethernet27/28 (`PortChannel101`) have no optics plugged in, so they are
`Link-Down` with `failure=NONE`, which is the expected state.

## 5. Remaining

- `ping 172.17.0.4` over `PortChannel100` still gets no reply although ARP
  resolves and LACP is up: L2 to the peer works (RX/TX counters advance), so
  the peer's interface/ICMP policy or its own LAG configuration needs checking
  on the 172.17.0.4 side.
- switchdevd still logs the first, expected `Failed to create LAG member` at
  error level before the retry; it could be lowered to debug.
- `cmd/switchdevd/main.go` still selects the Broadcom SAI vendor on Marvell
  (your local, uncommitted edit).
