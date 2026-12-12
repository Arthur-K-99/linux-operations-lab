# Runbook: Connectivity Troubleshooting, Layer by Layer

## Purpose and Applicability
Procedure for a client that cannot reach a TCP service on a lab node, or
reaches it and gets the wrong answer. It applies to both lab nodes: Ubuntu
24.04 LTS with `ufw` and Rocky Linux 9 with `firewalld`, serving SSH on TCP 22
and nginx on TCP 80 ([flow table](../network-flows.md)). Written in Lab 4
session 7 (8 November 2026) from the learner's answers and the evidence of
[Incident 04](../incidents/04-multi-layer-connectivity-failure.md).

## Preconditions and Safety Warnings
- Diagnose before changing anything. Every step below only reads.
- Work from the real source. A test run on the node itself goes over
  loopback, skips the host firewall and proves nothing about other clients.
- Test each address family separately (`-4`, `-6`) and once without either,
  as an ordinary client would.
- Write down each check's source, destination, protocol, port and result.
- If the fix turns out to be a firewall change, follow the
  [host firewall change runbook](host-firewall-change.md).

## Expected Healthy State
1. The name resolves, on the client, to the node's forwarding addresses, not to
   loopback.
2. The service listens on `0.0.0.0` and `[::]` (every address) on its port.
3. The node's firewall allows the port from the client's network.
4. The response comes from the intended node, with that node's content.

## Diagnostic Sequence

### 1. Define the Flow
Before running anything, write the flow as a row of the flow table:

```text
source: <client>   destination: <name> (<addresses>)   TCP <port>
expected: <status and content>, over IPv4 and IPv6
```

If several things fail, define each flow separately. In Incident 04 two
reports with different causes arrived together.

### 2. Check Local Configuration (on the Client)
```bash
ip -br addr
ip route
ip -6 route
cat /etc/resolv.conf
grep '^hosts:' /etc/nsswitch.conf
cat /etc/hosts
```
Look for an address in the lab networks, a route towards the destination,
the resolver in use, the lookup order (`files dns` means `/etc/hosts` is
asked first) and any `/etc/hosts` line naming the destination.

### 3. Check Name Resolution
```bash
getent ahosts <name>
```
`getent` asks the system's name databases in the `nsswitch.conf` order, so it
returns what `curl`, `ssh` and every other program get. `ahosts` lists both
address families.

- Loopback (`127.0.0.1`, `::1`) for another host's name is a wrong mapping,
  usually in `/etc/hosts`.
- `nslookup` and `dig` ask a DNS server directly and skip `/etc/hosts`. If
  they disagree with `getent`, the fault is local, not in DNS. Neither is
  installed on the lab nodes (Ubuntu's `bind9-dnsutils`, Rocky's
  `bind-utils`); the control point has both.
- Avoid `getent hosts`: it asks for IPv6 first and can step past an
  IPv4-only `/etc/hosts` line that is still breaking IPv4.
- An address starting `::ffff:` is an IPv4 address written in IPv6 form. A
  connection to it is IPv4, not an IPv6 test.
- On the control point (macOS) there is no `getent`; use
  `dscacheutil -q host -a name <name>`.

### 4. Check the Route and Reachability
```bash
ip route get <address>
ping -c 3 <address>
```
Both firewalls allow echo from the lab networks. Another service on the same
host and address working, such as SSH, also proves the route: in Incident 04
SSH to Rocky worked while HTTP failed, which pointed past this step.

### 5. Check the Listening Socket (on the Destination)
```bash
sudo ss -tlnp
```
`-t` TCP, `-l` listening, `-n` numbers instead of names, `-p` the owning
process (needs `sudo`).

- `0.0.0.0:<port>` and `[::]:<port>`: every address. Correct here.
- `127.0.0.1:<port>` or `[::1]:<port>`: reachable only from the node itself.
- No line for the port: the service is not running, or failed to bind (see
  [service-will-not-start](service-will-not-start.md)).

