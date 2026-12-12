# Incident 04: Multi-Layer Connectivity Failure After Node Reboots

## Status
Resolved on 1 November 2026. Evidence was collected on 30 October (Lab 4
session 4) and the faults were corrected and validated on 1 November
(session 5), in guided sessions: the learner ran the diagnostic and corrective
commands, and the facilitator explained each command and drafted this report
from the learner's explanations and the session evidence
([command journal](../command-journal.md)).

## Concepts Practiced and Learning Notes
- **Layer-by-layer diagnosis**: the two reports failed at different layers.
  Report 1 showed at the listening socket and was caused by configuration;
  report 2 was name resolution with a misleading application symptom.
- **Refused, timed out or rejected**: "connection refused" is an active
  answer, here the kernel's reset for a port with no matching socket. A
  firewalld reject looks the same to `curl`, so the zone still had to be
  checked; under `ufw` a blocked port times out instead.
- **Bind address**: a socket on `127.0.0.1` or `::1` cannot be reached from
  outside the machine. OrbStack rewrites the destination to the node's own
  address, so nginx must listen there or on the wildcard.
- **Name-resolution order**: with `hosts: files dns`, `/etc/hosts` is asked
  first and separately for each address family. An IPv4-only entry answers
  IPv4 and combined lookups and stops them there; an IPv6-only lookup falls
  through to DNS.
- **Latent change**: a configuration file changed on disk takes effect only
  when the service next starts, so a fault can appear long after the change.
- **Reload is not proof**: `systemctl reload nginx` exited 0 while nginx kept
  its old sockets. Validate the outcome (`ss`, a request from another host),
  not the exit code.
- **Test both families and the default**: an IPv4-mapped address
  (`::ffff:` + IPv4) is not an IPv6 test, and testing only `-6` would have
  passed while ordinary requests still failed.

## Reported Symptoms
After both nodes were rebooted on 30 October:
- From the control point, Rocky's web page does not load. SSH to Rocky still
  works.
- From Ubuntu, Rocky's page loads but shows the wrong content.
- Ubuntu's page loads from the control point.

