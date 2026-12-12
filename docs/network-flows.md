# Network Flows

Traffic each lab node needs to accept, from where and why. Drafted in Lab 4
session 1 (21 October 2026) from that day's checks in the
[command journal](command-journal.md); [Ticket 04](tickets/04-networking-and-firewalls.md)
enforces it with `ufw` on Ubuntu and `firewalld` on Rocky. Addresses are
described, not listed.

## What the Map Showed

- Each node has one interface, `eth0`, with an IPv4 address in the lab /24, an
  IPv6 unique local address (ULA) in the lab /64, and an IPv6 link-local
  address. Both nodes share the same /24, /64 and gateway, so they reach each
  other directly.
- Both nodes listen on TCP 22 (sshd) and TCP 80 (nginx), on every IPv4 and
  IPv6 address. The only other listener is each node's DHCP client on UDP 68.
- The `.orb.local` names resolve to OrbStack forwarding addresses, not to the
  nodes' own addresses. Short names do not resolve between nodes.
- OrbStack rewrites the destination but keeps the source: a node's nginx logs
  the real sender's address whether the client used the name or the address.
- The control point (the Mac) has addresses on the same /24 and /64.

## Flows

| # | Source | Destination | Protocol / port | Why | Rule |
| --- | --- | --- | --- | --- | --- |
| 1 | Lab /24 and lab /64 | both nodes | TCP 22 | Lab 2 role logins from the control point; later Ansible | allow |
| 2 | Lab /24 and lab /64 | both nodes | TCP 80 | The web page, from the control point and the other node | allow |
| 3 | DHCP server | both nodes | UDP 67 → 68 | Renew the IPv4 lease | allow (tool default, confirmed on both nodes) |
| 4 | Router and neighbours | both nodes | ICMPv6 router advertisements and neighbour discovery | Keep the IPv6 address and default route | allow (tool default, confirmed on both nodes) |
| 5 | Lab network | both nodes | ICMP / ICMPv6 echo | Reachability checks (diagnostic step 4) | allow (tool default, confirmed on both nodes) |
| 6 | Replies to the node's own connections | both nodes | any | DNS, package downloads | allowed by connection tracking |
| 7 | Anything else | both nodes | any | Not needed | refuse |

The learner chose the lab networks over specific addresses for both SSH and
HTTP. Trade-off: the rules keep working if an address changes, but any other
OrbStack machine created later joins the same networks and would be allowed.
SSH still requires a lab key.

## Diagram

```mermaid
flowchart LR
  subgraph lab["Lab /24 and /64"]
    mac["Control point (Mac)"]
    ubuntu["linux-ops-lab<br/>Ubuntu, ufw"]
    rocky["linux-ops-rhel-01<br/>Rocky, firewalld"]
  end
  gw["OrbStack gateway<br/>DHCP, router, DNS"]

  mac -->|"1, 2: TCP 22, 80"| ubuntu
  mac -->|"1, 2: TCP 22, 80"| rocky
  ubuntu <-->|"2: TCP 80"| rocky
  gw <-.->|"3, 4: DHCP, RA<br/>6: DNS, outbound"| ubuntu
  gw <-.->|"3, 4: DHCP, RA<br/>6: DNS, outbound"| rocky
```

Numbers are the rows of the table above. Solid lines are new inbound
connections the firewalls allow; dotted lines are infrastructure traffic and
replies to the nodes' own connections. Echo (5) and the default refusal (7)
are not drawn.

Confirmed for `ufw` (session 2): its built-in rules allow flows 3–6 over both
IPv4 and IPv6, flow 3 including DHCPv6, and its default input policy drops
everything else, so flow 7 times out rather than being refused. The nodes do
not need SSH to each other today; the network-wide rule allows it by the
learner's choice, since only this lab's machines share the network. Revisit
if another OrbStack machine is created.

Tested on Ubuntu (25 October): flow 1 from the control point and flow 2 from
the control point and Rocky, each over IPv4 and IPv6, were allowed, and
Ubuntu's logs showed the real sender each time. Flow 7, tested on TCP 8080,
timed out over both.

On Rocky (session 3, 26 October) the learner chose a source-based zone over
rich rules: a `lab` zone whose sources are the lab /24 and /64 and whose
services are `ssh` and `http`, with the default `public` zone (holding
`eth0`) trimmed to `dhcpv6-client`. A packet from a lab source is judged by
`lab`; anything else falls through to `public`. ICMP is accepted by the zones'
`default` target (flows 4 and 5). DHCPv4 renewal (flow 3) needs no rule:
renewal replies match connection tracking, and the DHCP client also reads
replies through a packet socket below the firewall; six renewals were logged
after firewalld started (session 3 part 2, 29 October).
Unlike `ufw`, that target rejects unmatched traffic, so flow 7 fails at once
instead of timing out.

Tested on Rocky (26 October): flow 1 and flow 2 from the control point, and
flow 2 from Ubuntu, each over IPv4 and IPv6, were allowed, and Rocky's logs
showed the real sender each time. Flow 7, tested on TCP 8080 with a temporary
listener running, was rejected over both, and the listener logged no request.

Session 6 (7 November): `tests/test-lab4.sh` checks these flows on every run.
From Ubuntu, Rocky rejects TCP 8080 at once over IPv4 and IPv6. From the
control point the rejection arrives at once over IPv4, but the IPv6 attempt
times out, whether it goes to the forwarding address or to Rocky's own
address. The firewall rejects both; the control point either ignores the
ICMPv6 error or never receives it. The 26 October IPv6 result above may have
come from an IPv4-mapped lookup, which was only recognised in session 5; it
cannot be checked now.

Session 7 (8 November): after both nodes were restarted, every flow check in
`tests/test-lab4.sh` passed, with the same results for TCP 8080.

Session 3 part 2 (29 October): runtime and permanent configuration match,
except that NetworkManager places `eth0` in the default zone at runtime, as
designed. All three Lab 2 roles logged in to Rocky by key over IPv4 and IPv6.

## ufw and firewalld Compared

| | `ufw` (Ubuntu) | `firewalld` (Rocky) |
| --- | --- | --- |
| Rule model | A flat list: each rule allows a port, optionally from a source | Each packet is assigned a zone (source match first, then interface); the zone's services decide |
| Saved vs live | One state: every change is saved and applied at once | Runtime and permanent copies, like a switch's running and startup config; they can drift |
| Process | No daemon: the command writes rules into the kernel; a one-shot unit reloads them at boot | A daemon holds the rules; stopping it removes them |
| Unmatched traffic | Dropped: the client times out | Rejected by the `default` target: the client fails at once |
| Interfaces | Not involved in this policy | Zone of `eth0` is set by NetworkManager (unset, so the default zone) |

Learner's view: `ufw` is simpler to manage; firewalld is more granular.
Both firewalls came back unchanged after a reboot (30 October): `ufw.service`
reloaded the rules at boot, and firewalld rebuilt both zones from its
permanent configuration.