Find where the address comes from, and test the service locally:
```bash
sudo nginx -T | grep -E '^# configuration file|listen'
curl -s http://127.0.0.1/
```
A configuration file newer than the service's start is a latent change: it
takes effect at the next restart or reboot.
```bash
stat -c '%y' /etc/nginx/nginx.conf
systemctl show nginx -p ActiveEnterTimestamp
```

### 6. Check the Host Firewall (on the Destination)
Ubuntu:
```bash
sudo ufw status verbose
```
Check the default policy line (`deny (incoming)`) and that a rule allows the
port from the client's network.

Rocky:
```bash
sudo firewall-cmd --get-active-zones
sudo firewall-cmd --zone=<zone> --list-all
```
The first shows which zone holds which sources and interfaces; the client's
address must fall inside a source of the zone that allows the service. A
packet from a source listed in no zone falls through to the zone holding
`eth0`. Compare with the saved copy, which applies after a reboot:
```bash
sudo firewall-cmd --permanent --zone=<zone> --list-all
```

### 7. Check the Application-Layer Response
```bash
curl -v http://<name>/
for f in -4 -6 ''; do curl $f -s -o /dev/null -w '%{http_code} %{remote_ip}\n' http://<name>/; done
```
A `200` is not enough. Check that the content and the `Server` header belong
to the intended node, and that `remote_ip` is the address you expected: in
Incident 04 Ubuntu got `200` from its own nginx.

## Reading curl's Result
| Exit | curl's meaning | Usual cause in this lab | Next step |
| --- | --- | --- | --- |
| 6 | Could not resolve host | Name missing from DNS and `/etc/hosts` | 3 |
| 7 | Failed to connect, at once | Nothing listens on that address (the kernel's reset), or firewalld rejected it | 5, then 6 |
| 28 | Timed out | `ufw` dropped it; a missing route; or a rejection the client ignored (the control point, IPv6, firewalld) | 4, then 6 on the node |
| 0, wrong content | Another host answered | The name maps to the wrong address | `remote_ip`, then 3 |

From the client, a drop and an ignored rejection look the same. Step 6 is
read on the destination itself.

## Traps Seen in This Lab
- **`systemctl reload` exits 0 and keeps the old configuration** when nginx
  cannot open the new sockets. Confirm with `ss` and
  `sudo tail /var/log/nginx/error.log`, not the exit code. Moving from a
  loopback listener to the wildcard needs a `restart`.
- **A partial fix passes one family.** With an IPv4-only `/etc/hosts` line,
  `curl -6` works and plain `curl` still fails. Test `-4`, `-6` and plain.
- **The firewall is not always the cause.** An HTTP failure with SSH working
  looks like a firewall rule, but in Incident 04 it was the bind address.

## Validation
After a fix:
1. Repeat the failing check from the original source, over IPv4, IPv6 and
   plain, and check the content.
2. Confirm the listener with `ss` and that no firewall change was made, by
   diffing against a snapshot ([host firewall change](host-firewall-change.md)).
3. Run `make test-lab4` from the control point.

## Distribution-Specific Differences
- **Unmatched traffic:** `ufw` drops it, so the client times out (exit 28).
  firewalld's zones reject it, so the client usually fails at once (exit 7).
- **SSH:** Ubuntu 24.04's `ssh.socket` (systemd) opens port 22 and starts
  sshd on the first connection, so `ss -p` lists both `systemd` and `sshd` on
  Ubuntu's port 22. Rocky's sshd opens the port itself.
- **nginx configuration:** Ubuntu's server block is in
  `/etc/nginx/sites-enabled/default`, Rocky's in `/etc/nginx/nginx.conf`.
  `nginx -T` prints every file it read, with its name.
- **SELinux (Rocky):** a bind failing with `Permission denied` rather than
  `Address already in use` points to SELinux port labels (Lab 8).

## References
- [Incident 04: multi-layer connectivity failure](../incidents/04-multi-layer-connectivity-failure.md)
- [Network flows](../network-flows.md)
- `getent(1)`, `nsswitch.conf(5)`, `ip-route(8)`, `ss(8)`, `curl(1)`,
  `ufw(8)`, `firewall-cmd(1)`