## Expected State
Both nodes serve their own page with nginx on TCP 80, on every IPv4 and IPv6
address. Each node's `.orb.local` name resolves through OrbStack's DNS to its
forwarding addresses. From the control point and from the other node, a
request by name returns `200` and that node's page over IPv4 and IPv6
([flow 2](../network-flows.md#flows)), with the firewalls as set in sessions 2
and 3.

## Scope and Impact
- **Report 1**: `linux-ops-rhel-01` (Rocky Linux 9), nginx. HTTP to Rocky
  failed from every other host; SSH was unaffected.
- **Report 2**: `linux-ops-lab` (Ubuntu 24.04 LTS), name resolution. Every
  IPv4 or plain lookup of Rocky's name on Ubuntu returned loopback, so
  Ubuntu's own nginx answered.
- **Interaction**: from Ubuntu, report 2 hid report 1. Ubuntu's IPv4 requests
  for Rocky never left Ubuntu, so Rocky's refusal could not be seen from there.
- Disposable lab; no external users.

## Timeline
Times are each node's local time (EDT on 30 October, EST on 1 November).
- **30 Oct 14:37**: `/etc/nginx/nginx.conf` on Rocky and `/etc/hosts` on
  Ubuntu were modified, in the same minute. Neither node has a sudo record
  between 14:30 and 14:45.
- **30 Oct, about 14:42**: both nodes restarted for the firewall reboot check.
  Rocky's nginx started with the changed file.
- **30 Oct (session 4)**: the reports came in; evidence was collected and both
  causes were located. Nothing was changed.
- **1 Nov 09:03**: Rocky's `nginx.conf` corrected. **09:07**: reload failed
  to bind. **09:20**: nginx restarted, now on the wildcard.
- **1 Nov, after Rocky's validation**: Ubuntu's `/etc/hosts` line removed;
  every flow validated; both firewalls compared with their snapshots.

## Evidence Collected
Addresses other than loopback are replaced with descriptions.

### Report 1: Control Point to Rocky, TCP 80
1. `curl -4 -v` from the control point: the name resolved to Rocky's IPv4
   forwarding address and the connection was refused at once. Over IPv6, once
   the name had its IPv6 address again after the reboot, the steady result was
   also refused.
2. `sudo firewall-cmd --list-all-zones` on Rocky (excerpt):
   ```text
   lab (active)
     target: default
     sources: <lab IPv4 /24> <lab IPv6 /64>
     services: http ssh
   ```
   The control point's address is inside both sources, and `http` is allowed.
3. `sudo ss -tlnp` on Rocky (process lists shortened):
   ```text
   LISTEN 0  511  127.0.0.1:80  0.0.0.0:*  users:(("nginx",pid=221,fd=6),...)
   LISTEN 0  128    0.0.0.0:22  0.0.0.0:*  users:(("sshd",pid=181,fd=7))
   LISTEN 0  511      [::1]:80     [::]:*  users:(("nginx",pid=221,fd=7),...)
   LISTEN 0  128       [::]:22     [::]:*  users:(("sshd",pid=181,fd=8))
   ```
   nginx listened on loopback only; sshd on the wildcard.
4. `sudo nginx -T | grep -E '^# configuration file|listen'`: both `listen`
   lines in `/etc/nginx/nginx.conf` named the loopback addresses. The file was
   modified at 14:37, about five minutes before the reboot.
5. `curl -s http://127.0.0.1/` on Rocky returned Rocky's page: nginx itself
   was working.

### Report 2: Ubuntu to Rocky, TCP 80
1. `curl -v` from Ubuntu to Rocky's name: it resolved to `127.0.0.1` only, and
   the response was `200 OK` with `Server: nginx/... (Ubuntu)` and Ubuntu's
   own page.
2. `/etc/nsswitch.conf`: `hosts: files dns`.
3. `getent ahosts linux-ops-rhel-01.orb.local`: `127.0.0.1` only.
4. `/etc/hosts`, line 7, modified at 14:37:
   ```text
   127.0.0.1	linux-ops-rhel-01.orb.local
   ```
5. With Rocky already fixed, the same request per family from Ubuntu:
   ```text
   $ for f in -4 -6; do curl $f -s -w '%{http_code} %{remote_ip}\n' http://linux-ops-rhel-01.orb.local/; done
   <h1>Ubuntu: deployed by deployer at Thu Oct 15 03:18:32 PM EDT 2026</h1>
   200 127.0.0.1
   <h1>Rocky: deployed by deployer at Thu Oct 15 03:04:43 PM EDT 2026</h1>
   200 <Rocky's IPv6 forwarding address>
   ```

### How the Change Was Made
`sudo journalctl -t sudo --since '2026-10-30 14:30' --until '2026-10-30 14:45'`
printed `-- No entries --` on both nodes. Both files were changed by root
directly, outside sudo, for example from the OrbStack console, which logs in
as root. Nothing records who made the change.

## Hypotheses
### Report 1
1. *Name resolution or route*: ruled out. SSH to the same name and address
   worked.
2. *Host firewall blocking TCP 80*: the learner's first conclusion, since only
   one port failed. Not supported: the `lab` zone covers the control point
   and allows `http`, and the fix later needed no firewall change.
3. *nginx not listening on an address reachable from outside*: confirmed by
   `ss` and `nginx -T`.

### Report 2
1. *Rocky serving the wrong content*: ruled out. The `Server` header named
   Ubuntu, and Rocky's own request to itself returned Rocky's page.
2. *The name resolving to the wrong host*: the learner guessed localhost
   before checking. Confirmed by `getent ahosts` and `/etc/hosts` line 7.

## Root Cause
- **Report 1**: nginx's two `listen` lines on Rocky had been changed to
  `127.0.0.1:80` and `[::1]:80`. The change sat unused until the reboot
  restarted nginx. Afterwards nothing listened on Rocky's own address or the
  wildcard, so the kernel refused every connection from outside, while sshd,
  on the wildcard, kept working.
- **Report 2**: an `/etc/hosts` line on Ubuntu mapped Rocky's name to
  `127.0.0.1`. Because `files` comes before `dns`, IPv4 and plain lookups
  stopped there, Ubuntu connected to itself, and its own nginx's catch-all
  server returned Ubuntu's page. IPv6-only lookups fell through to DNS and
  were not affected.
- Both files were changed in the same minute, as root outside sudo, about five
  minutes before the reboot. The reboot did not cause either fault; it made
  report 1 visible.

## Corrective Action
1. Saved each node's firewall listing and copied each file before editing:
   ```bash
   sudo firewall-cmd --list-all-zones > ~/fw-before.txt   # Rocky
   sudo ufw status verbose > ~/fw-before.txt              # Ubuntu
   cp /etc/nginx/nginx.conf ~/nginx.conf.before           # Rocky
   cp /etc/hosts ~/hosts.before                           # Ubuntu
   ```
2. Rocky: restored the wildcard `listen` lines with `sudoedit`:
   ```text
   $ diff ~/nginx.conf.before /etc/nginx/nginx.conf
   39,40c39,40
   <         listen       127.0.0.1:80;
   <         listen       [::1]:80;
   ---
   >         listen       80;
   >         listen       [::]:80;
   ```
   `sudo nginx -t` passed.
3. `sudo systemctl reload nginx` exited 0, but `ss` still showed the loopback
   sockets. The error log showed why:
   ```text
   [emerg] 221#221: bind() to 0.0.0.0:80 failed (98: Address already in use)
   [emerg] 221#221: bind() to [::]:80 failed (98: Address already in use)
   [emerg] 221#221: still could not bind()
   ```
   On reload, nginx opens its new sockets before closing the old ones, and
   Linux refuses a wildcard listener on a port where a specific-address
   listener already exists. nginx kept the old configuration.
4. `sudo systemctl restart nginx`: stopping released the old sockets, and
   nginx started on `0.0.0.0:80` and `[::]:80`.
5. Ubuntu: deleted line 7 of `/etc/hosts` with `sudoedit`:
   ```text
   $ diff ~/hosts.before /etc/hosts
   7d6
   < 127.0.0.1	linux-ops-rhel-01.orb.local
   ```

Decisions:
- **Wildcard, not Rocky's own address.** The learner first chose `eth0`'s
  address for more control and a smaller attack surface. Restored the wildcard
  instead: in an incident the last known-good state comes first; with one
  interface the network surface is the same, and the `lab` zone limits
  sources; both `eth0` addresses are assigned at runtime, and nginx does not
  start if a `listen` address is missing.
- **Delete the hosts line, not correct it.** A hard-coded address has to be
  edited on every host when it changes; DNS stays current.

## Validation
| Source | Destination | IPv4 | IPv6 | Plain (no `-4`/`-6`) |
| --- | --- | --- | --- | --- |
| Control point | Rocky | 200, Rocky's page | 200, Rocky's page (literal forwarding address) | — |
| Ubuntu | Rocky | 200, Rocky's page | 200, Rocky's page | 200, Rocky's page, over IPv6 |
| Rocky | Ubuntu | 200, Ubuntu's page | 200, Ubuntu's page | 200, Ubuntu's page, over IPv6 |
| Control point | Ubuntu | 200, Ubuntu's page | 200, Ubuntu's page | — |

- From the control point, `curl -6` to Rocky's name connected twice to an
  IPv4-mapped address, because the control point's IPv6 lookup of the name
  returned no IPv6 address at the time. That was not an IPv6 test, so the
  forwarding address was tested directly. It is a control-point issue, not
  part of this incident (see Open Item).
- `ss -tln` on Rocky: `0.0.0.0:80` and `[::]:80`.
- `getent ahosts` on Ubuntu: Rocky's IPv6 and IPv4 forwarding addresses, from
  DNS.
- No firewall change on either node: the current listing piped into `diff`
  against the snapshot printed nothing:
  ```bash
  sudo firewall-cmd --list-all-zones | diff ~/fw-before.txt -   # Rocky
  sudo ufw status verbose | diff ~/fw-before.txt -              # Ubuntu
  ```
- Reboot readiness, without a reboot: Rocky's `nginx.conf` was modified at
  09:03 and nginx has been active since 09:20, so it runs what is on disk, and
  the unit is `enabled`. Ubuntu reads `/etc/hosts` on every lookup, with no
  cache. A reboot was not run, so boot-time ordering is not tested.
- **Across a reboot (8 November, Lab 4 session 7):** both nodes were
  restarted and `make test-all` passed. `tests/test-lab4.sh` confirmed
  Rocky's nginx on every IPv4 and IPv6 address, each node's name resolving to
  an address other than loopback on the other node, and each node's own page
  over IPv4 and IPv6 from the control point and from the other node.

## Prevention and Earlier Detection
- **Check the outcome of a change, not the command.** After changing a
  configuration, apply it at once and confirm the intended result took
  effect: the listener in `ss`, then a request from another host. Here
  `nginx -t` and the reload both succeeded while nothing changed, and the
  unapplied `listen` change waited for the next restart. A configuration file
  newer than its service's start time is a latent change.
- **Monitor from outside, and check the content.** Request each node's page
  by name from another lab host, over IPv4 and IPv6, and check it is that
  node's page, not only a `200`: report 2 returned `200`. `tests/test-lab4.sh`
  (Lab 4 session 6) makes this check.
- **Make changes through an audited path.** Root acting directly leaves no
  record. Keep the OrbStack console for recovery, make changes as a named
  account through sudo, and later through Ansible (Lab 10), which also reports
  files that drift from their intended state.
- **Don't hard-code names that DNS serves** in `/etc/hosts`.
- **Possible later hardening**: bind nginx only to the node's own address, as
  a separate planned change. It needs a fixed address and a reboot test.

## Open Item
The control point's IPv6 lookups of the `.orb.local` names are intermittent:
the same lookup returned an IPv4-mapped address, no address, or the right one
within seconds, while the nodes' own lookups were stable. It is tracked with
the IPv6 SSH hang in the [command journal](../command-journal.md) and did not
cause either report.

## Commands Used
```bash
curl -4 -v http://linux-ops-rhel-01.orb.local/
sudo firewall-cmd --list-all-zones
sudo ss -tlnp
sudo nginx -T | grep -E '^# configuration file|listen'
curl -s http://127.0.0.1/
getent ahosts linux-ops-rhel-01.orb.local
sudo journalctl -t sudo --since '2026-10-30 14:30' --until '2026-10-30 14:45'
sudoedit /etc/nginx/nginx.conf
sudo nginx -t
sudo systemctl reload nginx
sudo tail -n 8 /var/log/nginx/error.log
sudo systemctl restart nginx
sudoedit /etc/hosts
for f in -4 -6 ''; do curl $f -s -w '%{http_code} %{remote_ip}\n' http://linux-ops-rhel-01.orb.local/; done
curl -g -s -w '%{http_code} %{remote_ip}\n' 'http://[<IPv6 forwarding address>]/'
stat -c '%y' /etc/nginx/nginx.conf
systemctl show nginx -p ActiveEnterTimestamp
systemctl is-enabled nginx
```

## Sanitization Notes
Loopback addresses and the lab's node names are shown. Lab addresses,
prefixes and OrbStack's forwarding addresses are replaced with descriptions.
No credentials, keys or host paths are included.
