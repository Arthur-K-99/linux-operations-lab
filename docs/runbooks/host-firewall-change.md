# Runbook: Host Firewall Change

## Purpose and Applicability
Procedure for a planned change to a lab node's host firewall: allowing or
removing a service, port or source network. It applies to Ubuntu 24.04 LTS
with `ufw` and Rocky Linux 9 with `firewalld`, whose intended policy is the
[flow table](../network-flows.md). Written in Lab 4 session 7 (8 November
2026) from the learner's answers and the changes made in sessions 2, 3 and 6.

## Preconditions and Safety Warnings
- **Open the OrbStack console first:** `orb -m <node> -u root`. It does not
  use the network, so no firewall rule can lock it out. It is the recovery
  path if a change cuts off SSH.
- **Keep one SSH session open, and test with new ones.** An open session
  survives a rule change through connection tracking, so it proves nothing
  about the rule; only a new connection tests it.
- **Change rules only through `ufw` or `firewall-cmd`,** never by editing the
  kernel's rule tables (`nft`, `iptables`) directly. A reload or reboot can
  discard such edits, and the tools' own listings do not show them.
- **Write the change as a flow-table row first:** source, destination,
  protocol, port and why. A rule with no row is unexplained access.
- Make the change as a named account with `sudo`, so the sudo log records it.
  Root at the console leaves no record of who changed what (Incident 04).

## Expected Healthy State
1. Each node allows only the flows in the [flow table](../network-flows.md):
   TCP 22 and 80 from the lab /24 and /64, plus each tool's built-in
   infrastructure rules.
2. Ubuntu: `ufw` active, default `deny (incoming)`, enabled at boot.
3. Rocky: `firewalld` running and enabled; the `lab` zone holds the lab
   sources with `ssh` and `http`; `public` holds `eth0`; runtime and permanent
   copies match, apart from `eth0`.
4. `make test-lab4` passes.

## Procedure

### 1. Snapshot the Current Rules
Ubuntu:
```bash
{ sudo ufw status verbose; sudo ufw show added; } > ~/fw-before.txt
```
Rocky, both copies:
```bash
{ sudo firewall-cmd --list-all-zones; sudo firewall-cmd --permanent --list-all-zones; } > ~/fw-before.txt
```
The braces group both commands so one redirect saves their output to one
file. The snapshot is the rollback reference and, at the end, the proof that
nothing else changed.

### 2. Make the Change
Ubuntu: one step. Every `ufw` change is saved and applied at once.
```bash
sudo ufw allow from <network> to any port <port> proto tcp
sudo ufw delete allow from <network> to any port <port> proto tcp
```
`delete` takes the rule exactly as it was added; `sudo ufw status numbered`
and `sudo ufw delete <number>` also work.

Rocky: two steps. Change the running firewall, test it, then save the same
change.
```bash
sudo firewall-cmd --zone=<zone> --add-service=<service>
# test (step 3), then:
sudo firewall-cmd --permanent --zone=<zone> --add-service=<service>
```
Without `--permanent`, the change lasts until the next reboot or `--reload`.
With `--permanent` alone, nothing changes until then. That is a latent change,
like the `listen` edit in Incident 04. `--remove-service`, `--add-source` and
`--remove-source` follow the same pattern.

Do not save with `--runtime-to-permanent` here. It copies the whole running
state, including `eth0` in `public`, which NetworkManager sets at runtime.
The interface would then have two owners that can disagree.

### 3. Validate
1. Test the changed flow from its real source with a new connection, over
   IPv4 and IPv6, and a flow that should still be refused
   ([connectivity troubleshooting](connectivity-troubleshooting.md)).
2. Compare with the snapshot. The `diff` should show only the intended
   lines. After a test that restores the rule, it should print nothing.
   ```bash
   { sudo ufw status verbose; sudo ufw show added; } | diff ~/fw-before.txt -
   { sudo firewall-cmd --list-all-zones; sudo firewall-cmd --permanent --list-all-zones; } | diff ~/fw-before.txt -
   ```
3. Rocky: confirm runtime and permanent agree. The only differences should
   be in `public`: `eth0` and the `(active)` marker that comes with it, both
   at runtime only.
   ```bash
   diff <(sudo firewall-cmd --list-all-zones) <(sudo firewall-cmd --permanent --list-all-zones)
   ```
4. Run `make test-lab4` from the control point. It also checks that the
   rules are exactly the intended set, which catches a rule widened to every
   source that no flow test would notice.

### 4. Record
Update the [flow table](../network-flows.md) and add a dated entry to the
[command journal](../command-journal.md) with the change, the validation and
the snapshot `diff`. Delete the snapshot files once the change is recorded.

## Rollback or Recovery
- **Ubuntu:** run the opposite command (`allow` for a deleted rule,
  `delete allow` for an added one), in the same form, then repeat step 3.
- **Rocky, runtime change only:** `sudo firewall-cmd --reload` throws away
  the running changes and reloads the permanent copy.
- **Rocky, permanent change:** reverse it with `--permanent`, then `--reload`.
- **Locked out of SSH:** use the console. Reverse the rule there; check
  `sshd` is listening (`ss -tlnp`) before blaming the firewall.
- **Last resort, from the console only:** `ufw disable` or
  `systemctl stop firewalld` removes all filtering. Restore it as soon as
  access is back, then run the full validation.

## Distribution-Specific Differences
| | `ufw` (Ubuntu) | `firewalld` (Rocky) |
| --- | --- | --- |
| Saved and live | One state; each change is both | Runtime and permanent copies; change both |
| Undo a test change | The opposite command | `--reload`, if it was runtime only |
| Policy unit | A list of rules, each with a port and source | Zones chosen by source or interface, each with services |
| Unmatched traffic | Dropped: the client times out | Rejected: the client usually fails at once |
| Rules at boot | `ufw.service` reloads them | The daemon rebuilds them from the permanent copy |

More detail: [ufw and firewalld compared](../network-flows.md#ufw-and-firewalld-compared).

## References
- [Network flows](../network-flows.md)
- [Connectivity troubleshooting](connectivity-troubleshooting.md)
- [Incident 04](../incidents/04-multi-layer-connectivity-failure.md)
- `ufw(8)`, `firewall-cmd(1)`, `firewalld.zones(5)`
