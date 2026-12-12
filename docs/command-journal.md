# Command Journal

## Evidence Handling

This journal contains short, sanitized observations rather than raw terminal
captures. On 2026-07-26, the facilitating agent created the Rocky environment,
performed the Lab 0 checks, wrote the initial test, and ran it. These actions are
not learner-performed evidence.

The following were deliberately removed or summarized:

- private IPv4 and IPv6 addresses
- runtime and machine identifiers
- local usernames and absolute host paths
- unrelated machine names and storage paths
- full Ubuntu unit names that could disclose the active learner incident (a
  current list was added on 2026-10-15, after Lab 1 was resolved)

## Lab 0 Baseline — 2026-07-26

### Runtime Inventory

| Node | Distribution | Release | Architecture | Runtime state |
| --- | --- | --- | --- | --- |
| `linux-ops-lab` | Ubuntu | 24.04.4 LTS | AArch64 | running |
| `linux-ops-rhel-01` | Rocky Linux | 9.8 | AArch64 | running |

The inventory also contained two unrelated machines. Before and after the
Rocky deletion/rebuild test, both retained their original running state,
distribution family, and architecture. Their names and addresses are omitted.

### Operating-System Baseline

| Observation | `linux-ops-lab` | `linux-ops-rhel-01` |
| --- | --- | --- |
| Kernel | `7.0.11-orbstack-00360-gc9bc4d96ac70` | same OrbStack kernel |
| Init / PID 1 | `systemd` | `systemd` |
| Root login shell | Bash | Bash |
| Effective CPU limit | 2 CPUs | 2 CPUs |
| Effective memory limit | 2 GiB | 2 GiB |
| Runtime storage allocation | 20 GiB | 20 GiB |
| Root filesystem | Btrfs on synthetic OrbStack storage | Btrfs on synthetic OrbStack storage |
| Package manager | APT | DNF |
| Time zone | `America/New_York` | `America/New_York` |
| Time synchronized | yes | yes |
| `systemd` health | degraded by the active Lab 1 condition | running |

The CPU controller reported `200000 100000`, which represents a two-CPU quota,
and the memory controller reported `2147483648` bytes. Guest-wide hardware and
filesystem counters exposed the shared OrbStack backing pool, so they were not
used as dedicated-resource evidence.

No dedicated data device has been attached. Raw block and mount output from the
integrated Ubuntu machine exposed unrelated host paths and was excluded. Storage
exercises must use an exact disposable target introduced for that lab.

### Network and Resolver Baseline

| Observation | `linux-ops-lab` | `linux-ops-rhel-01` |
| --- | --- | --- |
| Interfaces observed | 2 | 2 |
| Global addresses observed | 2 | 2 |
| IPv4 routes observed | 4 | 2 |
| Default route | present | present |
| Resolver entries | 1 | 1 |
| Distribution repository DNS | pass | pass |
| Distribution repository HTTPS | pass | pass |
| Private name resolution to peer | pass | pass |
| Private ICMP reachability to peer | pass | pass |

Addresses are intentionally omitted. These results prove the intended local and
outbound paths at the time of the test; they do not prove a guest firewall
policy or public-network isolation beyond the documented architecture.

### Enabled-Service Baseline

The Ubuntu node had 25 enabled service unit files. Safe observations included:

- `nginx.service`: enabled and failed, as reported in the open ticket
- `cron.service`: enabled and active
- `systemd-timesyncd.service`: enabled and inactive; runtime time
  synchronization still reported healthy

The remaining Ubuntu unit names were withheld from this learner-facing baseline
while the seeded incident was open, because one of them would have given it
away: `legacy-httpd.service`, the enabled Python maintenance server that held
TCP port 80 (see the [Lab 1 incident report](incidents/01-nginx-port-conflict.md)).
The full July list was not kept, so it cannot be restored.

**Added 2026-10-15**, after Lab 1 was resolved: on that date the Ubuntu node
had 26 enabled service unit files.

```text
console-setup.service
cron.service
dmesg.service
e2scrub_reap.service
getty@.service
keyboard-setup.service
networkd-dispatcher.service
nginx.service
rsyslog.service
setvtrgb.service
ssh.service
systemd-confext.service
systemd-network-generator.service
systemd-networkd-wait-online.service
systemd-networkd.service
systemd-pcrlock-file-system.service
systemd-pcrlock-firmware-code.service
systemd-pcrlock-firmware-config.service
systemd-pcrlock-machine-id.service
systemd-pcrlock-make-policy.service
systemd-pcrlock-secureboot-authority.service
systemd-pcrlock-secureboot-policy.service
systemd-sysext.service
systemd-timesyncd.service
ua-reboot-cmds.service
ubuntu-advantage.service
```

The records explain two changes since July: `legacy-httpd.service` was
disabled on 9 August and is inactive, with its unit file still installed, and
`ssh.service` was added when openssh-server was installed during the Lab 2
setup. Other differences cannot be traced without the July list. On the same
date, `nginx`, `ssh` and `cron` were enabled and active, and
`systemd-timesyncd` was enabled and inactive.

The Rocky node had 13 enabled service unit files:

```text
crond.service
dbus-broker.service
getty@.service
import-state.service
loadmodules.service
NetworkManager-dispatcher.service
NetworkManager-wait-online.service
NetworkManager.service
nis-domainname.service
rsyslog.service
selinux-autorelabel-mark.service
systemd-boot-update.service
systemd-network-generator.service
```

`NetworkManager.service` was active. SSH, host-firewall, and ongoing
time-service configuration remain future lab work and are not claimed.

## Disposal and Rebuild Check

The facilitating agent deleted only the empty `linux-ops-rhel-01` node, recreated
it from the documented command, reapplied the documented OrbStack compatibility
setting, and confirmed:

- Rocky returned to a running `systemd` state.
- The 2 CPU, 2 GiB memory, and 20 GiB storage settings were present.
- DNS, repository HTTPS, and private peer reachability passed.
- The unrelated machine inventory was unchanged.

The Ubuntu node was not deleted because doing so would remove the active seeded
incident. Full two-node teardown and rebuild remain untested.

## Automated Acceptance Runs

### Attempt 1

The first generated script stopped before completing because it used an
associative array unsupported by the macOS-provided Bash 3.2. The test was
changed to portable indexed-array logic before commit.

### Attempt 2

Command:

```bash
make test-lab0
```

Result:

```text
16 checks passed
1 check failed: linux-ops-lab systemd state was degraded rather than running
Lab 0 acceptance: FAIL
```

Shell syntax validation passed. ShellCheck was not installed on the control
host, so no ShellCheck result is claimed.

Lab 0 remains `attempted`. The failed health check is expected while the seeded
Lab 1 service incident is active, but it is not waived. After recovery, rerun
`make test-lab0`; Lab 0 can move to `completed` only if every check passes.

## Lab 2 Progress — 16 August and 4 September 2026

### Provenance

The facilitating agent reconstructed this section on 4 October 2026 from shell
history in the learner's own account on each node and on the control point,
plus the current system state. The trial-and-error sequence shows interactive
work at a terminal. Session dates use the nodes' New York time zone. The
learner's own account of these sessions is not yet recorded, and no transcript
of any guidance was found.

### What Was Done

| Task | `linux-ops-lab` (Ubuntu) | `linux-ops-rhel-01` (Rocky) |
| --- | --- | --- |
| Role groups | `deployers`, `auditors`, `sysops` | same |
| Users | `deployer`, `auditor`, `sysadmin` | same |
| Auditor log access | supplementary group `adm` | supplementary group `systemd-journal` |
| Administrator group | `sudo` | `wheel` |
| SSH server | installed and enabled during the session | `openssh-server` installed and enabled |
| Keys | one ED25519 key per role, generated on the control point; public keys written to each user's `authorized_keys` (directory 700, file 600) | same keys |
| sshd hardening | drop-in: no root login, no password or keyboard-interactive authentication, public keys on, `MaxAuthTries 3`, no X11 forwarding; `sshd -t` before reload | same |
| Sudo | `/etc/sudoers.d/50-deployer`: nginx reload, restart and `nginx -t` only, as root, no password; mode 0440; `visudo -cf` passed | same file |
| Web content directory | `/var/www/html` as `root:deployers`, mode 2775, access and default ACLs giving `deployers` rwx; `acl` package installed | same |

### Learning Notes from the History

- Ubuntu ships a system group called `operator`. Creating a user with that name
  failed with `useradd` exit code 9 because the matching group already existed.
  A second attempt with `-g operator` placed the account in that system group,
  so the account was removed and the role renamed `sysadmin`.
- On the control point, an early key login attempt to Ubuntu was followed by
  verbose SSH output and `sshd` journal checks, and then by installing and
  enabling `openssh-server`. The SSH server was missing at first.
- `setfacl` failed until the `acl` package was installed on Ubuntu; it was
  installed up front on Rocky.

### State Checked on 4 October 2026

These checks were run by the facilitating agent. They confirm setup, not learner
performance.

- `make test-all`: 22/22 checks passed (Lab 0: 17, Lab 1: 5).
- TCP port 22 accepted connections on both nodes from the control point.
- The key fingerprints in each `authorized_keys` matched the role's public key on
  the control point.
- Effective sshd settings on both nodes: `permitrootlogin no`,
  `passwordauthentication no`, `kbdinteractiveauthentication no`,
  `pubkeyauthentication yes`.
- nginx is not installed on Rocky, so the Rocky copy of the deployer sudo rule
  refers to a missing service.
- No successful key login after hardening was found in the history. It is the
  first check in [Ticket 02](tickets/02-identity-and-access.md#session-plan).

## Lab 2 Session 1, Part 1 — 2026-10-06

Guided session. The learner ran the commands below; the facilitator explained
each concept and command first.

### What Was Done

- The learner's first key login as `deployer` to Ubuntu, using its OrbStack
  name, was refused: the host key the server presented did not match the key
  the control point had saved for that name.
- The learner compared three fingerprints: the key the server presented, the
  key saved on the control point, and the key read inside the node through the
  OrbStack console. The presented key and the key on the node matched; the
  saved entry was the odd one out.
- Listing the saved fingerprints showed that the entry for Ubuntu's IP address,
  saved in August, matches today's key, so the server's key has not changed.
  The stale fingerprint was saved under three different OrbStack names,
  including both lab nodes.
- The learner proposed that OrbStack itself answers SSH. `ssh-keyscan` against
  OrbStack's built-in SSH server on the control point returned the same
  fingerprint, which confirmed it.
- The learner removed the stale entry with `ssh-keygen -R`, reconnected,
  accepted the verified key and logged in. `id` showed `deployer` in its private
  group and `deployers`, and in no administrator group.
- The SSH unit's journal on Ubuntu showed `Accepted publickey` lines that name
  the deployer key's fingerprint.

### What the Learner Explained

- The saved entry is stale because two independent channels, the network and
  the console, agree on the server's key.
- Two hypotheses for the stale entry: the server's SSH changed, or the IP and
  the name give different fingerprints. The evidence ruled out the first and
  refined the second: each name or address has its own saved entry, and in
  August the name reached a different SSH server.
- OrbStack runs an SSH server of its own, "like a jump host".
- The `deployer` group is the private group created with the account.

### Corrections and Explanations

- The console check is trustworthy because it does not depend on the network
  path or the name under suspicion, not because it is absolute.
- `StrictHostKeyChecking=no`, used on the command line in August, saves an
  unknown host key without asking and still connects when a key has changed
  (only password login is disabled). That is how OrbStack's key was saved for
  the node names, and why the mismatch went unnoticed. The history suggests the
  learner then switched to the IP address. `accept-new` is the safer setting for
  scripts. Client settings come from the command line, then the user's file,
  then the system file, and the first value wins; `ssh -G` prints the result.
- A jump host passes you on to a target whose own host key you still verify;
  OrbStack's server is itself the endpoint.
- `deployers` is the role group that owns the web directory, and `deployer`
  gets its nginx rights only from the sudoers include file. The facilitator
  explained this; the learner will restate it next session.
- One login failed with `Connection closed` after a long pause at the host-key
  prompt, and the server log showed nothing. The most likely cause is
  `LoginGraceTime` (120 seconds on this node): sshd drops a connection that has
  not authenticated in time, and Ubuntu's fix for CVE-2024-6387 removed the log
  message for that timeout. A second login the learner ran from another
  terminal explains the extra journal entry and a duplicate, correct
  known-hosts line. The timeout was not reproduced.

### Facilitator Checks

The facilitator located the role keys on the control point, checked that both
node names resolve, mapped the saved host-key fingerprints before guiding the
investigation, confirmed OrbStack's SSH listener, and read the effective
`LoginGraceTime` and the installed openssh-server changelog on Ubuntu. These are
setup checks, not learner evidence.

### Next

Session 1, part 2: repeat the host-key check and fix for Rocky's OrbStack name,
whose saved key is still OrbStack's; log in as `auditor` and `sysadmin` on
Ubuntu and as all three roles on Rocky; show that password and root logins are
refused; read the effective sshd settings with `sshd -T`. Optionally, reproduce
the grace-time failure with a quick-answer control.

## Lab 2 Session 1, Part 2 — 2026-10-10

Guided session. The learner ran the commands below; the facilitator explained
each concept and command first.

### What Was Done

- A key login as `deployer` to Rocky's OrbStack name was refused with a
  changed-host-key warning that pointed at the stale saved entry.
- The learner compared three fingerprints: the key the server presented, the
  key read inside Rocky through the OrbStack console, and the key saved on the
  control point. The first two matched. `ssh-keyscan` against OrbStack's own
  SSH server showed that the saved entry was OrbStack's key, as on Ubuntu.
- The learner removed the entry with `ssh-keygen -R`, checked the new
  fingerprint before accepting it and logged in. ssh also reported that the
  same key was already saved under Rocky's address.
- Key logins as `auditor` and `sysadmin` succeeded on both nodes, so every role
  has now logged in with its own key on both nodes. `id` showed:

  | Role | Ubuntu groups | Rocky groups |
  | --- | --- | --- |
  | `deployer` | `deployer`, `deployers` | `deployer`, `deployers` |
  | `auditor` | `auditor`, `adm`, `auditors` | `auditor`, `systemd-journal`, `auditors` |
  | `sysadmin` | `sysadmin`, `sudo`, `sysops` | `sysadmin`, `wheel`, `sysops` |

- `sysadmin` has UID 1003 on Ubuntu and 1002 on Rocky. The other role UIDs and
  all role group GIDs match.
- A login with public keys turned off on the client was refused on both nodes
  without a password prompt. Ubuntu offered only `publickey`; Rocky also
  offered `gssapi-keyex` and `gssapi-with-mic`.
- The learner traced the GSSAPI methods to Red Hat's own drop-in,
  `50-redhat.conf`, which sets `GSSAPIAuthentication yes` and also
  `X11Forwarding yes`, the opposite of our hardening file.
- `sshd -T` on both nodes: root login, password and keyboard-interactive
  authentication off, public keys on, `MaxAuthTries 3` and X11 forwarding off.
  The only difference is `gssapiauthentication`: `no` on Ubuntu, `yes` on Rocky.
- A root login attempt on Rocky, offering the `sysadmin` key, ended with `Too
  many authentication failures`. `ssh -v` showed the client offering two
  personal keys from the password manager's SSH agent before the lab key named
  with `-i`.

### What the Learner Explained

- The presented key and the console key agree, so the saved entry is wrong. In
  August the name reached OrbStack's SSH server; today it reaches Rocky's sshd.
- It is safe to log in through OrbStack's forwarding address because the
  fingerprint matches Rocky's real sshd.
- Ubuntu gives log access through `adm` and admin rights through `sudo`; Rocky
  uses `systemd-journal` and `wheel`.
- The `sysadmin` UID differs between the nodes, and Linux records numbers, not
  names, on files.
- sshd keeps the first value it reads for each setting, and `50-hardening.conf`
  sorts before `50-redhat.conf`, so our values win.
- With two agent keys before the lab key and `MaxAuthTries 3`, one more agent
  key would break every lab login.
- The root refusal does not confirm `PermitRootLogin no`, because root would be
  refused anyway.

### Corrections and Explanations

- The sudo rule names the user `deployer`, not the group. A sudoers group is
  written `%deployers`. A second member of `deployers` could write web content
  but not reload nginx. Which of the two is intended is for session 2 and the
  permission matrix.
- The learner first predicted that OrbStack's server answers the name today.
  The evidence showed the reverse: OrbStack's key was saved in August and
  Rocky's sshd answers now.
- A matching fingerprint is trustworthy because only the holder of the private
  host key can sign the key exchange; a forwarder can pass the connection on
  but cannot make that signature, and sees only encrypted traffic.
- The default `StrictHostKeyChecking ask` prompts only for unknown hosts. For a
  changed key it always refuses, and the message still says "strict checking".
- `ChallengeResponseAuthentication` is the old name for
  `KbdInteractiveAuthentication`, so Red Hat's `no` agrees with ours.
- sshd reads included files in alphabetical order at the `Include` line, and
  most settings keep the first value. Our `X11Forwarding no` wins only because
  `h` sorts before `r`. A `90-` or `99-` name, common advice for tools where the
  last value wins, would let the vendor value through, and `sshd -t` would not
  notice. Ubuntu cloud images that ship `50-cloud-init.conf` with password
  authentication on are a real example.
- `sshd -T` prints lowercase names, so `grep X11` found nothing.
- The root key was refused because the key is authorized for `sysadmin`, not
  root; sshd checks the target user's `authorized_keys`. The three failures
  reached `MaxAuthTries 3`.
- Every lab login so far succeeded on its third and last allowed attempt.
  `IdentitiesOnly yes` makes the client offer only the named key.

### Facilitator Checks

The facilitator confirmed the setup state, read the sudoers rule, role UIDs and
GIDs, the sshd drop-ins and effective settings on both nodes, log file
permissions and journal storage, root's SSH and password state, name
resolution for the OrbStack names, sshd's log for the root attempt, and the
client's effective agent settings. These are setup checks, not learner
evidence. Findings:

- Root has no `authorized_keys` and a locked password on both nodes.
- On Rocky, `/var/log/secure` and `/var/log/messages` are readable by root only,
  and the journal is kept in memory, so it does not survive a reboot. On
  Ubuntu, `adm` can read `auth.log`, `syslog` and the journal.
- The OrbStack names resolve to an OrbStack forwarding address, not to the
  nodes' own addresses.
- Unverified hypothesis for the stale keys: sshd was not installed on the nodes
  at first, so OrbStack's own SSH server may have answered the names then.

### Next

Session 1, part 3: decide how the client should offer only the lab key; prove
`PermitRootLogin no` by authorizing a key for root temporarily, reading sshd's
reason and removing the key; and make one planned sshd change on both nodes:
rename the hardening drop-in so it sorts first by design, and decide
`GSSAPIAuthentication`. Validate with `sshd -t`, reload, confirm with `sshd -T`
and re-test a login, with the console path open. Then session 2, the sudo
boundary.

## Lab 2 Session 1, Part 3 — 2026-10-10

Guided session. The learner ran the commands below; the facilitator explained
each concept and command first.

### What Was Done

- `ssh -G` for a lab name showed `identitiesonly no`, the password manager's
  agent for every host, and ssh's five default key files. None of them is a lab
  key.
- The learner added a `Host` block for the two lab names to the control point's
  SSH client configuration, above `Host *`: `IdentityFile` points at the lab key
  named after the remote user (`id_%r`), and `IdentitiesOnly yes`. With no `-i`,
  `deployer` on Ubuntu and `auditor` on Rocky each offered one key, their own,
  and logged in on the first attempt.
- To test `PermitRootLogin` on its own, the learner made a temporary ED25519
  key and authorized it for root on both nodes through the OrbStack console. A
  root login reported `Server accepts key`, then `Permission denied
  (publickey)`. Read as `auditor`, sshd's journal on both nodes showed `ROOT
  LOGIN REFUSED` twice, once tagged `[preauth]`, and then the client closing
  the connection.
- The learner removed root's `authorized_keys` on both nodes and deleted the
  temporary key pair. Root's `.ssh` is empty again on both nodes.
- On both nodes the learner copied the hardening drop-in to root's home,
  renamed it `10-hardening.conf`, added `GSSAPIAuthentication no`, ran
  `sshd -t`, previewed the result with `sshd -T` and reloaded sshd. Key logins
  still worked. With public keys turned off on the client, Rocky now offers
  only `publickey`, as Ubuntu already did. The two files have the same SHA-256
  checksum.

Effective settings on both nodes afterwards: root login and password,
keyboard-interactive and GSSAPI authentication off; public keys on;
`MaxAuthTries 3`; X11 forwarding off.

### What the Learner Explained

- The client now offers only the key that matches the account it logs in as,
  instead of the agent's keys and the default files in turn, so it no longer
  runs into `MaxAuthTries`.
- Last session's root refusal never reached the root rule. This time a key
  was authorized for root and offered on its own, so nothing but
  `PermitRootLogin no` was left to refuse it.
- Predicted that turning off GSSAPI would leave only `publickey` in the
  refusal message, which it did.
- `10-` is easier to reason about than letter order and sorts before the
  vendors' `50-` files.

### Corrections and Explanations

- The learner asked whether ssh would try the lab keys after the agent's keys.
  It would not: ssh offers the agent's keys and the files on its identity list,
  and does not search folders. Without `-i`, the lab keys were never offered.
- `MaxAuthTries` still counts attempts. A lab login now uses one of three, and
  adding keys to the agent cannot change that.
- The first prediction was that the client would be told root login is not
  permitted. An SSH refusal lists only the methods that can continue; the
  reason goes to the server's log, so a client cannot learn which rule stopped
  it.
- Last session, two things stood before the root rule: the attempt limit and
  the lack of any key authorized for root. The second would have refused root
  even with unlimited attempts.
- `[preauth]` marks lines from sshd's unprivileged pre-authentication process.
  The privileged monitor checks the root rule again itself, so each check logs
  a refusal. On Rocky, OpenSSH 9.9 logs these as `sshd-session`, the
  per-connection program split out in OpenSSH 9.8.
- `sshd -T` reads the files on disk, so it previews the next reload. Only a new
  login tests the running daemon.
- `10-` still loses to any file that sorts before it, and `sshd -t` would not
  notice. After package updates, list the drop-in folder and read `sshd -T`.
- The client configuration was edited without the planned backup. Undoing it
  would have meant deleting the three added lines. The server files were
  backed up before the sshd change.

### Facilitator Checks

The facilitator checked the client block's placement, the temporary key and
root's `authorized_keys` before and after the test, the drop-in folders and
backups, `sshd -t` on Rocky before its reload, sshd's journal on both nodes,
and the refusal method lists from its own client. These are setup checks, not
learner evidence. Finding:

- SELinux is disabled on the Rocky node. Lab 8 and the planned final test
  suite expect it to be enforcing, so the Rocky environment needs a decision
  before Lab 8.

### Next

Session 2: the sudo boundary. For each role, try what sudo allows and what it
refuses, and find where each node logs the refusals. Decide whether the sudo
rule should name the user `deployer` or the group `deployers`.

## Lab 2 Session 2, Part 1 — 2026-10-12

Guided session on Ubuntu. The learner ran the commands below, working in the
Terminal panel; the facilitator explained each concept and command first.

### What Was Done

- As `deployer`, `sudo -l` listed exactly the three commands in the rule file,
  and the defaults that apply to every sudo call, including `secure_path`. It
  needed no password, because the deployer has a `NOPASSWD` rule.
- Before testing, the learner predicted that of `nginx -t`,
  `systemctl reload nginx.service`, `systemctl status nginx` and
  `systemctl stop nginx`, sudo would allow only the first. `systemctl status`
  run without sudo worked, but printed no log lines, because the deployer cannot
  read the journal.
- With `sudo -n`, `nginx -t` and `systemctl reload nginx` ran.
  `reload nginx.service` and `stop nginx` printed only
  `a password is required`.
- Read as `auditor`, sudo's journal showed each allowed command with its full
  path, followed by a PAM session for root. The two `-n` refusals left no entry
  in the journal or in `auth.log`. A later `sudo systemctl stop nginx` without
  `-n`, cancelled at the password prompt, was logged as a PAM authentication
  failure followed by `command not allowed`.
- As `auditor`, `sudo -n -l` and `sudo -n systemctl restart nginx` both printed
  `a password is required`. An interactive `sudo -l`, cancelled at the prompt,
  was logged as `command not allowed` with `COMMAND=list`.
  `systemctl restart nginx` without sudo was refused with `Access denied`.
- As `sysadmin`, `sudo -n whoami` printed `a password is required`, and
  `passwd -S` showed the password locked (`L`) since the August setup. The
  sysadmin's group rule allows every command, but asks for a password that can
  never match, so the full administrator had no root access.
- The learner chose to give `sysadmin` a password. They generated it and stored
  it in their password manager, set it as root through the OrbStack console,
  and `passwd -S` then showed `P`. `sudo -n whoami` still asked for a password;
  `sudo whoami` asked for it and printed `root`; a second `sudo -n whoami`
  printed `root` without asking. With public keys turned off on the client, SSH
  still refused `sysadmin` with `Permission denied (publickey)`.

### What the Learner Explained

- `reload nginx.service` is refused because to sudo it is a different command
  from the one in the rule, although systemd treats both the same.
- Predicted that the log would record the real reason, that the command is not
  allowed, rather than the `a password is required` the user saw. It did, for
  the attempt without `-n`.
- `sysadmin` could not do its job: it is in the `sudo` group, but the password
  that group's rule asks for is locked.
- Compared three fixes. A password means an attacker needs both the SSH key and
  the password, at the cost of one more secret to manage. A `NOPASSWD` rule is
  easier to work with, but weaker. Leaving it would keep the administrator
  unable to administer.
- The second `sudo -n whoami` worked because sudo remembers a recent successful
  authentication for a while.
- SSH still refuses the new password because the server allows only
  `publickey`.

### Corrections and Explanations

- A sudoers rule reads: who, on which host, as whom, an optional tag such as
  `NOPASSWD:`, then the commands. When a command is listed with arguments,
  sudo requires exactly those arguments.
- sudo looks commands up in `secure_path`, not in the user's `PATH`, so a
  user's own program named `nginx` cannot be run as root by this rule. The log
  shows the full path sudo found.
- With `-n`, `a password is required` names the step where sudo stopped, not the
  rule's verdict. Without `-n`, sudo asks for the password before it reveals a
  refusal, so the rules cannot be mapped without authenticating.
- On this sudo version (1.9.15), refused `sudo -n` attempts left no log entry,
  while a `-n` attempt at an allowed command that still needed a password was
  logged as `a password is required`. Tests can rely on `sudo -n` failing, but
  not on the log recording `-n` refusals.
- Listing rules is itself a sudo request. It needs authentication unless the
  user has a `NOPASSWD` rule, which is why the auditor could not list.
- Groups give standing read access, such as the auditor reading logs through
  `adm`; sudo gives individual actions as root. A role that only reads needs no
  sudo rule.
- A locked password (`L`) is neither an empty password (`NP`) nor a locked
  account. Key logins still work; only things that check the password, such as
  sudo, `su` and the console login, are blocked.
- sudo does not cache the password. It keeps a record of the last successful
  authentication, per user and terminal, for 15 minutes by default. The record
  lives under `/run`, so a reboot or `sudo -k` removes it. The log line looks
  the same whether a password was typed or the record was reused.

### Facilitator Checks

The facilitator read the sudoers files, the role groups and password states,
the sudo versions and journal storage on both nodes; whether nginx and polkit
are installed; sudo's entries in the journal and `auth.log` on Ubuntu, as
root; sudo's timestamp records; and `sysadmin`'s password state after the
change. These are setup checks, not learner evidence. Findings:

- polkit is not installed on either node, so systemd lets only root manage
  services. If it were installed later, its rules could grant service control
  outside the sudoers files.
- Before today, all three role passwords were locked on both nodes.
  `sysadmin`'s password on Rocky still is.
- On Rocky, the deployer's rule names `/usr/sbin/nginx`, which does not exist.

### Next

Session 2, part 2, on Rocky: give `sysadmin` a password the same way; repeat
the deployer and auditor tests on Rocky's newer sudo (1.9.17) and compare what
it logs and where, given that `/var/log/secure` is root-only and the journal is
kept in memory; and see what the deployer's rule does without nginx. Decide
whether the sudo rule should name the user `deployer` or the group `deployers`.

## Lab 2 Session 2, Part 2 — 2026-10-13

Guided session on Rocky. The learner ran the commands below in the Terminal
panel; the facilitator explained each concept and command first.

### What Was Done

- From the console, `passwd -S sysadmin` showed the password locked (`LK`), as
  the learner predicted, and `id` and `/etc/sudoers` showed that `sysadmin`'s
  sudo rights come from `%wheel ALL=(ALL) ALL`, also as predicted. Its role
  group `sysops` appears in no sudo rule.
- The learner set `sysadmin`'s password as root from the console. Rocky's PAM
  warned that it failed a dictionary check but, because root set it, still
  accepted it. `passwd -S` then showed `PS` with `SHA512 crypt`.
- Over `ssh -t`, as `sysadmin`: `sudo -n whoami` printed
  `a password is required`; `sudo whoami` showed sudo's first-use lecture,
  asked for the password and printed `root`; a second `sudo -n whoami` printed
  `root` without asking.
- As `deployer`, with `sudo -n` and the exit status printed after each:
  `nginx -t` printed `a password is required` and exited 1;
  `systemctl reload nginx` ran and failed with
  `Unit nginx.service not found`, exit 5; `systemctl stop nginx` printed
  `a password is required` and exited 1.
- As `auditor`, `tail /var/log/secure` was refused. `journalctl -t sudo`
  showed `sysadmin`'s commands, the allowed reload, and `sysadmin`'s first `-n`
  attempt as `a password is required`. Neither of the deployer's `-n`
  refusals was logged.
- A `sudo systemctl stop nginx` as `deployer` without `-n`, cancelled at the
  password prompt, printed `a password is required`. The journal logged two
  PAM authentication lines and then `command not allowed`.

### What the Learner Explained

- From the exit codes: sudo stopped `nginx -t` and `stop` (exit 1), while
  `reload` was allowed and `systemctl` itself failed (exit 5).
- Predicted that sudo would allow the nginx commands and that they would then
  not be found. That held for `reload`, but not for `nginx -t` (see below).
- Chose to make the sudo rule name the group `deployers` instead of the user
  `deployer`: deploying is a role, so every deployer should be able to reload
  nginx, not just one named account.

### Corrections and Explanations

- `wheel` is the Red Hat-family group for full sudo, where Ubuntu uses `sudo`.
  Rocky's `passwd -S` writes the state as `LK` or `PS` with a description;
  Ubuntu's writes `L` or `P`.
- Rocky's password changes go through `pam_pwquality`, which checks the new
  password against a dictionary. As root its verdict is only a warning; a user
  changing their own password would be refused. Ubuntu's `pam_unix` only does
  the lighter `obscure` check. A passphrase made of random words fails the
  dictionary check while still being strong.
- Rocky's `passwd -S` showed the change date a day early. The shadow file
  stores the day in UTC; `passwd -S` turns it into midnight UTC and prints it in
  the node's time zone, which is behind UTC. `chage -l` showed the right day.
- sudo matches a rule against a real file. The rule names `/usr/sbin/nginx`,
  which does not exist on Rocky, so `nginx -t` matched no rule and sudo asked
  for a password. The rule is dormant, not broken: anything later placed at
  that path could be run as root with `-t`.
- An exit status of 1 with a message starting `sudo:` means sudo did not run
  the command. Any other status came from the program sudo ran.
- Rocky's sudo 1.9.17 logs like Ubuntu's 1.9.15: `-n` refusals leave no entry,
  and a `-n` attempt at an allowed command that needs a password is logged as
  `a password is required`. Refusals typed without `-n` are logged as
  `command not allowed`. Tests can rely on `sudo -n` failing on both nodes, but
  not on the log recording it.
- The auditor reads logs through `adm` on Ubuntu and through
  `systemd-journal` on Rocky. On Rocky, the copy that survives a reboot,
  `/var/log/secure`, is root-only, and the journal the auditor can read is kept
  only in memory, so the auditor loses all history at each reboot.
- On Rocky `/bin` is a link to `/usr/bin`, and `secure_path` lists `/bin`
  first. A refused command is logged with the path sudo found
  (`/bin/systemctl`); an allowed one with the path in the rule
  (`/usr/bin/systemctl`). Search logs by the program's base name.
- In a log, a lower process ID does not mean an earlier command. bash runs the
  last command of a `-c` string in its own process, so that sudo kept the
  shell's older ID.
- An entry from a session without a terminal has no `TTY=` field, and PAM
  could not name the user (`by (uid=1000)`).

### Facilitator Checks

The facilitator read, on Rocky, the role password states, the sudoers files,
the sudo version, the role groups, journal storage, rsyslog's rule for
`/var/log/secure`, the PAM password stack and the password hash type; on
Ubuntu, the hash type, the PAM password stack, the auditor's groups and
`secure_path`; and on Rocky, the `/bin` link and the inode of `systemctl`
under both names. These are setup checks, not learner evidence. Findings:

- Ubuntu stores `sysadmin`'s password with yescrypt and Rocky with SHA-512.
- `deployer` and `auditor` passwords remain locked on both nodes. That fits
  their roles: the deployer's rule needs no password and the auditor has no
  sudo rule.

### Next

Session 3 starts by changing the deployer rule to `%deployers` on both nodes
with `visudo`, checking it with `visudo -cf`, and repeating the allowed and
refused tests, including that a user outside the group is refused. Then the
deployment itself, and a decision on Rocky's web role. The auditor's lost log
history on Rocky goes into the permission matrix.

## Lab 2 Session 3, Part 1 — 2026-10-14

Guided session on Ubuntu. The learner ran the commands below in the Terminal
panel; the facilitator explained each concept and command first.

### What Was Done

- Decided that Rocky becomes a web node too, with nginx serving
  `/var/www/html`, so that the deployer role means the same on both nodes.
- Listed every active sudo rule by filtering comments, `Defaults` and blank
  lines out of `/etc/sudoers` and `/etc/sudoers.d/*`, then looked up each name
  with `getent`. Two rules name nobody: `%admin ALL=(ALL) ALL` in
  `/etc/sudoers` (there is no `admin` group) and
  `ubuntu ALL=(ALL) NOPASSWD:ALL` in the image's `90-incus` file (there is no
  `ubuntu` user).
- Created a temporary user, `deploytest`, whose only extra group is
  `deployers`. Before the change, its `sudo -n systemctl reload nginx` printed
  `a password is required` and exited 1.
- Backed up the rule file to root's home and changed `deployer` to
  `%deployers` with `visudo -f`. `visudo -c` parsed all five files, the file
  kept mode 0440 and owner root, and `diff` against the backup showed the one
  changed line.
- After the change, the reload exited 0 for `deploytest` and `deployer`;
  `auditor` was still refused (exit 1). `deploytest`'s
  `sudo -n systemctl stop nginx` was refused (exit 1).
- `userdel -r deploytest` refused: the user's `systemd --user` manager was
  still running. `loginctl list-users` showed lingering on for root, OrbStack's
  default user, `deployer`, `auditor` and `deploytest`, but not `sysadmin`.
  After `loginctl disable-linger deploytest` the manager stopped, and
  `userdel -r` removed the account, its home and its private group.

### What the Learner Explained

- The `%admin` and `ubuntu` rules match nobody today. The `ubuntu` rule is the
  more dangerous: an account created later under that name would get root with
  no password.
- Predicted that `deploytest` would be refused before the change. It was,
  though with `a password is required` rather than a "not in sudoers" message.
- Predicted that `%deployer`, without the `s`, would pass `visudo` and match
  only `deployer`, through its own group.
- `deploytest` is named in no sudoers file, so only its membership of
  `deployers` could have let it run the reload.
- The lingering accounts are the ones reached with `orb -u`; `sysadmin` has
  only been reached over SSH.

### Corrections and Explanations

- A test proves a change only if its result would differ without the change.
  `deployer` and `auditor` get the same results under both forms of the rule;
  only a member of `deployers` other than `deployer` flips from refused to
  allowed.
- sudo authenticates before it says whether a command is allowed. With `-n` it
  cannot ask, so a user with no matching rule sees `a password is required`,
  the same as a user whose rule needs a password. The exit status 1 and the
  `sudo:` prefix show that sudo stopped the command.
- A rule that names a user, group or file that does not exist is a dormant
  grant: it does nothing until something with that name appears. This is the
  same pattern as Rocky's `/usr/sbin/nginx -t` (13 October). The `ubuntu` and
  `%admin` rules are left in place for the permission matrix.
- `visudo` checks grammar, not intent: `%deployer` is valid and names
  `deployer`'s private group.
- A user's primary group is the group ID in `/etc/passwd`, and `/etc/group`
  does not list the user as a member of it, so `getent group deployer` shows
  an empty member list. To see who a `%group` rule covers, check both files or
  run `id` for each user. The learner's first `getent group deployer` ran on
  the control point, without `orb -m`.
- sudo reads every file in `/etc/sudoers.d` whose name has no `.` and does not
  end in `~`, so a backup kept there could stay live. Backups go to root's
  home.
- sudo reads its files on every run, so a rule change needs no reload.
- `userdel` refuses while a user still has processes, so that nothing is left
  running under a user ID with no name, which a later account could reuse. A
  lingering user's manager runs with no session and starts at boot, so
  offboarding must end sessions and lingering before deleting the account.
- The refused `stop` shows that the change did not widen the rule. Test what
  should work and what should not.

### Facilitator Checks

The facilitator read, on both nodes, the sudoers files and their order, the
role groups, the web directory and its ACLs, the available editors and
`firewalld`'s state; on Ubuntu, the edited rule and its backup, the temporary
user's processes and the lingering marker files; and confirmed with a
throwaway account that `loginctl disable-linger` alone stops a user's manager.
These are setup checks, not learner evidence. Findings:

- `orb -u <user>` turns on lingering for that user each time it runs, so the
  OrbStack console leaves a user manager running for `deployer` and `auditor`
  on Ubuntu. A real server would not have this.
- Neither node has nano: `visudo` opens vim on Ubuntu and vi on Rocky.
  `firewalld` is inactive on Rocky, and nginx 1.20 is available there from
  AppStream.

### Next

Part 2 on Rocky: install nginx as `sysadmin`, point it at `/var/www/html`,
switch the rule to `%deployers` and repeat the tests. Then part 3: publish a
page as `deployer` on both nodes.

## Lab 2 Session 3, Part 2 — 2026-10-14

Guided session on Rocky. The learner ran the commands below in the Terminal
panel, doing the administration as `sysadmin` over SSH with sudo; the
facilitator explained each concept and command first.

### What Was Done

- As `sysadmin`, `sudo dnf install -y nginx` installed nginx 1.20 from
  AppStream. Afterwards the service was `disabled` and `inactive`. Its
  configuration runs the workers as `nginx`, serves `/usr/share/nginx/html`,
  which holds Rocky's test page, and keeps the default server block inside
  `nginx.conf`; `conf.d` is empty.
- Changed the server block's `root` to `/var/www/html` with `sudoedit`.
  `rpm -V nginx-core` then listed `nginx.conf` as a changed configuration file
  (`S.5....T.  c`). `sudo nginx -t` passed, `sudo systemctl enable --now nginx`
  enabled and started the service, and `curl -sI http://localhost/` returned
  `403 Forbidden`.
- Created a temporary user, `deploytest`, in `deployers`. Before the change,
  its `sudo -n systemctl reload nginx` printed `a password is required` and
  exited 1.
- Backed up the rule file to root's home and changed `deployer` to
  `%deployers` with `sudo visudo -f`. `visudo -c` parsed all three files, the
  file kept mode 0440 and owner root, and `diff` showed the one changed line.
- After the change, `deploytest`'s reload exited 0 and its `stop` was refused
  (exit 1). Over SSH, `deployer`'s reload exited 0 and `auditor`'s was refused
  (exit 1).
- Removed `deploytest` with `loginctl disable-linger` and `userdel -r`.
- As `auditor`, `journalctl -t sudo` listed each of `sysadmin`'s commands, from
  the install to the `userdel`, with its terminal, working directory, target
  user and full command line.

### What the Learner Explained

- From `systemctl`, Rocky's nginx was not running after the install.
- Predicted 404 for the empty folder; it was 403 (see below).
- Predicted that `deployer`'s reload, which exited 5 on 13 October, would now
  exit 0. It did.
- Working as `sysadmin` gives accountability: each sudo line names who ran the
  command.

### Corrections and Explanations

- Ubuntu packages start and enable a service when it is installed. Red
  Hat-family packages leave it stopped and disabled until an administrator
  enables it.
- Ubuntu runs nginx as `www-data` and keeps its site in
  `sites-enabled/default`; Rocky runs it as `nginx` and keeps the default
  server in `nginx.conf`. Both now serve `/var/www/html`.
- `sudoedit` edits a temporary copy as the calling user and copies it back as
  root, so the editor never runs as root.
- `rpm -V` compares installed files with the package: `S`, `5` and `T` mean
  size, checksum and modification time differ, and `c` marks a configuration
  file. Run without sudo, it reported nginx's private `/var/lib/nginx/tmp` as
  missing because it could not look inside; that line was a false alarm. The
  log files appeared once nginx had created them, marked `g` for files the
  package declares but does not ship.
- A request for a folder that has no index file, with directory listing off,
  returns 403, not 404, and nginx's error log says
  `directory index of "/var/www/html/" is forbidden`. A 403 is not on its own
  evidence of a file-permission problem.
- With nginx installed, `/usr/sbin/nginx` exists on Rocky, so the rule's
  `nginx -t`, dormant since September, is now live, as intended.
- The learner first said every console change would be logged as root. Root
  needs no sudo, so sudo logs nothing at all: a console change carries no name.
- `deployer` and `auditor` were tested over SSH rather than through the
  console, which would have turned on lingering for them on Rocky too.

### Facilitator Checks

The facilitator read Rocky's nginx package files and default page, the edited
`root` line, the service state, nginx's error log, the edited rule and its
backup, and, after cleanup, the lingering markers, home directories and
groups. These are setup checks, not learner evidence. Findings:

- `nginx.conf` was edited without a backup copy, because the facilitator's
  step left one out. `rpm -V` shows that it changed; the change is one line.
  The `nginx.conf.default` beside it is upstream nginx's sample, not Rocky's
  original, so it is not a backup.
- Lingering on Rocky is still limited to root and OrbStack's default user.

### Next

Part 3: as `deployer`, publish a page on both nodes; check the inherited group
and ACL; reload nginx and fetch the page. Then session 4, the permission
matrix.

## Lab 2 Session 3, Part 3 — 2026-10-15

Guided session on both nodes. The learner ran the commands below as `deployer`
over SSH from the control point's own terminal; the facilitator explained each
concept and command first and confirmed each result on the nodes.

### What Was Done

- On Rocky, read `deployer`'s umask, `0022`, and the web directory:
  `drwxrwsr-x+`, owner root, group `deployers`, with access and default ACL
  entries giving `deployers` read, write and execute.
- On Rocky, wrote `index.html` with a shell redirect. It came out
  `-rw-rw-r--+`, owner `deployer`, group `deployers`. `getfacl` showed
  `group::rwx` and `group:deployers:rwx`, each marked `#effective:rw-`, with
  `mask::rw-` and `other::r--`.
- Fetched `/` from the control point with `curl -i`: `200`, where it had been
  `403` while the directory was empty. nginx's main process was the one started
  on 14 October, so the page was served without a reload.
- On Ubuntu, `deployer`'s umask printed `0002`. Overwrote the existing
  `index.html` and ran `sudo -n systemctl restart nginx`, which exited 0 and was
  logged by sudo under `deployer`. The file kept its owner, group, mode and
  ACL, and `curl` returned the new page with `200`.

### What the Learner Explained

- Predicted `rwxr-xr-x` for the new file from the umask, then `rwxrwxr-x` from
  the ACL. It was `rw-rw-r--` (see below).
- nginx's workers are not in `deployers`, so they read the page through the
  `other` entry.
- Expected the page to be served without a reload. It was.
- A deployer would need `restart` if nginx crashed.
- The umask is not used when the directory has a default ACL.
- Expected the overwrite to leave the file unchanged because the default ACL
  had not changed. The result was right; the reason is below.
- The setgid bit keeps permissions predictable: a deployer whose primary group
  is different still creates pages in the `deployers` group.
- Found the ACL mask rules complicated.

### Corrections and Explanations

- The umask removes bits from the mode a program asks for. Shell redirects,
  editors and `touch` ask for `rw-rw-rw-`; `mkdir` asks for `rwxrwxrwx`. So
  `0022` gives a new file `rw-r--r--` and a new directory `rwxr-xr-x`. It is
  the shell, not `echo`, that creates the file. Running `umask 000` before
  creating a file and a directory shows what each program asks for.
- In a directory with a default ACL, the umask is not applied to new files.
  The default ACL caps the requested mode and cannot add execute, so a new page
  is `rw-rw-r--`, not `rwxrwxr-x`. Pages should not be executable; the
  directory's `x` lets nginx enter it.
- The `mask::` entry limits every group-class entry: the owning group and any
  named users or groups. `getfacl` marks an entry the mask cuts with
  `#effective:`. On a file with an ACL, the group column of `ls -l` shows the
  mask, and `chmod g-w` lowers the mask, taking write from every group entry,
  `deployers` included. Use `setfacl` on such files.
- A default ACL is copied only when a file is created. Overwriting with `>`
  keeps the same file, so its owner, group, mode and ACL stay as they were, and
  changing a default ACL later does not touch existing files.
- nginx opens the file on every request, so new content needs no reload.
  `reload` re-reads nginx's configuration, which `deployer` cannot edit.
- Without the default ACL, a page written on Rocky with umask `0022` would be
  `rw-r--r--`, and a second deployer could not edit it in place. Without the
  setgid bit, pages would get the writer's own group. With both, the nodes give
  new pages the same group and mode although their umasks differ.

### Facilitator Checks

The facilitator read, on both nodes, the web directory and page ACLs, nginx's
access log, main process and start time, sudo's log, the PAM and `login.defs`
umask settings and the lingering markers; and `deployer`'s umask and sudo list
over SSH. These are setup checks, not learner evidence. Findings:

- Both nodes' `login.defs` set `UMASK 022` and `USERGROUPS_ENAB yes`, and both
  load `pam_umask` for SSH sessions. Ubuntu raises `deployer`'s group bits to
  match the owner's (`0002`) because the user and its primary group share a
  name; Rocky gives `0022`, with or without a terminal. Why Rocky does not
  apply the same rule was not traced.
- Neither node has `strace`.
- The roles were used over SSH, so lingering is unchanged on both nodes.

### Next

Session 4: the permission matrix, built from sessions 1–3, including whether
`deployer` keeps `reload`, the auditor's log history on Rocky, the dormant sudo
rules on Ubuntu and `sysadmin`'s different UIDs.

## Lab 2 Session 4, Part 1 — 2026-10-17

Guided session on both nodes. The learner ran the commands below as `deployer`
and `auditor` over SSH from the control point, partly interactively in the
Terminal panel; the facilitator explained each check first and confirmed the
results on the nodes. The facilitator then wrote the
[permission matrix](permission-matrix.md) from the evidence and the learner's
decisions.

### What Was Done

- Filled the matrix cells that sessions 1–3 had left untested.
- As `deployer` on Rocky: `sudo -l` listed the three commands without asking
  for a password; `systemctl reload nginx` without sudo was refused with
  `Access denied`, and with sudo it ran. `sudo -n nginx -t` and
  `sudo -n systemctl restart nginx` then both exited 0, and nginx's main
  process changed.
- As `auditor` on Rocky, an interactive `sudo -l` showed sudo's lecture, asked
  for a password and failed. It was logged as `command not allowed` with
  `COMMAND=list`. `sudo -n -l` printed `a password is required` and left no
  log entry.
- As `auditor`, `touch` in `/var/www/html` was refused on both nodes, exit 1.
- After a request to `/` on each node, the auditor read the last line of
  nginx's access log on Ubuntu (`www-data:adm 0640`) and was refused on Rocky
  (`nginx:root 0640`).
- As `auditor`, `journalctl --list-boots` showed three boots on Ubuntu, back to
  4 October, and one on Rocky, starting when both nodes were restarted on
  14 October. Rocky's sudo journal since 14 October starts with this session's
  reload; the install trail the auditor read on 14 October is no longer in it.
- The learner made five decisions, recorded with their reasons in the matrix:
  `deployers` keep `reload`, `restart` and `nginx -t`; Rocky keeps its journal
  on disk and gives nginx's logs to `adm`, with `auditor` added to `adm`;
  Ubuntu's `90-incus` is removed and `/etc/sudoers` left unedited, guarded by a
  test; `sysadmin`'s UIDs are aligned by Ansible in Lab 10; `sysadmin` keeps
  its sudo through `sudo` and `wheel`.

### What the Learner Explained

- Predicted exit 0 for the deployer's `nginx -t` and `restart` on Rocky, and a
  refusal for the auditor's `touch`. All three held.
- `sudo -l` asked the auditor for a password because none of its rules is
  `NOPASSWD`; its password is locked, so nothing typed could have worked.
- The auditor falls to `other::r-x` on the web root: it is not the owner, not
  in `deployers` and not named in the ACL.
- First predicted that the auditor would read nginx's log on Rocky through
  `systemd-journal`, then corrected it: nginx writes its own files.
- The auditor's refusal on Rocky came from the file's `other` bits: it is not
  `nginx`, not in group `root` and not named.
- Predicted that the 14 October trail would still be on Rocky only if the node
  had not restarted. It had.
- The auditor should be able to read all logs.
- Asked whether `+` shows on every distribution and whether reading an ACL
  needs a package.

### Corrections and Explanations

- The auditor has no sudo rules at all. sudo asks for a password before it
  says anything, even that the list is empty; listing without a password needs
  at least one `NOPASSWD` rule.
- ACL entries are checked in order: owner, named users, the owning group and
  named groups, then `other`; the first that matches decides. On a directory,
  `r` lists names, `x` reaches a name already known, and `w` is needed to
  create, delete or rename. So the auditor's `ls -l` of a named file in Rocky's
  `0711` `/var/log/nginx` worked, while listing the directory would not.
- A file without `+` after its mode has no ACL, so only owner, group and other
  apply. The `+` comes from GNU coreutils' `ls` and marks an extended ACL;
  BusyBox's `ls` does not show it. ACLs are a kernel and filesystem feature;
  the `acl` package only provides `getfacl` and `setfacl`. GNU `ls` shows `.`
  for an SELinux label instead (Lab 8).
- `systemd-journal` gives access to the journal only. nginx writes its access
  and error logs to files, which have their own owner and mode.
- Over SSH without a terminal, standard output and standard error come back
  separately, so `exit 1` printed before `touch`'s error.
- Rocky's journald uses `Storage=auto` and has no `/var/log/journal`, so the
  journal is kept in memory. rsyslog keeps the same records in root-only files.
- `restart` re-reads nginx's configuration too, so dropping `reload` would
  remove no power, only the gentler option: with a broken configuration,
  `reload` leaves nginx running and `restart` leaves it stopped.
- `/etc/sudoers` belongs to the `sudo` package. Editing it makes the next
  upgrade ask whether to keep the local copy, and `unattended-upgrades` holds
  back packages that would ask. The learner first chose to remove both dormant
  rules, then chose to leave `/etc/sudoers` unedited.
- Granting full sudo through the distribution's admin group is the usual
  practice for local administrator accounts. Larger estates grant it to a
  directory group, from FreeIPA or Active Directory, and keep the local group
  for emergency accounts.

### Facilitator Checks

The facilitator read, on both nodes, the sudoers files, the role accounts and
groups, the web directory's ACL, journal storage and boots, log file modes and
logrotate's `create` lines, nginx's unit settings, polkit, lingering and
`sshd -T`; and on Ubuntu, the packages owning `/etc/sudoers` and `90-incus`,
cloud-init and `unattended-upgrades`. These are setup checks, not learner
evidence. Findings:

- Both nodes were restarted together on 14 October, about half an hour after
  session 3 part 2's install. nginx came back on both because it is enabled.
- Rocky's first rotated nginx log is `root:root 0644`, readable by anyone.
- No package owns `90-incus`, and Ubuntu has no cloud-init to recreate it.
  `/etc/sudoers` is a configuration file of the `sudo` package.
  `unattended-upgrades` is not installed on Ubuntu.
- On Rocky, `adm` holds only OrbStack's default user and owns no files, so
  adding `auditor` grants nothing else today.
- Neither node's `nginx.service` sets `Restart=`.

### Next

Part 2: make the changes the matrix lists, validating each: Rocky's journal on
disk, `auditor` in `adm` and nginx's logs in group `adm` on Rocky, and
`90-incus` removed on Ubuntu. Then repeat the auditor's log checks after a
restart.

## Lab 2 Session 4, Part 2 — 2026-10-18

Guided session. The learner made two of the
[permission matrix](permission-matrix.md#changes-still-to-make)'s changes as
`sysadmin` over SSH, with sudo, in the Terminal panel, and checked the result
as `auditor`. The facilitator explained each step first and confirmed it on
the nodes. The other two changes moved to part 3.

### What Was Done

- Ubuntu: `sudo visudo -c` listed `/etc/sudoers`, `50-deployer`, `90-incus`,
  `README` and `orbstack`. `sudo rm -v /etc/sudoers.d/90-incus` removed the
  dormant `ubuntu ALL=(ALL) NOPASSWD:ALL` rule, and a second `visudo -c` parsed
  the remaining four files. sudo logged both commands under `sysadmin`.
- Rocky: wrote `/etc/systemd/journald.conf.d/50-persistent.conf` with
  `Storage=persistent` through `sudo tee`, and checked it with
  `systemd-analyze cat-config systemd/journald.conf`, which showed the drop-in
  read after `journald.conf`.
- Rocky: `sudo systemctl restart systemd-journald`. `/var/log/journal` still
  did not exist. `sudo journalctl --flush` then created it, with a directory
  for the machine holding `system.journal` and `sysadmin`'s
  `user-1002.journal`, and copied the in-memory journal into it.
- The new directories were `root:root 0755` and `system.journal`
  `root:root 0640` with no ACL, unlike `/run/log/journal`
  (`root:systemd-journal`, setgid, with an ACL). The learner read the ACLs
  with `getfacl` without being asked.
- As `auditor`, `journalctl --list-boots` showed only a few seconds of its own
  login, from a `user-1001.journal` journald created for it, and
  `journalctl -t sudo` showed `-- No entries --`.
- `sudo systemd-tmpfiles --create --prefix /var/log/journal` applied the
  journal rules from `/usr/lib/tmpfiles.d/systemd.conf`: the directories became
  `root:systemd-journal` with the setgid bit and default ACLs, and
  `system.journal` became `root:systemd-journal 0640` with read entries for
  `adm` and `wheel`.
- As `auditor`, `journalctl --list-boots` then started at the 14 October
  restart, and `journalctl -t sudo` showed the session's own commands.

### What the Learner Explained

- `90-incus` should go because a rule for a user who might appear later is an
  attack vector; nobody should get sudo by being called `ubuntu`.
- Predicted that the second `visudo -c` would skip the removed file. It did.
- The journal change will not bring back what the earlier restarts lost; it
  keeps the journal from now on.
- Asked whether a daemon had to be restarted before anything reached the
  disk. It had.
- Asked whether the auditor could read nothing right after the flush; the
  check as `auditor` confirmed it.
- Asked where the tmpfiles rules are kept.
- The closing question, why the auditor lost access after the flush and why a
  check only after a restart would have hidden it, was left for part 3.

### Corrections and Explanations

- The realistic risk of a dormant rule is an accident rather than an attacker:
  an attacker who can create users is already root. Anyone who creates an
  account called `ubuntu`, by habit, from a script, or by adding cloud-init,
  whose default user has that name, gives it passwordless root at once, and a
  review of the three roles would not show it.
- sudo has no daemon. It reads its rules on every run, so the removal took
  effect immediately, and a broken edit breaks sudo for everyone on their next
  command. `visudo -c` lists every file sudo reads. `#includedir` skips only
  names that end in `~` or contain a `.`, so `README` is read (it is all
  comments) and a rule saved as `50-deployer.conf` would be ignored without a
  warning. Tests should check that a rule works, not only that its file
  exists.
- sudo remembers a password per terminal: 15 minutes on Ubuntu, 5 on Rocky
  (`sudo -V`).
- journald's `Storage=` is `volatile` (memory, under `/run`), `persistent`
  (disk, creating `/var/log/journal`), `auto` (disk only if that directory
  exists) or `none`. Rocky used `auto` without the directory. The drop-in
  leaves the package's `journald.conf` unedited. journald has no syntax check;
  `systemd-analyze cat-config` shows the files in the order they are read.
- In `sudo printf ... > file` the caller's shell opens the file before sudo
  runs, so `sudo tee` is used to write a root-owned file.
- The learner's first answer was corrected: the entries since the 14 October
  restart were still in memory, and the flush copied them to disk. Only the
  boots before that are lost.
- journald reads its configuration only when it starts, and this version
  cannot reload it. After a restart it keeps writing to memory until it is
  told that `/var` is ready, because at boot `/var` may be a filesystem that is
  not mounted yet. At boot `systemd-journal-flush.service` sends that signal
  with `journalctl --flush`; journald then leaves a flag in `/run` so later
  restarts go straight to the disk.
- systemd reads drop-ins in name order and the last value wins; for sshd the
  first value wins.
- journald creates its directories with plain defaults. Their group, setgid
  bit and ACLs come from `systemd-tmpfiles`, which applies the rules in
  `/usr/lib/tmpfiles.d/` (packages), `/etc/tmpfiles.d/` (local, a same-named
  file replaces the package's) and `/run/tmpfiles.d/` at boot. In those
  rules `z` sets the mode and owner of an existing path and `a+` adds ACL
  entries. `systemd-tmpfiles --cat-config` prints them all. Between the flush
  and the tmpfiles run, the auditor had less access than before the change;
  the next boot would have repaired it without anyone seeing the gap.
- journald keeps a `user-UID.journal` for each user's own processes, with an
  ACL that lets that user read it.
- The 17 October summary of ACL checks needs one refinement: in the group step
  the kernel considers every group entry the user matches, the owning group
  and named groups together, and allows the access if any of them grants it,
  within the mask. The auditor reads `system.journal` through the owning group
  `systemd-journal`; after it joins `adm` it will match two entries.
- macOS has no `getfacl`; its own ACLs show with `ls -le`.

### Facilitator Checks

The facilitator read, on Rocky, journald's configuration and drop-in
directories, the tmpfiles rules for the journal, the flush flag, the journal's
boots and files as root, and the sudo log; and on Ubuntu, `/etc/sudoers.d` and
the sudo log. These are setup checks, not learner evidence. Findings:

- Rocky has no vendor journald drop-ins, so the drop-in's name does not decide
  the value.
- Before the change Rocky had no flush flag, because at boot there was no
  `/var/log/journal` to flush to.
- After the flush, root's `journalctl --list-boots` started on 14 October at
  the restart, so nothing was lost from memory.
- The two `user-*.journal` files created before the tmpfiles run keep group
  `root`; journald's later files inherit the directory's group and ACL. The
  sudo and login trail is in `system.journal`.

### Next

Part 3: on Rocky, add `auditor` to `adm`, have logrotate create nginx's logs
as `0640 nginx adm`, change the group of the current and rotated logs, and
decide the modes of `/var/log/nginx` and the world-readable rotated log. Then
restart Rocky and repeat the auditor's checks: the journal across the restart,
the sudo trail, and nginx's logs.

## Lab 2 Session 4, Part 3 — 2026-10-20

Guided session on Rocky. The learner made the last two changes in the
[permission matrix](permission-matrix.md#changes-still-to-make) as `sysadmin`
over SSH, with sudo, restarted Rocky and repeated the auditor's checks over a
fresh SSH login. The facilitator explained each step first and confirmed it on
the node. The restart check found a gap left by part 2, which the learner
then fixed.

### What Was Done

- `sudo usermod -aG adm auditor`; `id auditor` showed `auditor`, `adm`,
  `systemd-journal` and `auditors`. It ran twice, and the second run changed
  nothing.
- `sudoedit /etc/logrotate.d/nginx`: changed `create 0640 nginx root` to
  `create 0640 nginx adm`. `sudo logrotate -d` parsed the file and found both
  logs empty, so nothing would rotate.
- `sudo chgrp adm` on the current `access.log` and `error.log` and the two
  `-20261018` logs.
- As `auditor`: read both `-20261018` logs; `ls /var/log/nginx` was refused,
  because the directory was `root:root 0711`.
- Read the package's `/usr/lib/tmpfiles.d/nginx.conf`, which holds
  `d /var/log/nginx 711 root root -`. Wrote `/etc/tmpfiles.d/nginx.conf`, the
  same three lines with the log directory as `751 root adm`, using `sed` and
  `sudo tee`, and applied it with `sudo systemd-tmpfiles --create` on that
  file. `/var/log/nginx` became `drwxr-x--x root adm`.
- `sudo chgrp adm` and `sudo chmod 0640` on the two world-readable
  `-20261016.gz` logs. Every file in `/var/log/nginx` is now group `adm`,
  mode `0640`.
- As `auditor`, before the restart: listed `/var/log/nginx` and read a `.gz`
  log with `zcat`.
- `orb restart linux-ops-rhel-01`. As `auditor` afterwards: `id -Gn` showed
  `adm`; `journalctl --list-boots` showed two boots, the first from the
  14 October restart; `/var/log/nginx` was still `751 root adm`; the nginx log
  read. The sudo trail of the previous boot stopped at 18 October 10:41,
  although `sysadmin` had run a dozen sudo commands that day.
- As `sysadmin`, without sudo (the journal directory's ACL lets `wheel` list
  it): `ls -l` and `getfacl` showed `system.journal` as
  `root:systemd-journal` with `adm` and `wheel` entries, and
  `user-1001.journal` and `user-1002.journal` as `root:root`, with an ACL
  naming only their own user.
- `sudo chgrp systemd-journal` and
  `sudo setfacl -m group:adm:r--,group:wheel:r--` on the two user files. As
  `auditor`, the previous boot's sudo trail then ran to the session's last
  commands.

### What the Learner Explained

- Part 2's closing question: right after the flush, the new journal location
  was `root:root` with no group access and no ACL. The second half, why a
  check only after a restart would have hidden it, was answered as "we would
  have lost `/run`" and corrected.
- Without `-a`, `usermod -G` replaces every supplementary group.
- logrotate's `create` acts only on the files it creates at the next
  rotation, so the existing logs needed `chgrp` by hand.
- The dry run did not mention `create` or `adm`.
- After the directory change, the auditor can list `/var/log/nginx`.
- Predicted two boots after the restart and mode `751` on the directory.
- Listed the sudo commands `sysadmin` had run that day and saw that none were
  in the auditor's output.
- The auditor reads `system.journal` through `systemd-journal`, and nothing in
  `user-1002.journal`'s owner, group or ACL lets it in.
- Closing question, what the restart check caught and why Saturday's checks
  did not: answered as "a gap that would only happen after a restart", and
  corrected.

### Corrections and Explanations

- The learner said the two `-20261018` logs were readable by everyone. They
  are `nginx:adm 0640`; the auditor read them through `adm`. The world-readable
  files were the `-20261016.gz` logs, which `deployer` could read too.
- The learner asked the facilitator to choose the directory's mode. The
  facilitator recommended `root:adm 0751` over `0750`: nginx's workers run as
  `nginx`, which is neither the owner nor in `adm`, and they reopen the log
  files themselves after logrotate's `USR1`, so they need others' `x`. The
  auditor needs to list the directory because rotated names change daily;
  nobody else does. The learner then named the cell this changes, the
  auditor's `ls`; the facilitator added the second, `deployer` no longer
  reading the `.gz` logs.
- A tmpfiles `d` line creates a missing directory and resets the mode and
  owner of an existing one, at every boot. A hand `chmod` on `/var/log/nginx`
  would have been undone at the restart. A same-named file in
  `/etc/tmpfiles.d/` replaces the package's file whole, so it repeats the
  package's two other lines. `systemd-tmpfiles --cat-config` shows only the
  `/etc` copy.
- logrotate is used on most distributions and is not specific to nginx:
  `/etc/logrotate.conf` sets defaults and includes `/etc/logrotate.d/`, where
  packages add their own files. On Rocky those are `rsyslog` (for `messages`,
  `secure`, `cron`, `maillog`, `spooler`), `nginx`, `dnf`, `btmp` and
  `wtmp`. It keeps the last rotation of each log in a state file and is run
  daily by `logrotate.timer`. A rotation renames the log, creates a new one
  and, for nginx, sends `USR1` so nginx reopens its files; `copytruncate` is
  for programs that cannot reopen. journald rotates its own files.
  `/var/log/secure` stays `root:root 0600` because the `rsyslog` block uses
  the global bare `create`, which copies the old file's mode and owner.
- `logrotate -d` is a dry run like `sshd -t`: it shows that the file parses
  and which logs match, not that a rotation will create the right group.
- In `sudo chgrp ... *.gz` the glob is expanded by `sysadmin`'s shell before
  sudo runs, and `sysadmin` could not list `/var/log/nginx`, so the commands
  named each file.
- On disk, journald splits the journal by user: messages from processes with
  a regular user's UID go to that user's `user-UID.journal`. sudo logs under
  the UID of the user who ran it, so `sysadmin`'s sudo trail since the flush
  was in `user-1002.journal`. The in-memory journal does not split, which is
  why the 18 October lines before the flush were readable.
- Both user files were created between the flush and the tmpfiles run, so
  they missed the directory's group and default ACL. The tmpfiles rules fix
  only `system.journal` by name, so neither part 2's command nor the boot
  repaired them, and journald keeps appending to a file until it rotates.
  `journalctl --rotate` would have given new files the right access but
  archived the old ones unreadable; fixing them in place kept 18–20 October
  readable.
- The gap did not come from the restart. It existed from the flush onward;
  part 2's checks read only entries from before the flush, and nobody ran sudo
  as `sysadmin` afterwards and then checked as `auditor`. Checks after a
  change need new activity, not only old entries. For `/var/log/nginx`, the
  restart did matter: the package's tmpfiles rule would have undone a hand
  change.
- Facilitator correction: part 2's record called the two user files harmless
  and said the sudo and login trail was in `system.journal`. That was wrong
  for everything `sysadmin` ran after the flush.
- Keyboard: vi's `cw` changes a word.

### Facilitator Checks

The facilitator read, on Rocky, the auditor's groups, the sudo and `usermod`
log, the logrotate file and state file, `rpm -V` for nginx, the package's
file list and tmpfiles rule, the nginx processes, the log directory before and
after, the journal's files and ACLs as root, and the boot list after the
restart; on Ubuntu, the journal's files. These are setup checks, not learner
evidence. Findings:

- `rpm -V` reports `/etc/logrotate.d/nginx` and `/etc/nginx/nginx.conf` as
  changed `%config` files. The directory's mode is now set by the
  `/etc/tmpfiles.d` override at boot; an nginx update may put back `0711
  root:root` until the next boot.
- `uptime` inside an OrbStack machine reports the shared VM's uptime, not the
  machine's; the restart showed in PID 1's start time and a new boot ID.
- As root, the previous boot's sudo trail included all of the day's commands
  before the auditor could see them.
- Ubuntu's `user-*.journal` files are `root:systemd-journal` with an `adm`
  entry, so Ubuntu did not have the gap.

### Next

After the session the learner chose to pause Lab 2 and start Lab 4
(networking and host firewalls), [Ticket 04](tickets/04-networking-and-firewalls.md).
Lab 3 is an extension lab and stays after the MVP. On return to Lab 2: test a
real rotation on Rocky (fetch a page so `access.log` has an entry, force a
rotation, check that the new log is `nginx adm 0640` and that nginx writes to
it), then session 5, the deployment incident.

## Lab 4 Session 1 — 2026-10-21

Guided session from the control point, mapping the network before any
firewall change. The learner ran every check over SSH as `sysadmin` or
`auditor` (bash-input; the sudo prompts finished in the Terminal panel). The
facilitator explained each command and its output first. Nothing on the nodes
was changed.

### What Was Done

- `ip -br addr`, `ip route` and `ip -6 route` on both nodes: one interface,
  `eth0`, with an IPv4 address in the lab /24, an IPv6 ULA in the lab /64 and
  a link-local address; the same gateway for IPv4 and the same router for
  IPv6. Ubuntu has an extra DHCP host route to OrbStack's DNS address.
- `/etc/resolv.conf`, the `hosts:` line of `/etc/nsswitch.conf` and
  `/etc/hosts` on both nodes, and `sudo ss -tulpn`. Both nodes use OrbStack's
  resolver through a symlink to a read-only OrbStack file, with `search .`.
  Both listen on TCP 22 and 80 on every IPv4 and IPv6 address; the only other
  listener is the DHCP client on UDP 68.
- Looked up Rocky's `.orb.local` name from the Mac (`dscacheutil`) and from
  Ubuntu (`getent ahosts`): both returned an OrbStack forwarding address, IPv6
  first, not Rocky's own addresses. The short name did not resolve from Ubuntu
  (exit 2).
- Five labelled `curl -w` requests to Rocky: from Ubuntu by name over IPv4 and
  IPv6 and by Rocky's own address, and from the Mac by name over both. All
  returned 200. Read as `auditor`, Rocky's nginx log showed the real sender's
  address for all five.
- Drafted the [network-flow table and diagram](network-flows.md).

### What the Learner Explained

- Ubuntu reaches Rocky's address without the gateway because both are in the
  same subnet.
- An IPv4-only rule would leave both IPv6 addresses open; the link-local one
  only to directly attached hosts.
- The services to open are TCP 22 and 80. The DHCP client is the node acting
  as a client; if its replies were dropped, the node could lose its address.
- With nginx on `127.0.0.1:80`, Rocky could not fetch Ubuntu's page, because
  another machine cannot reach a node's loopback, and a firewall rule would
  not fix it.
- The names' addresses are completely different from Rocky's own, and a
  packet to the IPv4 one goes to the default gateway.
- Decision: allow SSH and HTTP from the lab networks rather than from specific
  addresses. No reason was given yet.

### Corrections and Explanations

- Routes are chosen by longest prefix match; `default` is `0.0.0.0/0` and
  loses to the /24.
- Rocky is directly attached, so it can reach Ubuntu's link-local address too.
- The IPv6 router advertisements have a lifetime; if a firewall dropped them,
  the IPv6 default route would expire. DHCP replies and essential ICMPv6 are
  infrastructure flows the table must keep.
- Firewalls here are stateful: replies to a node's own connections come back
  through connection tracking, so the table lists only new inbound flows.
- No listener gives "connection refused" at once; a dropping firewall gives a
  timeout.
- glibc lists IPv6 first, so a client that "works by name" may have used
  IPv6.
- The forwarding addresses belong to OrbStack, which changes the destination
  and keeps the source, so source-based rules see the real sender.
- On Ubuntu 24.04, `ssh.socket` (systemd) opens port 22 and hands it to sshd;
  Rocky's sshd opens it itself.
- Trade-off of the network-wide choice: rules survive address changes, but any
  OrbStack machine created later would be allowed.

### Facilitator Checks

The facilitator read, as root through the console, both nodes' listeners and
resolver files, tested the lookup commands' syntax, and read the Mac's lab
interface. These are setup checks, not learner evidence. Findings:

- The Mac's lab interface has a /23 mask, so the Mac treats the forwarding
  addresses as on-link.
- The Mac's lab ULA is not flagged temporary, but whether it and the IPv4
  address survive an OrbStack restart was not checked.

### Next

Session 2: install `ufw` on Ubuntu, check its defaults against flows 3–5 of
the [flow table](network-flows.md), add the allow rules for the lab networks,
and enable it with the OrbStack console open. First, at the learner's
request, a fuller explanation of how OrbStack forwards a connection to a name
(destination changed, source kept) and why that lets source-based rules work.
Open questions: the learner's reason for the network-wide choice, and whether
the nodes need SSH to each other.

## Lab 4 Session 2, Part 1 — 2026-10-22

Guided session from the control point. The learner installed and enabled
`ufw` on Ubuntu as `sysadmin`, at first with `ssh -t` one-liners and then from
one interactive SSH session in the Terminal panel, with the OrbStack console
open in a second tab. The facilitator explained each command and its output.
The session ran well past 30 minutes and stopped in the middle of the first
allowed-flow test.

### What Was Done

- Started with an explanation of OrbStack's forwarding: the destination is
  rewritten to the node's own address and the source is kept (DNAT), and
  replies are rewritten back. Contrasted with SNAT.
- `apt-get install ufw` and `ufw status verbose`: `Status: inactive`, as the
  learner predicted. The install pulled in nftables and iptables, created
  ufw's built-in rule files and enabled `ufw.service` for boot.
- Read `/etc/default/ufw` (`IPV6=yes`, input policy `DROP`) and the built-in
  rules in `before.rules` and `before6.rules`: DHCP (UDP 67 → 68), DHCPv6
  (UDP 547 → 546, link-local only), ICMP and ICMPv6 echo, router
  advertisements and neighbour solicitation (hop limit 255), and the
  `RELATED,ESTABLISHED` connection-tracking rules.
- Added four rules while ufw was inactive: TCP 22 and TCP 80 from the lab /24
  and from the lab /64. `ufw show added` listed exactly those four.
- Ran `ufw enable` from the OrbStack console (the learner meant to use the
  SSH session; the result is the same). `ufw status verbose` from the open SSH
  session showed the four rules live and the defaults
  `deny (incoming), allow (outgoing), deny (routed)`.
- New SSH connection from the control point over IPv4 (`ssh -4 … hostname`):
  worked. Over IPv6 (`ssh -6 … hostname`): failed. Not yet diagnosed.

### What the Learner Explained

- OrbStack changes the destination address and keeps the rest.
- Reason for allowing the lab networks rather than specific addresses: only
  this lab's machines share that network, so precision is not needed now.
  Revisit if another OrbStack machine is created.
- The nodes do not need SSH to each other for anything done so far; SFTP later
  would need SSH allowed between them.
- If OrbStack used SNAT and the translated source were the gateway, which is
  in the /24, a lab-network rule would let in everything that reaches the
  gateway.
- Unmatched inbound traffic is dropped by the default policy, which is flow 7.
- Mapped five of the six built-in rule lines to the right flow-table rows.
- The forward rules can be ignored because the nodes are not routers.
- Prediction before enabling: the SSH session would survive because its
  source is in the lab network.

### Corrections and Explanations

- On the reply path OrbStack also rewrites the source back to the forwarding
  address; otherwise the client would discard the reply.
- With SNAT, a source rule becomes all or nothing: everything matches if the
  translated source is inside the allowed network, nothing if it is outside.
- SFTP is a subsystem of SSH on TCP 22, not a separate flow.
- DROP discards silently and the sender times out; REJECT answers at once,
  like a closed port.
- The DHCPv6 rule belongs to flow 3, not flow 6. The nodes' IPv6 addresses
  are SLAAC (EUI-64, built from the MAC and the advertised prefix), so DHCPv6
  is probably unused. The address has an infinite lifetime here; it is the
  IPv6 default route, learned from router advertisements, that would expire
  without flow 4.
- Flow 6 is the input `RELATED,ESTABLISHED` rule; the output one only matters
  if outbound traffic is restricted.
- The open SSH session survived because of connection tracking (flow 6), and
  would have survived without any SSH rule. Only a new connection tests a
  rule.
- ufw warns about disrupting SSH only when it is run over SSH, which is why
  the console showed no prompt.

### Facilitator Checks

Read as root through the console; setup checks, not learner evidence. After
the IPv6 failure, the IPv6 rule counters showed no packets at all since the
enable, dropped or accepted, and sshd logged no IPv6 login attempt. An idle,
unauthenticated SSH connection from the gateway's IPv4 address was open. So
far this points away from the firewall, possibly towards OrbStack delivering
the IPv6 connection as IPv4 from the gateway. Not confirmed.

### Next

Part 2: start from the exact symptom of the `ssh -6` failure (error, hang or
prompt) and work through the diagnostic method. Then finish the Ubuntu
tests: HTTP over IPv4 and IPv6 from the control point and from Rocky, and a
refused flow showing a timeout rather than "connection refused". ufw stays
enabled on Ubuntu; IPv4 SSH and the console both work.

## Lab 4 Session 2, Part 2 — 2026-10-25

Guided session from the control point, in the Terminal panel. The learner
finished the Ubuntu tests over SSH as `sysadmin`, and from Rocky for the
second HTTP source. Every command was explained piece by piece before it was
run. ufw stayed enabled throughout; nothing on the nodes was changed.

### What Was Done

- Defined the failing check (Mac's lab ULA → `linux-ops-lab.orb.local`, SSH
  over TCP 22, expected allowed) and re-ran `ssh -6 -o ConnectTimeout=10 …
  hostname`. It worked; the 22 October failure did not reproduce.
- `sudo journalctl -u ssh` on Ubuntu: the login was accepted from the Mac's
  lab ULA, so OrbStack keeps the source over IPv6 too. `ip6tables -L
  ufw6-user-input -v -n` (read only): the /64 TCP 22 rule had counted
  packets, where every IPv6 counter was zero on 22 October.
- Found the Mac's own source address layer by layer: `dscacheutil` (the name
  gives an IPv6 and an IPv4 forwarding address), `route -n get -inet6` (out
  of `bridge100`, on-link, no gateway), `ifconfig bridge100 inet6` (a ULA in
  the lab /64, matching sshd's log).
- HTTP with `curl -4`/`-6 -w '%{remote_ip} %{http_code}'` to Ubuntu by name,
  from the Mac and, over SSH, from Rocky: 200 all four times. `remote_ip` was
  the forwarding address from both clients. Ubuntu's nginx log showed each
  client's real address, plus an `OrbStack-Server-Detection` `HEAD
  /favicon.ico` (404) from the Mac just before each Mac request.
- Refused flow: TCP 8080 by name. Rocky (no firewall, nothing listening)
  failed in 54 ms (curl exit 7); Ubuntu timed out after 10 s (exit 28) over
  IPv4 and IPv6.

### What the Learner Explained

- Step-1 definition of the SSH check: source, destination name, SSH, TCP 22,
  expected allowed.
- On 22 October no IPv6 packet from the lab /64 reached the node, so the
  failure was outside it, probably in OrbStack.
- Expected both HTTP tests to be allowed by the TCP 80 rules; mapped all six
  log lines to Mac and Rocky, and identified the extra lines as OrbStack's
  favicon probe.
- Predicted the refused-flow results correctly: Ubuntu drops and times out,
  Rocky refuses at once. One node "denied" the connection, the other ignored
  it.
- A timeout has two main hypotheses: the packets do not reach the server, or
  a firewall drops them.

### Corrections and Explanations

- The Mac's address had been read in a facilitator check, not by the learner;
  the session showed how to find it.
- Name the rule in the expected result ("allowed by the /64 TCP 22 rule"), so
  the counter check tests the prediction.
- `remote_ip` is the client's view (the forwarding address); the node sees
  its own address as destination and the real sender as source. Each end has
  a consistent view, but the translation matters when writing rules (match
  the source), when lining up evidence from both ends, and when it breaks,
  since neither end can see it.
- Each request is checked only against its own family's rules: the IPv6
  test against the /64 rule, the IPv4 test against the /24 rule.
- The 8080 drop comes from the default incoming policy, not from any of the
  allow rules. Rocky's "refusal" is its kernel answering with a TCP reset, not
  a firewall decision; this curl prints "Couldn't connect to server", so the
  timing is the evidence.
- A timeout says only that no reply came back, not where the packet was
  lost: on the route, at the firewall, or on the way back. Evidence on the
  node (counters, logs) tells them apart, as on 22 October.
- Rocky's ULA has the EUI-64 `ff:fe` pattern; the Mac's address is random.

### Next

Session 3: install `firewalld` on Rocky and apply the same policy with its
zones and services, with the console open; repeat today's tests against
Rocky and compare `firewalld` with `ufw`. The 22 October `ssh -6` failure is
recorded as not reproduced, cause outside the node and not identified.

## Lab 4 Session 3, Part 1 — 2026-10-26

Guided session from the control point, in the Terminal panel: the OrbStack
console to Rocky as root in one tab, an SSH session as `sysadmin` in another,
and a shell on the control point in a third. Every command was explained
before it was run. Session length is now about 45 minutes.

### What Was Done

- `rpm -q firewalld`: not installed, as the learner predicted. `dnf install
  firewalld` (without `-y`, to read the transaction) pulled in nftables,
  iptables-nft, ipset and the Python and D-Bus libraries; the scriptlet
  enabled the service through systemd presets. `systemctl is-enabled` /
  `is-active`: `enabled`, `inactive`.
- Read `firewalld.conf` (`DefaultZone=public`, `FirewallBackend=nftables`) and
  the shipped `public` zone: `ssh`, `dhcpv6-client` and `cockpit` from any
  source, plus `<forward/>`.
- Built the permanent policy offline with `firewall-offline-cmd` before
  starting the daemon: a new `lab` zone with the lab /24 and /64 as sources and
  `ssh` and `http` as services; `ssh` and `cockpit` removed from `public`.
  `--list-all` on both zones matched the design.
- `systemctl start firewalld` from the SSH session, which stayed open.
  `firewall-cmd --state`: `running`; `--get-active-zones`: `lab` with the two
  sources, `public` with `eth0`.
- From the control point, by name: SSH (`hostname`) and HTTP worked over IPv4
  and IPv6. Over SSH from Ubuntu, HTTP worked over IPv4 and IPv6. Rocky's
  nginx log showed the real sender each time, inside the matching lab network.
  OrbStack's IPv4 forwarding address is outside the lab /24, so the IPv4
  results also show the source is kept.
- Refused flow, TCP 8080: exit 7 in a few milliseconds over IPv4 and IPv6.
  Repeated with a temporary `python3 -m http.server` listener on 8080 (IPv4,
  then `--bind ::`): a loopback request from the console got 200, the requests
  from the control point still failed fast, and the listener logged none of
  them. Listener stopped afterwards.

### What the Learner Explained

- Predicted the package was not installed, and that the service would be
  enabled because the install created the boot symlink.
- Mapped the shipped zone to the flow table: keep `ssh`, remove `cockpit`, add
  `http`, and allow both only from the lab /24 and /64.
- Chose a source-based `lab` zone over rich rules in `public`: "where the
  traffic comes from" picks the rules, which is easier to manage and scales
  better. Compared it to zone-based enterprise firewalls.
- A mistyped source would put the control point in `public` and refuse new
  SSH connections.
- Predicted the active zones: `lab` with its sources, `public` with `eth0`
  once the daemon assigns it.
- Named the zone, service and source network expected to allow each test.
- Since only `lab` has `ssh` and `http`, any allowed new connection to 22 or
  80 must have been judged by `lab`.
- The IPv4 request reached Rocky from inside the lab /24, not from OrbStack's
  forwarding address.

### Corrections and Explanations

- On Rocky, installing a package does not start its service; presets decide
  only whether it is enabled. With firewalld there is no separate on switch:
  the daemon running is the firewall being on.
- Open connections survive because of connection tracking: firewalld accepts
  `established,related` before any zone is consulted.
- Traffic does not come "from a zone"; firewalld picks a zone per packet,
  source match first, then the interface's zone.
- firewalld checks syntax, not intent: a valid but wrong network prints
  `success`, as `visudo` did in Lab 2. Hence the review before starting.
- The learner expected `public` to drop unmatched traffic like `ufw`. Its
  `default` target accepts ICMP and rejects the rest, so a refused connection
  fails at once on Rocky and times out on Ubuntu.
- A fast failure from a port with no listener does not prove the firewall
  refused it; the server-side evidence (the listener's log) does.
- Enterprise firewalls tie zones to interfaces and write policy between
  zones; firewalld zones filter this host's input and can be chosen by source.
- The /64 is the IPv6 network; of the last two requests only the HTTP one was
  allowed.
- Facilitator errors: a `proto kernel` route filter hid the lab /64, which is
  installed from router advertisements (`proto ra`); the learner caught it by
  dropping the filter. `firewall-offline-cmd --remove-service` is a legacy
  lokkit option that cannot be combined with `--zone`; the offline tool uses
  `--remove-service-from-zone`.

### Facilitator Checks

Read as root through the console; setup checks, not learner evidence. The
input chain accepts `established,related`, then `ct status dnat`, then
loopback, drops invalid packets and dispatches to the zones; `public` ends by
accepting ICMP and rejecting with `admin-prohibited`. Denied-packet logging is
off, and the kernel log is not readable inside the machine. The listener test
showed the `ct status dnat` rule does not match OrbStack's forwarded
connections.

### Next

Part 2: check runtime against permanent configuration, SSH by key for every
Lab 2 role on Rocky over IPv4 and IPv6, confirm DHCPv4 renewal under
firewalld, read the live ruleset with the learner, and write the `ufw` and
`firewalld` comparison (including drop versus reject).

## Lab 4 Session 3, Part 2 — 2026-10-29

Guided session in the Terminal panel: an SSH session to Rocky as `sysadmin`
in one tab and a shell on the control point in another. Every command was
explained before it was run.

### What Was Done

- Runtime against permanent: `firewall-cmd --zone=public --list-all` with and
  without `--permanent`. The only difference was `eth0`, present at runtime
  only. `nmcli -g connection.zone connection show "System eth0"` printed an
  empty value: no zone is set, so NetworkManager hands `eth0` to the default
  zone each time it brings the connection up. For `lab`, `diff` over the two
  listings (process substitution) printed nothing: identical.
- SSH by key for `sysadmin`, `deployer` and `auditor` from the control point,
  in a loop printing `$USER $SSH_CONNECTION` on Rocky. Over IPv4 all three
  logged in from the control point's lab /24 address to Rocky's own `eth0`
  address. The first IPv6 loop hung (see below); `ssh -6 -v ... true` then
  authenticated over IPv6 and exited 0, and the repeated IPv6 loop logged all
  three roles in from the control point's ULA to Rocky's own ULA.
- DHCPv4 under firewalld: `journalctl -u NetworkManager --since 2026-10-26 |
  grep 'new lease'` showed six renewals of the same address after firewalld
  started, although no zone allows a `dhcp` service. Flow 3 confirmed.
- Wrote the `ufw` and `firewalld` comparison from the learner's points into
  the [network-flow notes](network-flows.md#ufw-and-firewalld-compared).

### IPv6 SSH Hang

The first `ssh -6` loop hung with no output, the same symptom as on 22
October on Ubuntu. Evidence while it hung: Rocky's auth log had no connection
attempt and `ss` showed no half-open connection on port 22; the `ssh` process
on the control point had no network socket open and was waiting inside
itself. From another shell at the same time, an IPv6 lookup of the name
answered in under 0.1 s and a TCP connection to the same address and port
succeeded and reached sshd. So the stall is in the client before it connects,
not in the network, OrbStack's forwarding or firewalld. Hypothesis, not
proven: the control point's resolution of the `.local` name (multicast DNS)
stalls intermittently. Next time it hangs, `ssh -v` shows whether the last line
comes before `Connecting to`.

### What the Learner Explained

- Expected `eth0` in both copies of `public`; after the explanation, accepted
  that NetworkManager owns the interface's zone. Expected the `nmcli` field to
  print `public` and saw it empty.
- Expected `lab` to differ on its `interfaces` line; it held no interface in
  either copy, because sources select it.
- For `-6`, the source falls inside the lab /64; the destination is Rocky's
  own ULA, not the forwarding address. Both confirmed.
- Expected something outside the zone listing to let DHCPv4 through, as in
  `ufw`'s defaults.
- Asked whether the port 68 listener sits below the firewall and is out of
  firewalld's reach.
- Comparison: firewalld has a runtime and a permanent configuration, like a
  switch's running and startup config, and `ufw` has no such split; firewalld
  has zones; with firewalld, the daemon running is the firewall being on.
  Preference: `ufw` feels simpler, firewalld more granular.

### Corrections and Explanations

- On a NetworkManager host, set an interface's zone in the connection profile,
  not with `--permanent --add-interface`; two owners of one setting can
  disagree. With the zone unset, changing the default zone would move `eth0`.
- DHCPv4 needs no rule because renewal replies match connection tracking, and
  because `dhclient` also holds a raw packet socket on `eth0` (`ss -0 -p`)
  that receives a copy of each DHCP reply before netfilter's input hook. The
  copy is filtered to DHCP replies, and the original frame still meets the
  firewall. `tcpdump` works the same way, so seeing a packet there proves it
  reached the interface, not that the firewall allowed it. firewalld's `dhcp`
  service is for running a DHCP server.
- `ufw` has no running daemon. The `ufw` command writes rules into the kernel
  and records `ENABLED=yes`; `ufw.service` is a one-shot job that reloads them
  at boot. firewalld is a real daemon and removes its rules when it stops.
- Fourth difference, from sessions 2 and 3: unmatched traffic times out under
  `ufw` (drop) and fails at once under firewalld's `default` target (reject).

### Facilitator Checks

Setup checks, not learner evidence. Ubuntu last booted on 16 October, before
`ufw` was enabled; `ufw.service` is enabled but has not run since, and the
rules are loaded. Neither node's firewall has been checked across a reboot.
firewalld's `CleanupOnExit` is `yes`.

### Next

Session 4: the incident. Before it, or alongside it, check both firewalls
across a reboot. Keep the IPv6 SSH hang open; capture `ssh -v` if it recurs.

## Lab 4 Session 4 — 2026-10-30

Guided session in the Terminal panel: one tab for SSH sessions to the nodes as
`sysadmin`, one for the control point. Every command was explained before it
was run. Evidence collection only; nothing was changed.

### Reboot Check

Both nodes were restarted with `orb restart`, then checked.

- Ubuntu: `ufw.service` was `active (exited)` since this boot with status 0,
  and `ufw status verbose` listed the same four rules and `deny (incoming)`.
  The one-shot unit reloaded the rules at boot.
- Rocky: `--get-active-zones` showed `lab` selected by the two lab sources and
  `public` holding `eth0`; `lab` still allowed `ssh` and `http`.
- Both firewalls survived the reboot. The first `ssh -4` to Ubuntu right after
  the restart hung for about five seconds and was interrupted; sshd may not yet
  have been up, so it is not counted as the IPv6 hang.

### Incident Reported

After the reboots: from the control point, Rocky's web page does not load,
though SSH to Rocky works; from Ubuntu, Rocky's page loads but shows the wrong
content; Ubuntu's page loads from the control point.

### Report 1: Control Point to Rocky, TCP 80

- Defined: control point to `linux-ops-rhel-01.orb.local`, TCP 80, expected
  HTTP 200 with Rocky's page, over IPv4 and IPv6.
- `curl -4 -v`: the name resolved to the forwarding address; the connection
  was refused at once. The first `curl -6` connected to an IPv4-mapped address
  (`::ffff:` prefix): the name had no IPv6 address yet after the reboot, so it
  was not an IPv6 test. Repeated once the name had its IPv6 address: one 5 s
  timeout, then refused after about 1 s. The steady result is refused on both.
- Firewall: the `lab` zone listing already on screen covered the control
  point's source and allowed `http`.
- `sudo ss -tlnp`: nginx listened on `127.0.0.1:80` and `[::1]:80` only; sshd
  on `0.0.0.0:22` and `[::]:22`.
- `nginx -T | grep -E '^# configuration file|listen'`: both `listen` lines in
  `/etc/nginx/nginx.conf` name the loopback addresses. The file was modified
  at 14:37; the reboot was at about 14:42.
- `curl -s http://127.0.0.1/` on Rocky returned Rocky's page.
- Located at step 5 (listening socket), caused at step 2 (configuration).

### Report 2: Ubuntu to Rocky, TCP 80

- `curl -v` from Ubuntu: the name resolved to `127.0.0.1` only, the
  response was `200 OK` with `Server: nginx/... (Ubuntu)`, and the page was
  Ubuntu's own. Ubuntu's catch-all server block answered the request for
  Rocky's name.
- `/etc/nsswitch.conf`: `hosts: files dns`. `getent ahosts` returned only
  `127.0.0.1`. `/etc/hosts` line 7 maps Rocky's `.orb.local` name to
  `127.0.0.1`; the file was modified at 14:37.
- Located at step 3 (name resolution), with a misleading application symptom.

### What the Learner Explained

- Predicted that NetworkManager would put `eth0` in `public` because no zone
  is set on the connection. Correct.
- That SSH working on the same name rules out resolution and reachability;
  first concluded "firewall". Corrected: a single-port failure also fits the
  listening socket and the application.
- Read the `lab` zone's `sources` and `services` lines as allowing the flow.
- Predicted the socket must be on the forwarding address. Corrected:
  OrbStack rewrites the destination, so the socket must be on Rocky's own
  `eth0` address or a wildcard.
- Read `ss`: loopback-only sockets cannot be reached from outside the machine.
- Explained that the change appeared after the reboot because nginx reads its
  configuration only at start or reload.
- Guessed "localhost" for the wrong content before running the check, then
  confirmed it; explained that DNS is never asked because `/etc/hosts`
  already answers.

### Corrections and Explanations

- "Connection refused" is an active answer: with the firewall allowing the
  port, it is the kernel's reset for a port with no matching socket. A firewall
  reject can look the same in curl, so the zone had to be checked.
- An IPv4-mapped address (`::ffff:` + IPv4) is IPv4 written in IPv6 notation;
  traffic to it travels as IPv4.
- A latent configuration change shows up only when the service restarts, so
  the time a fault appears is not always the time it was made. `/etc/hosts`,
  by contrast, takes effect at once (no local cache is running): report 2 may
  have begun before the reboots. Both files changed in the same minute.

### Next

Session 5: correct both faults, validate every flow over IPv4 and IPv6 from
both sources, confirm no firewall change was needed, and write the incident
report.

## Plan Change — 2026-11-01

Not a session. The owner asked whether to continue this lab or switch to
something more useful, without leaving it in the middle. Decided with the
owner's assistant: finish Lab 4 (sessions 5 to 7, by 15 November), then close
Lab 2 in a trimmed form (the log rotation check, sessions 5, 6, 9, 10 and 11;
sessions 7 and 8 and the third runbook dropped; by 6 December), then park the
project from 7 December. Labs 3 and 5 to 13 stay `planned` until the owner
restarts them. Details: [plan](../README.md#plan--decided-1-november-2026).
Later the same day the owner added a fourth study block, Saturday 11:00–12:30
from 7 November, and a Lab 5 lite (disks and mounts) was planned as a
data-centre interview drill from 9 January 2027.

### Next

Lab 4 session 5: correct both faults, validate every flow over IPv4 and IPv6
from both sources, confirm no firewall change was needed, and write the
incident report.

## Plan Correction — 2026-11-01

Not a session. Later the same day the owner's Cisco account showed his CCNA
already extended with continuing-education credits to July 2028, so the exam
deadline behind parking the project was not real. Corrected plan: Lab 4 by
15 November and the trimmed Lab 2 by 6 December stand; from 7 December the
rest of the MVP (Labs 5, 6, 8, 9 and 10, then the gauntlet) at about six hours
a week, target 14 March 2027; extension labs stay parked. Details:
[plan](../README.md#plan--decided-1-november-2026).

### Next

Lab 4 session 5, as above. Before 7 December: write Ticket 05 (storage).

## Plan Confirmation — 2026-11-01

Not a session. In the afternoon the owner asked whether this lab should still
come before certifications, since employers might prefer them, and left the
call to his assistant. Answer, from the Dublin data-centre technician postings
and interview reports read that day: the lab stays first. The postings name no
certification he lacks and ask for Linux, hardware and networking experience;
the interviews ask Linux commands, server parts and networking basics; this
repository is his only Linux evidence. The owner confirmed ("let's do it
then"). Two changes: a job-ready milestone on Sunday 31 January 2027 (the
review package on the completed labs, the publish decision, the CV lines;
README plan, item 4), and after the MVP his study blocks go to the CCNP Data
Center core, not AZ-104. Details:
[plan](../README.md#plan--decided-1-november-2026).

### Next

Lab 4 session 5, as above, in today's Sunday block. Before 7 December: write
Ticket 05 (storage).

## Lab 4 Session 5, Part 1 — 2026-11-01

Guided session in the Terminal panel: an interactive SSH session as
`sysadmin` to Rocky in one tab and to Ubuntu in another, and a shell on the
control point. Every command was explained before it was run. Both faults from
session 4 were corrected and validated; the incident report is part 2.

### What Was Done

- Before any change, each node's firewall listing went to a file in
  `sysadmin`'s home (`firewall-cmd --list-all-zones` on Rocky, `ufw status
  verbose` on Ubuntu), and each file to be edited was copied there.
- Rocky: `sudoedit` changed the two `listen` lines back to `listen 80;` and
  `listen [::]:80;`. `diff` against the copy showed lines 39–40 and nothing
  else; `nginx -t` passed.
- `systemctl reload nginx` exited 0, but `ss -tln` still showed the loopback
  sockets only. The error log showed nginx's master process failing to bind
  `0.0.0.0:80` and `[::]:80` (error 98, address already in use), then `still
  could not bind()`; it kept the old configuration. The learner's own `sudo ss
  -tlnp` showed the same master process holding the loopback sockets.
  `systemctl restart nginx` then listened on `0.0.0.0:80` and `[::]:80`.
- Control point to Rocky: `curl -4` returned Rocky's page with 200. `curl -6`
  connected twice to an IPv4-mapped address, so it was not an IPv6 test (see
  below); the IPv6 forwarding address as a literal (brackets, `-g`) returned
  Rocky's page with 200.
- Ubuntu, before its fix: `curl -4` to Rocky's name got Ubuntu's own page from
  `127.0.0.1`; `curl -6` got Rocky's page through the IPv6 forwarding address.
- Ubuntu: `sudoedit` deleted line 7 of `/etc/hosts`; `diff` showed `7d6`.
  `getent ahosts` returned the IPv6 and IPv4 forwarding addresses from DNS.
  `curl -4`, `curl -6` and a plain request (an empty loop value) each returned
  Rocky's page with 200; the plain request used IPv6.
- Unchanged flows: Rocky to Ubuntu (IPv4, IPv6, plain) and the control point
  to Ubuntu (IPv4, IPv6) returned Ubuntu's page with 200.
- Each node's current firewall listing, piped into `diff` against the saved
  one, printed nothing: no firewall change.
- Reboot readiness on Rocky: `nginx.conf` modified at 09:03, nginx active
  since 09:20 (same zone), unit `enabled`.

### Control Point IPv6 Lookups

For the open IPv6 SSH hang. Facilitator checks on the control point during
the session: an IPv6-only lookup of Rocky's name returned the IPv4-mapped
address, and seconds later the real forwarding address; the same lookup of
Ubuntu's name failed outright, while a combined lookup included its IPv6
address; the system's resolver cache held both IPv6 addresses throughout. On
Ubuntu the same lookups were stable over three runs. This supports the
hypothesis that the control point's `.local` lookups are intermittent. Both
SSH logins connected without a hang.

### What the Learner Explained

- Chose first to bind nginx to `eth0`'s address rather than the wildcard:
  more control and a smaller attack surface, and a host could later have
  several interfaces with a different web server on each. After the
  explanation below, restored the wildcard; binding to one address is kept as
  a possible later hardening change.
- Predicted that `diff` would show the two `listen` lines. Correct.
- Predicted two sockets after the reload, one IPv4 and one IPv6; the reload
  left the loopback ones. After reading the error log, asked whether nginx
  itself held the port. It did.
- A restart shuts the daemon down, releasing its sockets, and starts it fresh
  with the configuration read again.
- Said the `-6` test should connect to a ULA. Refined: to the IPv6 forwarding
  address, which is a ULA but not Rocky's own.
- Predicted that with Rocky fixed, only the `-4` request from Ubuntu would
  still go wrong. Correct.
- Chose to delete the hosts line rather than correct it: a hard-coded address
  has to be edited on every host when it changes, while DNS stays current.
- Predicted that `getent ahosts` would return the forwarding addresses from
  DNS, and that the plain request would use the first one listed. Both
  correct.
- Asked how to tell without rebooting whether the fixes would survive one;
  after the explanation, said the service must have started after the file's
  last modification.

### Corrections and Explanations

- In an incident, restore the last known-good state first; a design change
  is a separate change with its own tests. Rocky has one interface, so the
  wildcard covers `eth0` plus loopback, which only the node itself reaches,
  and the `lab` zone already limits sources. Both `eth0` addresses are
  assigned at runtime (DHCPv4 and router advertisements), and nginx does not
  start if a `listen` address is missing, so a fixed-address bind would be a
  latent boot fault.
- `systemctl reload` only signals nginx and succeeds once the signal is
  delivered. On reload nginx opens its new sockets before closing the old
  ones, so a failed configuration leaves the old one serving, and Linux
  refuses a wildcard listener on a port where a specific-address listener
  exists. Changing a specific address to the wildcard on the same port needs
  a restart. Validate at the socket, not by exit codes.
- An IPv4-mapped result is not an IPv6 test. When the lookup is unreliable,
  test the address itself; in a URL an IPv6 address goes in brackets, and
  `-g` and quoting stop curl and zsh treating them as patterns.
- `hosts: files dns` is consulted per address family. The IPv4-only hosts
  entry answered IPv4 and combined lookups and stopped there; an IPv6-only
  lookup fell through to DNS. Testing only `-6` would have closed the report
  while plain requests still failed.
- A reboot rebuilds running state from disk. A fix survives it if it is in
  the file, the service started from that file after the change, and the
  unit is enabled. That is evidence, not proof: boot ordering is tested only
  by a boot.

### Facilitator Checks

Setup checks, not learner evidence. Both edited files are byte-identical to
the facilitator's copies from before the incident. A throwaway socket on a
spare port confirmed that the kernel refuses a wildcard bind (error 98) while
the same port listens on loopback, even with address reuse set.

### Next

Part 2: write `docs/incidents/04-multi-layer-connectivity-failure.md` from
sessions 4 and 5, with the `eth0` binding idea under prevention. Then session
6: `tests/test-lab4.sh`.

## Lab 4 Session 5, Part 2 — 2026-11-02

Continued from part 1 in the same Terminal panel tabs. One check, then the
incident report.

### What Was Done

- `sudo journalctl -t sudo --since '2026-10-30 14:30' --until '2026-10-30
  14:45'` on both nodes printed `-- No entries --`: neither 14:37 change went
  through sudo.
- The learner gave the root causes, the evidence against the firewall and the
  prevention points in their own words; the facilitator drafted
  [Incident 04](incidents/04-multi-layer-connectivity-failure.md) from those
  answers and the session 4 and 5 evidence. The learner then explained the
  two points not yet put in their words (below), and the report stood as
  drafted.

### What the Learner Explained

- No sudo record: the changes were made from the OrbStack console, as root.
  Recorded as consistent with the evidence: root acting outside sudo leaves
  no record of who.
- Report 1 was refused at once because no socket listened on the port;
  report 2 was a hosts entry pointing Rocky's name at Ubuntu's loopback.
- The firewall was ruled out by the immediate refusal (corrected, below).
- Prevention: after a configuration change, check that the intended outcome
  took effect; monitor TCP 80 from a lab host and check that the response is
  Rocky's page; the change came from the console.
- On recall: firewalld rejects at once where `ufw` drops, so on Rocky a
  refusal could be the firewall. A reload binds the new sockets before
  releasing the old ones, to avoid downtime, so it failed while the old
  ones were held.

### Corrections and Explanations

- Report 1 had a socket on port 80, but on loopback only: nothing listened on
  the address outside connections arrive at. Report 2 loaded a page because
  Ubuntu's own catch-all server block answered.
- An immediate refusal does not rule out firewalld, whose `default` target
  rejects (TCP 8080 on 26 October failed in about 50 ms). The firewall was
  ruled out by the `lab` zone listing, by `ss`, and by the fix working with
  no firewall change.
- The reload did not fail to release the old sockets; it never reached that
  step. Binding the new wildcard sockets failed while the loopback ones were
  held, and nginx kept the old configuration.
- A content check catches what a status check misses: report 2 returned 200.
- The console stays as the recovery route. Changes go through a named account
  and sudo, later Ansible, which also reports drift.

### Facilitator Checks

Setup checks, not learner evidence. No restart since part 1: Rocky's nginx is
still on the wildcard and active since 1 November 09:20, and Ubuntu's
`/etc/hosts` has no entry for Rocky. The facilitator's pre-incident copies
were removed from both nodes. The learner's own snapshot and `.before`
copies stay in `sysadmin`'s home.

### Next

Session 6: write `tests/test-lab4.sh` and a `test-lab4` Makefile target; see a
test fail when an allow rule is removed and pass when it is restored. The
control point's IPv6 lookups are intermittent, so the IPv6 checks must not
depend on them (test the forwarding address directly, or run those checks
from the nodes).

## Lab 4 Session 6 — 2026-11-07

Guided session in the Terminal panel: an interactive SSH session as
`sysadmin` (Ubuntu, then Rocky) in one tab and a shell on the control point in
another. The facilitator drafted `tests/test-lab4.sh` and the `test-lab4`
Makefile target; the learner went through what each check proves, ran the
tests, and removed and restored an allow rule on each node. Every command was
explained before it was run.

### What Was Done

- The facilitator drafted `tests/test-lab4.sh`, 47 checks, and a `test-lab4`
  target, added to `test-all`. Sections: the lab networks; the host firewall
  policy (exact rule sets, Rocky's running and saved copies, enabled at boot);
  nginx state and listening sockets; name resolution between the nodes; HTTP
  from the control point and from the other node over IPv4 and IPv6, with a
  page-content check; key-only SSH for the three Lab 2 roles over both
  families; and a refused flow on TCP 8080 with a temporary listener. The
  script holds no addresses: it reads the lab networks from a node's routing
  table and the IPv6 forwarding addresses from the nodes' resolvers, since
  the control point's own IPv6 lookups are intermittent.
- `make test-lab4`: 47/47 pass, about 18 seconds.
- Ubuntu: `ufw status verbose` and `ufw show added` saved to a file in
  `sysadmin`'s home, then `sudo ufw delete allow from <lab /24> to any port
  80 proto tcp`. `make test-lab4` failed 3 checks: the exact-rules check, and
  HTTP over IPv4 from the control point and from Rocky (curl exit 28: the
  packets were dropped). IPv6 HTTP, SSH and the refused flow still passed.
  The rule was added back in the same form; the after snapshot, compared
  with `diff`, printed nothing.
- Rocky: `firewall-cmd --list-all-zones`, with and without `--permanent`,
  saved to a file, then `sudo firewall-cmd --zone=lab --remove-service=http`
  in the running firewall only. `make test-lab4` failed 5 checks: the
  running-policy check, and HTTP to Rocky over IPv4 and IPv6 from the control
  point and from Ubuntu (exit 7, rejected, except the control point over
  IPv6, exit 28). The saved-policy check passed, and so did every Ubuntu
  check, which confirmed the Ubuntu restore. The service was added back with
  `--add-service=http`; a second `--add-service` reported `ALREADY_ENABLED`,
  and a `--reload` followed. `make test-lab4` passed, and the after
  snapshot's `diff` printed nothing.
- `make test-all`: Lab 0 17/17, Lab 1 5/5, Lab 4 47/47.

### What the Learner Explained

- A refusal check that passed on any curl failure could pass for an
  unrelated reason, such as DNS or the network: the failure has to come from
  the firewall (refined below).
- Exit 7 and exit 28 both count as refused: 7 for firewalld's rejection, 28
  for `ufw`'s drop (refined below).
- Predicted the two IPv4 HTTP failures on Ubuntu; missed the exact-rules
  check, then found it in the output.
- The exact-rules check catches a change no flow check would: a port 80 rule
  widened to every source keeps every flow check passing.
- Predicted all five Rocky failures. A firewalld service in a zone covers
  every source in it, IPv4 and IPv6, while the `ufw` rule named one source
  network. The saved-policy check passed because the change was made without
  `--permanent`.

### Corrections and Explanations

- Exit 7 alone could also mean nothing is listening (the kernel's reset), and
  a timeout could be the network. The script rules both out: the temporary
  listener must answer on the node itself, and HTTP over the same path must
  have passed in the same run. An extra open port is caught only by the
  exact-rules check, since the flow checks probe 22, 80 and 8080.
- firewalld's zones here always reject (`reject with icmpx
  admin-prohibited`). A rejection is an ICMP error, not a TCP reset, and the
  client decides what to do with it: Ubuntu gives up at once over both
  families, while the control point gives up at once over IPv4 but times out
  over IPv6. From the client, a drop and an ignored rejection look the same;
  step 6 of the diagnostic method checks the firewall on the node itself.
- The first `--add-service=http` had already succeeded, after a mistyped sudo
  password; the `ALREADY_ENABLED` warning came from the second. Without
  `--permanent`, `firewall-cmd` reads and changes only the running firewall.
- Asked whether tests are done this way in industry. The method is
  (outside-in, allowed and refused flows, content checks, seeing a test fail,
  exit codes), but teams tend to describe the expected state with frameworks
  such as Goss, InSpec or Testinfra, run the checks in CI and monitoring, and
  use restricted accounts rather than root console access.

### Facilitator Checks

Setup checks, not learner evidence. Before drafting, each command's output
format was read on both nodes, and key-only role SSH was confirmed over IPv4
by name and over IPv6 by literal address with `HostKeyAlias`. A dry run passed
47/47 before the learner's run; the temporary listeners were confirmed
stopped afterwards, with both nodes `running`. TCP 8080 to Rocky over IPv6 was
rejected at once from Ubuntu and timed out from the control point, to the
forwarding address and to Rocky's own address alike; the
[flow table](network-flows.md) records this. The learner's snapshot files stay
in `sysadmin`'s home on both nodes.

### Next

Session 7: the two runbooks (`docs/runbooks/connectivity-troubleshooting.md`
and `docs/runbooks/host-firewall-change.md`) and the close-out. The incident's
fixes have not yet been tested across a reboot, so the close-out restarts both
nodes and runs `make test-all`. Target unchanged: Lab 4 complete by Sunday
15 November.

## Lab 4 Session 7 — 2026-11-08

Guided session in the Terminal panel, on the control point. The learner
restarted both nodes, ran the tests and removed the old snapshot files. The
facilitator drafted both runbooks from the learner's answers and then asked
targeted recall questions. Every command was explained before it was run.

### What Was Done

- `orb restart linux-ops-lab linux-ops-rhel-01`, then `make test-all`: Lab 0
  17/17, Lab 1 5/5, Lab 4 47/47. This is the first reboot since the incident's
  fixes of 1 November. Rocky's nginx came back on the wildcard and Ubuntu's
  lookups of Rocky's name were unaffected.
- [connectivity-troubleshooting.md](runbooks/connectivity-troubleshooting.md):
  the seven diagnostic steps with each step's commands on both nodes, how to
  read curl's exit codes, the traps seen in this lab, and validation.
- [host-firewall-change.md](runbooks/host-firewall-change.md): the console and
  snapshot first, the change on each tool (Rocky: live, test, then
  `--permanent`), validation with `diff`, recording and rollback.
- Deleted the snapshot and backup files from sessions 5 and 6 in `sysadmin`'s
  home on both nodes with `ssh -4 sysadmin@<node> 'rm -v ...'`.

### What the Learner Explained

- A check that fails only after a reboot means the configuration files were
  changed, not the running state (refined below).
- The commands for three of the diagnostic steps: `getent ahosts` (recalled as
  "getenv ahost"), `ss -tuln`, `ufw status` and a firewall-cmd zone listing.
  Had always used `nslookup` before this lab.
- Before a firewall change: open a second way in, the console, so a rule
  cannot lock you out; and save the rules to a file, both as a rollback
  reference and to show afterwards that the end state matches the start.
- Rocky's HTTP rule removed without `--permanent` would have come back at a
  reboot, because the removal was only in the running configuration and a
  boot loads the startup copy.
- Recall: an exit 7 is either the kernel's reset or a firewalld rejection, so
  check first with `ss` whether anything listens. Did not recall that on
  30 October it was the loopback-only listener. For a lasting firewalld change,
  gave the `--permanent` command but not the live change that comes first.

### Corrections and Explanations

- A failure that appears only after a reboot means the running state and the
  saved state differ, in either direction: a file changed and not applied
  (30 October), or a change applied live and not saved (a firewalld change
  without `--permanent`).
- `nslookup` and `dig` ask a DNS server directly and skip `/etc/hosts`, so on
  Ubuntu they would have shown Rocky's correct address and hidden the fault.
  `getent ahosts` returns what programs get. Neither tool is installed on the
  nodes.
- The Rocky command is `--get-active-zones` (not `--list-…`), followed by
  `--zone=<zone> --list-all`; `ufw status verbose` adds the default policy.
- For a lasting firewalld change: the live command first and test it, then
  the same command with `--permanent`. A wrong live change is undone by
  `--reload` or a reboot, and `--permanent` alone is a latent change, like
  the `listen` edit. `--runtime-to-permanent` would also save `eth0` into
  `public`, which NetworkManager owns.

### Facilitator Checks

Setup checks, not learner evidence. nginx and sshd on both nodes started at
the restart, so the test run came after a fresh boot. Runtime against
permanent on Rocky still differs only by `eth0` and the `(active)` marker in
`public`. Each runbook claim about the nodes' output was checked on the nodes
before it was written. After the learner's `rm -v`, `sysadmin`'s home on both
nodes holds no snapshot files.

### Next

Lab 4 is complete: every acceptance criterion in
[Ticket 04](tickets/04-networking-and-firewalls.md) passes and its
deliverables exist, a week before the 15 November target. Next: Lab 2 resumes
from [Ticket 02](tickets/02-identity-and-access.md) in its trimmed form in the
next block, by Monday 16 November at the latest: the real log rotation check,
then sessions 5 and 6 (the deployment incident). Ticket 05 (storage) is
needed by 7 December. The control point's intermittent IPv6 lookups and SSH
hang stay open; they are outside the nodes.

## Plan Change — 2026-11-15

Not a session. The owner asked whether a Linux certification would help the
CV more than this lab. It would not: none of the Dublin job postings asks for
one, but all of them test Linux skill in interviews. The owner decided to keep
the lab, trimmed to the real pace of about 2.5 hours a week. This replaces the
plan of 1 November:

- Lab 2, trimmed, by Sunday 6 December, unchanged. It restarts on Monday
  16 November at 20:30 with the real log rotation check.
- Sunday 13 December: the review package on Labs 0, 1, 2 and 4, and the
  choice between a clean public copy of this repository and keeping it
  private. The early history has the local username in two test scripts.
- From Monday 7 December: Lab 5 (storage), then a four-incident gauntlet that
  includes a failed disk in a RAID set and a machine that will not boot past
  GRUB, both by Sunday 14 March 2027.
- Labs 6, 8, 9 and 10 on hold. They come back only if the review on Sunday
  3 January 2027 finds about 6 hours a week, and Lab 8 is the first to drop.
- No Linux certification. After the lab, the CCNP Data Center core from
  15 March 2027; AZ-104 only if a check on 2 May 2027 triggers it.

The review, the publish decision and one CV line move forward to 13 December
from the job-ready milestone of 31 January 2027; the CV line is drafted in the
owner's private records. On 31 January the review runs again on any lab
finished since. Without Labs 6 and 10, the 14 March result is short of the
curriculum's MVP. Details:
[plan](../README.md#plan--decided-15-november-2026).

### Facilitator Checks

Setup checks, not learner evidence, run read-only on both nodes to see whether
the two named gauntlet incidents fit them. Both run OrbStack's shared kernel
and have an empty `/boot` with no GRUB configuration, so a boot-loader failure
cannot be reproduced on them. Neither has `/proc/mdstat` or an `md` entry in
`/proc/devices`, so Linux software RAID is not available, and `mdadm` is not
installed. The owner can run full virtual machines on the Mac or on a Windows
laptop. For Lab 5, both kernels have device-mapper and both nodes have four
loop devices, but only Ubuntu has `/dev/mapper/control`, and neither node has
the LVM tools installed; Ticket 05 has to settle this.

### Next

Lab 2 restarts on Monday 16 November at 20:30 from
[Ticket 02](tickets/02-identity-and-access.md): the real log rotation check,
then sessions 5 and 6 (the deployment incident). From this session on, each
entry records the session's length for the 3 January review. The 6 December
target is tight at this pace: three weeks give about 7.5 hours for four or
five sessions, and each of Lab 2's first four sessions took two or three
sittings. Before 7 December: write Ticket 05 (storage) and choose the full
virtual machine for the gauntlet, and whether Lab 5 uses it too.

## Lab 2 Session 4, Part 4 — 2026-11-15

Lab 2 resumed in its trimmed form, a day before the planned Monday block, with
the real log rotation check left open on 20 October. Guided session on Rocky
from the control point: the learner ran each check over SSH as `auditor` or
`sysadmin`, and the facilitator explained each command first and confirmed the
results on the node. Length: about 40 minutes; the learner's commands ran from
13:51 to 14:20 UTC.

### What Was Done

- As `auditor`: `ls -l /var/log/nginx`. Every log the nightly rotations had
  created since 20 October (now named `-20261027` to `-20261109`, and the
  empty current logs) was `nginx adm 0640`, as `create 0640 nginx adm` sets.
  Only the two `-20261016.gz` logs were owned by `root`.
- From the control point: `curl -4` fetched `/?before`, which returned 200.
- As `sysadmin`: `sudo systemctl start logrotate.service`, the job the timer
  starts every night, not forced. Both nginx logs were renamed to
  `-20261115`, and the new `access.log` and `error.log` were `nginx adm 0640`.
- `curl -4` fetched `/?after`. As `auditor`, `grep -H "GET /?"` on the new
  and the renamed log found `?after` in the new `access.log` and `?before` in
  `access.log-20261115`.

### What the Learner Explained

- Before the rotation: the rule works "going forward", not for earlier
  entries; a rotation does not move lines already written.
- The `?after` line shows that nginx actually wrote into the new file, which
  the listing of the nightly rotations could not show.
- The learner did not recall the details of 20 October, so the first
  prediction was replaced by reading the rule line together.

### Corrections and Explanations

- The learner said the two `-20261016.gz` logs had a different mode and
  owner. Only the owner differs; their group and mode were fixed by hand on
  20 October. nginx, running as root, created those first logs itself when it
  first started on 14 October, and a rotation renames a file, which keeps its
  owner.
- After the rename, nginx keeps writing into the renamed file, because an open
  file follows the file and not its name, until `postrotate`'s `kill -USR1`
  makes it reopen its logs by name. A new log with the right mode and 0 bytes
  does not show the reopen; new activity after the change does, as on
  20 October.
- `logrotate -f /etc/logrotate.d/nginx`, planned on 20 October, was not used.
  Given only the nginx file, logrotate skips the global `dateext` in
  `/etc/logrotate.conf`: a dry run named the rotated log `access.log.1`
  instead of `access.log-20261115`, a file the nightly job would never
  remove. Starting `logrotate.service` uses the full configuration and its
  state file, and rotates only what is due.

### Facilitator Checks

Setup checks, not learner evidence, run on Rocky as root:

- Before the session, logrotate's state file showed nginx's last rotation on
  9 November. This morning's timer run had left the logs alone because both
  were empty (`notifempty`).
- Dry runs with `logrotate -d`, which change nothing: of the whole
  configuration, only nginx's two logs were due. Given `-f`, `notifempty`
  still kept an empty log from rotating.
- The `?before` request came with a `HEAD /favicon.ico` from OrbStack's
  server detection in the same second. nginx logged it as a 404 in
  `access.log` and two "No such file or directory" lines in `error.log`.
  Lab 2's tests and log checks have to allow for these probes.
- After the rotation, the state file showed today's date, `delaycompress`
  had compressed the `-20261109` logs, and nginx's worker processes held the
  new `access.log` open.

### Next

Session 5, the deployment incident, in the next block (Monday 16 November,
20:30). The facilitator sets the fault up before the session, and the
learner gets a ticket that describes only the symptoms. Then session 6, the
tests (session 9) and the runbooks and close-out (sessions 10 and 11): four
or five sessions for the 6 December target.

## Lab 2 Session 5 — 2026-11-15 and 2026-11-16

The deployment incident, part 1: evidence only, nothing changed. Before the
session the facilitator set up the fault and added the
[reported incident](tickets/02-identity-and-access.md#reported-incident-15-november)
to Ticket 02, with symptoms only. Guided session from the control point: the
learner ran each check over SSH as `deployer` or `auditor` in the desktop
app's Terminal panel, and the facilitator explained each command first.
Length: about 55 minutes in two parts, the learner's commands running from
14:56 to 15:35 UTC on 15 November and from about 19:07 to 19:20 UTC on
16 November.

### What Was Done

- As `deployer` on Ubuntu, the release's first step, `cp` of the stylesheet
  into `/var/www/html/assets/`, failed with `cannot create regular file …
  Permission denied`.
- From the control point, a `for` loop over both nodes with `curl`: Ubuntu
  served the October page and `404` for `assets/style.css`; Rocky served
  release r2 and `200`.
- As `deployer`, `ls -ld` on the web root and `assets` on both nodes: both web
  roots and Rocky's `assets` were `drwxrwsr-x+ root deployers`; Ubuntu's
  `assets` was `drwxr-xr-x+ root root`.
- `getfacl` on Ubuntu's `assets`: `group:deployers:rwx #effective:r-x`,
  `mask::r-x`, no setgid flag, and `default:` entries identical to the web
  root's.
- `ls -l` and `stat -c` on Ubuntu's `assets`: the logo inside was
  `-rw-r--r--+ root root`, and the folder's modify time was 2 milliseconds
  earlier than its birth time.
- As `auditor`, `grep` on Ubuntu's `/var/log/auth.log` for 15 November lines
  with `COMMAND=`: none.
- The before state (`ls -ld`, `getfacl -p` and `stat`) was saved to a file in
  the ignored `artifacts/` folder for the incident report.

### What the Learner Explained

- The symptom: the deployer could not create a file "in /var/www/html"
  (corrected below).
- Predicted a status in the 400s for Ubuntu's stylesheet, a client-side
  error.
- Found the differences in Ubuntu's `assets`: group `root`, no group write and
  no setgid bit.
- With a mask of `r-x`, the `deployers` entry's `rwx` gives "no write",
  because of the mask.
- First hypothesis: "something modified them after they were created and
  somehow changed the timestamp as well".
- No `COMMAND=` line means the change was not made through sudo: "Root maybe?
  orbstack console?"
- Why the deployer can write in the web root but not in `assets`: the web
  root's group is `deployers` and its permissions and ACL allow writing;
  `assets` has group `root` and a mask that does not allow writing.

### Corrections and Explanations

- The refusal is in `assets/`, one level below the web root, where the
  deployer can still write. The error message names the path.
- The status was 404, not 403: the file was never created. A 403 would mean
  the file exists and nginx cannot read it.
- The learner first read birth as the earlier time; modify is 2 ms before
  birth. A folder cannot change before it exists on the disk, so a tool wrote
  an older timestamp onto it.
- Refined hypothesis: `assets` was made elsewhere as root (group `root`, mode
  755), then moved or copied into the web root by a tool that keeps the owner,
  group, mode and timestamps (`mv` between filesystems, `cp -a`, `rsync -a`,
  `tar`). On arrival it briefly had the web root's inherited settings, which
  is why the `default:` entries are there; setting mode 755 on a file with an
  ACL set the mask to `r-x`, and the setgid bit was not kept. Rocky's `assets`
  was created in place. The evidence does not show which tool was used.
- The facilitator confirmed that the fault was set up as root through the
  OrbStack console, which leaves no sudo record. In the report the finding is
  "no sudo record exists", which is not proof of the console.
- In the final explanation: the mask caps the named entries and the owning
  group, not `other`. The owning group `root` is not what stops the deployer:
  the `deployers` entry is still `rwx`, and only the mask cuts it. The missing
  setgid bit is not why the copy fails; it decides the group of the next file
  created in `assets`, which would be the creator's own group instead of
  `deployers`. The fix has to restore the mask, the group and the setgid bit.

### Facilitator Checks

Setup checks, not learner evidence:

- Before the session, both nodes were running, and both web roots were
  `root deployers` with the setgid bit and access and default ACLs for
  `deployers`, as in September. The fault's setup is kept out of Git.
- On Rocky, the facilitator ran release r2's two steps as `deployer` during
  setup, so Rocky is the working comparison.
- Release r2's pages keep each node's `<h1>Ubuntu:` and `<h1>Rocky:`
  headings, which `make test-lab4` checks. After the session `make test-all`
  passed (Labs 0, 1 and 4).
- The saved evidence file holds 25 lines, and `git status` shows nothing new.

### Next

Session 6: correct Ubuntu's `assets` as `sysadmin` with the least disruptive
change, then validate the deployment, the page, persistence across a restart
and `make test-all`, and write Incident 02. Then the tests (session 9) and
the runbooks and close-out (sessions 10 and 11) for the 6 December target.

## Lab 2 Session 6, Part 1 — 2026-11-16

The deployment incident, part 2: the hypothesis tested, the fault corrected
and the correction validated. Guided session from the control point, straight
after session 5: the learner ran each step over SSH as `deployer`, `sysadmin`
or `auditor` in the desktop app's Terminal panel, and the facilitator
explained each command first and confirmed results on the node. Length: about
50 minutes; the learner's commands ran from 19:39 to 20:15 UTC.

### What Was Done

- Hypothesis test, as `deployer` on Ubuntu: an empty folder made in `/tmp`
  and moved into the web root came out `drwxrwxr-x+ deployer deployer`, with no
  setgid bit; one made directly in the web root came out
  `drwxrwsr-x+ deployer deployers`. Both were removed in the same command.
- The learner chose to correct `assets` in place rather than delete and
  rebuild it.
- As `sysadmin` with sudo: `chgrp deployers` on `assets` and its logo,
  `chmod 2775` on `assets` and `chmod 664` on the logo. `assets` became
  `drwxrwsr-x+ root deployers` and the logo `-rw-rw-r--+ root deployers`, as
  on Rocky.
- As `deployer`, release r2's two steps succeeded. The new `style.css` was
  `-rw-r--r--+ deployer deployers`.
- From the control point, the `curl` loop: both nodes served release r2, and
  both stylesheets returned 200.
- `orb restart linux-ops-lab`, then as `deployer`: `assets` and its files
  unchanged, nginx `active`, and the page still r2.
- As `auditor`, 16 November's `COMMAND=` lines in Ubuntu's auth log: the three
  `sysadmin` commands of the fix and nothing else.
- `make test-all`: Labs 0, 1 and 4 pass.

### What the Learner Explained

- Predicted the outcome of the folder test: the folder made in place gets the
  setgid bit, and the moved one does not ("Will setgid be applied? Don't think
  so").
- Asked why the fix should be "least disruptive" when the deployment already
  did not work. After the site and the deployment were told apart, chose the
  fix in place: "no removal of files and folders, just permission, group
  changes".
- Asked whether `cp`, unlike `mv`, respects setgid. It does for a new file.
- Before the restart: the attributes are "written on the disk and no service
  or something should change anything".
- Only `sysadmin` would appear in the sudo lines.

### Corrections and Explanations

- The site was not down: Ubuntu still served its October page and the logo
  with 200. The least disruptive fix changes the least of what still works and
  removes nothing that cannot be restored. A rebuild would have deleted
  Ubuntu's only copy of the logo, which was moved out of `/tmp`, not copied.
- The moved test folder kept a mask of `rwx` because `deployer` creates
  folders with mode 775. `root` creates them with 755, which is why `assets`
  also lost group write.
- `chmod 2775` on a file with an ACL sets the mask from its group digit, so
  one command restored the setgid bit and lifted the mask back to `rwx`.
- The learner did not remember the `.` line of `ls -la`: it is the listed
  folder itself, and `..` is its parent.
- One SSH command with three sudo commands gives three `COMMAND=` lines, though
  the password is asked once.
- Finding for the report: a plain `cp` asks for the source file's mode, 644,
  so `style.css` got a mask of `r--` on both nodes, and only its owner can
  overwrite it. There is no effect while `deployer` is the only member of
  `deployers`.

### Facilitator Checks

- Before the folder test, the facilitator ran the same pair once as
  `deployer` to check the outcome, and removed both folders.
- Before the fix, Ubuntu's logo returned 200 from the control point.
- After the restart, `uptime` inside the node showed the shared OrbStack
  machine's uptime, not the node's. Process 1 and nginx had started at 15:12
  node time, which confirms the restart.
- The auth log showed the three `sysadmin` commands at 14:59 node time, and
  `auditor` logins at the learner's check and during `make test-all`.

### Next

Session 6 part 2: write Incident 02 from the learner's root cause and
prevention, and review it. Then the tests (session 9) and the runbooks and
close-out (sessions 10 and 11) for the 6 December target.

## Lab 2 Session 6, Part 2 — 2026-11-16

[Incident 02](incidents/02-deployment-permission-failure.md) written, straight
after part 1. The facilitator drafted it from the learner's root cause and
prevention and the session evidence, then asked three questions from memory
on its claims. Length: about 35 minutes, from about 20:18 to 20:53 UTC. Today
ran about 1 hour 45 minutes in all (session 5 part 2 and both parts of
session 6).

### What the Learner Explained

- Root cause, first version: `assets` got onto Ubuntu "in a way that setgid
  was not enforced or was overridden afterwards such as the mv command"; nginx
  "could not access the logo and assets folder giving a 404"; and the deployer
  lost write access because the group was not `deployers` (corrected below).
- Prevention: "use cp instead of mv", or "create the files in place".
- Earlier detection: a test of every folder under the web root that checks
  its "mode, mask, group owner" and ACL.
- Question 1, why the 404 cleared nginx: "We would have gotten a 403 if the
  file was there and nginx could not access it instead."
- Question 2, what cut `deployers` to `r-x`: "The mask". Where it came from:
  first "The 0? 0755?", then, after the digits were laid out, of
  `chmod 2775`: "The 2 fixed the setgid and the 775 the rwx".
- Question 3, the modify time before the birth time: the timestamp was
  "carried over from a file from somewhere else".

### Corrections and Explanations

- The first root cause repeated two points corrected in session 5. nginx was
  never blocked: the logo returned 200 throughout, and the stylesheet's 404
  came from the failed copy. The group alone did not stop the deployer: the
  ACL still had `group:deployers:rwx`, and the mask cut it to `r-x`; the
  deployer could still read and enter `assets`. Both points held in the
  questions afterwards.
- Prevention needs a plain `cp`: `cp -a` and `cp -p` keep the original
  attributes, like `mv`.
- In `0755` the leading digit holds the special bits (setgid among them; 0 is
  none), then owner, group and other. With an ACL the group digit is the mask,
  so `root`'s 755, kept by the move, gave the mask `r-x`. In `2775`, the `2`
  restored setgid and the middle `7`, the group digit, set the mask to `rwx`.

### Next

Session 9, the acceptance tests: `tests/test-lab2.sh`, including the
learner's web-root folder check, seen failing on a broken state and then
passing. Then the runbooks and close-out (sessions 10 and 11). Three sessions
remain for the 6 December target, which is on track. Ticket 05 (storage) is
needed by 7 December.

## Lab 2 Sessions 9, 10 and 11 — 2026-11-21

The acceptance tests, the two runbooks and the close-out, in one sitting.
Guided from the control point: the facilitator drafted `tests/test-lab2.sh`
and walked through it one section at a time, the learner made two design
decisions, ran the tests in the desktop app's Terminal panel, fixed the files
the tests found, and restarted both nodes. The runbooks were drafted by the
facilitator from the lab's recorded evidence and checked through recall
questions. Partway through, the learner asked to speed up ("let's get lab 2
over with"), so the separate break-it exercise was dropped: the first run's
real failure served for "see it fail, then pass". Length: about 3 hours
40 minutes on the clock, 15:11 to 18:50 UTC, including long gaps between
replies; the time actually spent was not measured.

### What Was Done

- The learner decided that every file in the web root, not only every
  folder, must be writable by `deployers` (Incident 02's open item), and that
  deployers keep no access to nginx's error log (the open question of
  17 October).
- The facilitator drafted `tests/test-lab2.sh` and a `test-lab2` target,
  added to `test-all`: 102 checks in six sections. Settings are read as root
  through the OrbStack console; what each role can do is tried over SSH with
  its own key, never with `orb -u`. Sections: accounts and groups (exact
  groups per role, the members of each role group and of `adm`, `sudo`,
  `wheel` and `systemd-journal`, password states, no `admin` group on
  Ubuntu); SSH (`sshd -t`, seven effective settings, a key login per role,
  only `publickey` offered, key file owners and modes, no root keys, the same
  drop-in on both nodes); sudo (`visudo -c -O -P`, the exact files in
  `sudoers.d`, each role's exact rules, the deployer's allowed commands run
  and three refused ones asked with `sudo -l`, the auditor refused through
  sudo and systemd, `sysadmin` asked for its password, no polkit); web
  content (the learner's folder check, the file check, the auditor reads
  everything and writes nothing); logs (the auditor reads every journal file
  and nginx log, writes none, sees earlier boots and this run's sudo
  `nginx -t`; the deployer cannot read nginx's logs; the settings that keep
  this across rotations and restarts); and a content update and nginx
  restart as `deployer`, with a probe folder and page published and updated
  with `install -m 664`, fetched, nginx restarted, the web root's attributes
  compared before and after, and the probe removed.
- `make test-lab2`, first run: 100 of 102 passed. The file check failed on
  `assets/style.css` on both nodes (group permissions `r--`, from r2's plain
  `cp` of a 644 file) and on Ubuntu's `index.nginx-debian.html` (`root
  deployers 644`).
- As `deployer`, `chmod 664` on `style.css` on both nodes. As `sysadmin` with
  sudo, `chmod 664` on Ubuntu's default page, which was kept rather than
  deleted because the nginx package recreates it at 644 whenever it is
  missing. `make test-lab2`: 102 of 102 passed.
- `orb restart linux-ops-lab linux-ops-rhel-01`, then `make test-all`. Lab 0
  failed one check: Ubuntu could not ping Rocky by name. After a second
  restart of Rocky by the facilitator, `make test-all` passed: Lab 0 17/17,
  Lab 1 5/5, Lab 2 102/102, Lab 4 47/47.
- The facilitator drafted `docs/runbooks/user-access-and-offboarding.md` and
  `docs/runbooks/ssh-access-recovery.md`.

### What the Learner Explained

- Why the group check is exact: "there might be members in adm that there
  should not be there. You have to check the members of the group". This led
  to the shared-group member check (see Corrections).
- Why the test never tries a root login: with no key and no password, root
  could not log in anyway, "so even if we tested it, it would not be ssh that
  blocked it".
- Predicted that `/usr/bin/systemctl * nginx` in place of the reload and
  restart commands would make sudo allow `systemctl stop nginx`, and nothing
  else of the three refused commands (second attempt, see Corrections).
- Why the runbook compares a changed host key with the console's copy before
  `ssh-keygen -R`: "to make sure there is no man in the middle and we are
  connecting to the true ssh server".
- What an open session keeps after `gpasswd -d deployer deployers`: "Nothing
  would change for that session, it could still do things deployers could.
  Only new sessions are affected." (asked again after the facts were restated,
  since 14 October was too long ago to recall).

### Corrections and Explanations

- The exact-groups check catches the other direction: a role that gains an
  extra group. The learner's point, extra members in a shared group, was not
  covered for `adm`, `sudo`, `wheel` and `systemd-journal`; a check was added.
  OrbStack's console user is in those groups, so the test reads its name at
  run time and prints it as `console`.
- First prediction for the widened rule: `sudo -n nginx -t` would fail. The
  edit replaced only the two `systemctl` commands, so `nginx -t` stays. The
  exact-rule check also fails, and it is the one that matters: `* nginx` also
  matches `systemctl edit nginx`, which opens an editor as root and from it a
  root shell, and no refusal check asks about `edit`.
- Asked why `find /var/www/html ! -writable`, run as `deployer`, would not list
  `style.css`; the learner first asked to be reminded what was wrong with it,
  then answered "because it is not writable". The deployer owns the file and
  has `rw-` as owner, so `-writable` is true and the file is not listed. Only
  other members of `deployers` are cut to `r--`, which is why the check reads
  the group's permissions as root.
- Asked what made `style.css` `r--` and the probe page `rw-`: "something like
  mv, or cp -p". Those were behind the `assets` folder in the incident. The
  file's group `deployers` shows it was created in place. The difference is a
  plain `cp`, which asks for the source's mode (644, so a mask of `r--`),
  against `install -m 664`, which sets the mode after copying.
- The console check of a host key is trustworthy because it does not go
  through the network or the name under suspicion, not because it is
  infallible. If the keys differ, stop: something else answers for the name.

### Facilitator Checks

Setup checks, not learner evidence. Before drafting, each command's output was
read on both nodes as root: accounts, groups and password states, the
sudoers files and every role's rules, `sshd -T`, the role key files, the web
root's modes and ACLs, the log files' owners and modes, journald, logrotate
and tmpfiles settings, polkit, and when Ubuntu's nginx package creates its
default page. The role checks were dry-run over SSH. Two dry runs of the
script: the first found that ssh ends `Permission denied (publickey).` with a
carriage return, which the script now strips; the second failed only the
file check. No run printed the local username.

After the restart, OrbStack's forwarding address for Rocky's name timed out
from the Mac, from Ubuntu and from Rocky itself (HTTP and SSH by name, and
ping from Ubuntu), while Rocky's own address answered ping and served the page
with 200, and nginx, sshd and firewalld were active with unchanged rules.
Ubuntu's name worked. A second `orb restart linux-ops-rhel-01` brought the
name back. The cause is on OrbStack's side and was not found; the SSH
recovery runbook names the symptom.

### Next

Lab 2 is complete, two weeks before the 6 December target. Next: write
Ticket 05 (storage) before Monday 7 December, choosing the full virtual
machine for the gauntlet's RAID and GRUB incidents. Then the review of Labs
0, 1, 2 and 4 on Sunday 13 December.

## Lab 5 Session 0 — 2026-11-21

The decision on the full virtual machine, Ticket 05, and the build of
`linux-ops-rhel-vm-01`. Worked from the owner's Windows laptop for the first
time: the learner ran every host and guest command and sent screenshots or
output, and the facilitator wrote the documents. Length: about 1 hour
15 minutes on the clock, 19:13 to 20:29 UTC, including waits for the installer
and the update.

### What Was Done

- The learner asked which hypervisor to use. The facilitator recommended
  Hyper-V: it is already the hypervisor running on the laptop, so VMware
  Workstation would run on top of it, and its disks can be added, removed and
  grown from PowerShell. The learner chose Hyper-V, and Rocky Linux 10 from a
  DVD image he already had, instead of the suggested Rocky 9.
- The facilitator wrote [Ticket 05](tickets/05-storage-and-capacity.md) and
  added the VM to the architecture and the build-and-teardown procedure
  before it was built, and a `.gitattributes` that keeps LF line endings in a
  Windows clone. The owner brought the start forward from 7 December.
- The learner skipped the image checksum and host checks ("no reason for all
  that"). The image booted, which showed the CPU meets x86-64-v3.
- He built the VM with the Hyper-V Manager wizard instead of the documented
  PowerShell, with 4 GiB of static memory and a 40 GiB disk ("I have 64GB of
  memory, no need to be stingy"), then set the Secure Boot template, two
  processors and Standard checkpoints with automatic checkpoints off.
- He installed Rocky 10.1 (Minimal Install), updated it to 10.3 and
  rebooted; compared the host key fingerprint in the console with the one
  SSH showed before accepting it; set up key login from the laptop with a
  dedicated key and an `IdentitiesOnly` host entry; installed nginx serving
  `/var/www/html` with the sample data and its manifest; and took the
  `baseline-installed` checkpoint with the VM off. Details are in the
  [lifecycle evidence](build-and-teardown.md#hyper-v-lifecycle-evidence).

### What the Learner Explained

- Why the kernel update needed a reboot: "the new kernel was not booted from
  yet, you have to restart to switch to it", and `uname -r` shows the
  version.
- `IdentitiesOnly yes`: "it's only going to send the matching key instead of
  trying every single one".

### Corrections and Explanations

- `uname -r` is the running kernel and `rpm -q kernel` the installed ones;
  when they disagree, a reboot is pending.
- Lab 2's root login test failed on too many key offers, which exhausted the
  server's authentication attempts before `PermitRootLogin` was reached.
  `IdentitiesOnly` prevents that.
- Automatic checkpoints, asked about by the learner: one is taken at every
  start and merged at shutdown. They stay off because a disk with a
  checkpoint cannot be grown, and because applying one would undo the
  session's work.
- Copy and paste, asked about by the learner: the Hyper-V console has no
  shared clipboard, with or without a desktop in the guest; Clipboard, Type
  clipboard text types into it one way. Work is done over SSH, and the
  console is for installation and recovery.
- The facilitator asked what label `/var/www` had before `restorecon` and what
  nginx would have returned without it. The learner pointed out that SELinux
  had not been covered; the question was withdrawn and the answer given:
  `var_t`, inherited from `/var`, and 403 with an SELinux denial. Lab 5 needs
  only two ideas: files carry labels, and `restorecon` applies the policy's
  label for a path. SELinux is explained when it comes up and not tested.

### Facilitator Checks

None on the VM: the facilitator shell cannot reach the Default Switch, and
every result above was read from the learner's screenshots and output. Push
needs the laptop's Git credentials, so the learner pushes the facilitator's
commits.

### Next

Session 1, inventory: read the installer's disk, LVM and filesystem layout,
then attach the first lab disk from the laptop and identify it by evidence.
Check the time zone with `timedatectl` at the start; it was not read back.

## Lab 5 Session 0, Rebuild — 2026-11-28

The owner reinstalled Windows on the laptop, which removed
`linux-ops-rhel-vm-01`, its disk, the SSH key and host entry, and the
laptop's copy of the manifest. No lab work was lost, because only session 0
had been done; this session repeated it. The learner ran every host and guest
command. The facilitator ran in the Claude desktop app on the same laptop for
the first time, so it could read the Terminal panel and, once key login
worked, reach the VM over SSH. Length: about 1 hour 20 minutes on the clock,
10:29 (the clone) to 11:48 UTC (the checkpoint), including the installer and
the update.

### What Was Done

- Cloned the repository again. The new global Git setting used a personal
  email address; this clone's commit email was set back to the GitHub
  no-reply address the earlier history uses.
- Created the VM with the documented PowerShell instead of the wizard, the
  first use of those commands. The settings check matched the first build.
- Installed Rocky 10.1 with Server with GUI, the DVD's default, instead of
  Minimal Install, by mistake. The learner asked whether it mattered and kept
  it: the disk layout comes from automatic partitioning, not from the software
  selection, and nothing in Lab 5 or the gauntlet needs Minimal. The default
  target was set to `multi-user.target`, so it boots to a text console like a
  server, and the time zone from the installer's local choice to UTC, before
  the reboot into the 10.3 kernel.
- SSH: a new dedicated key, the host entry written as ASCII, the host key
  fingerprint compared with the console before accepting it, and key login
  without a password.
- Sample site: nginx, the page and 20 data files, a new 21-entry manifest
  that verifies, and a byte-exact copy on the laptop taken with `scp`. It
  differs from the first build's manifest because the data is random; nothing
  after session 0 used the old one.
- Took `baseline-installed` with `Checkpoint-VM`, the VM shut down.
- The build procedure now matches: the `.ssh` folder created before
  `ssh-keygen`, the host entry written as ASCII before the key is installed,
  `sudo -v` before pasting the site block, `scp` for the manifest copy, and
  what to do if Server with GUI or a local time zone is installed.

### What the Learner Explained

Nothing new: a setup session, run quickly to get back to session 1.

### Corrections and Explanations

- The GitHub no-reply address, asked about by the learner: every commit
  records an author email in plain text that anyone with a clone can read;
  the no-reply address links commits to the account without exposing the
  real one. Commits already pushed keep the address they were made with.
  This bears on the 13 December decision about a public copy.
- Server with GUI against Minimal: the same layout, but more packages, a
  desktop using memory (about 1.6 GB in use at the graphical target, 0.5 GB
  at the text one) and Cockpit on port 9090, which the lab does not use.
- The update had installed Rocky 10.3 while the 10.1 kernel was still
  running: the `uname -r` against `rpm -q kernel` gap from the first build,
  so a reboot was pending.
- Pasting a block whose first sudo asks for a password: sudo reads the next
  pasted line as the password. `sudo -v` on its own first avoids it.
- A `>` redirect in Windows PowerShell can save a file as UTF-16, which
  `sha256sum -c` cannot read, and the Windows SSH client cannot read a
  config file in PowerShell's default encodings; hence `scp` and
  `Set-Content -Encoding ascii`.

### Facilitator Checks

Over SSH, read-only: the release, the running and installed kernels, the
default target, the time zone, SELinux, the Hyper-V, SSH and firewall
services, x86-64-v3 support, that no package manager was running before the
reboot, and that nothing listened on port 80 before nginx. After the site:
200 for the page from the laptop, the manifest's count and verification, and
the SHA-256 of the laptop copy. The facilitator also listed the block devices
before the reboot; reading and explaining the layout stays the learner's work
in session 1.

### Next

Session 1, inventory: start the VM by name and read its address first (the
Default Switch can change it after Windows restarts), read the installer's
disk, LVM and filesystem layout, then attach the first lab disk from the
laptop and identify it by evidence. The time zone is now UTC.

## Lab 5 Session 1 — 2026-11-28

Inventory of `linux-ops-rhel-vm-01` and the first lab disk. The learner ran
every inventory command in the Terminal panel and every host-side command, and
the facilitator read the output there. Length: about 1 hour 5 minutes of work,
by the learner's estimate, between 12:22 and 19:37 UTC with a long break.

### What Was Done

- Setup: `Start-VM` failed in a non-elevated PowerShell. The owner's account
  was added to the local Hyper-V Administrators group, then signed in again, so
  Hyper-V commands now run from the Terminal panel and the facilitator's
  shell. AGENTS.md records that the facilitator runs only read-only Hyper-V
  commands.
- The VM had a new address after the Windows restart. The host entry now uses
  the Default Switch's DNS name, `linux-ops-rhel-vm-01.mshome.net`, with
  `HostKeyAlias`; the host keys verified at the build were moved to the
  alias, and key login worked without a new fingerprint prompt.
- Read the installer's layout with `lsblk`, `lsblk -f`, `pvs`, `vgs` and
  `lvs`: one 40 GiB disk with a 600 MiB FAT32 EFI system partition at
  `/boot/efi`, a 1 GiB XFS `/boot`, and a 38.4 GiB partition that is the only
  LVM physical volume of volume group `rl`, which holds `root` (XFS, 34.5 GiB,
  at `/`) and `swap` (3.9 GiB) and has no free space. No filesystem has a
  label. `sr0` is the empty DVD drive.
- Read the signatures directly: `XFSB` at the start of the root volume,
  `SWAPSPACE2` in the swap area's first page, and udev's `ID_FS_USAGE`:
  `filesystem` for the three filesystems, `other` for swap, `raid` for the
  physical volume.
- Predicted, then confirmed, that the guest's HCTL ends in the Hyper-V
  controller location: `0:0:0:0` for the OS disk, `0:0:0:1` for the DVD drive.
- Recorded `Get-VM`, then created a 4 GiB dynamic lab disk named after the VM
  and attached it at SCSI 0 location 2 with the documented commands, the VM
  running.
- Identified it before touching it: `sdb`, HCTL `0:0:0:2`, exactly
  4294967296 bytes as Hyper-V reported, no type or UUID in `lsblk -f`, and no
  signature listed by `wipefs` (run without `-a`). Nothing was written to it.

### What the Learner Explained

- The tree in `lsblk`: "sda is the only disk and sda1 to 3 are branched off
  of it"; the partitions add up to the disk and the logical volumes to
  `sda3`.
- `sda3`: "a partition that's hosting two ... logical volumes"; after
  `lsblk -f`, "LVM2_member, so we can see that it is managed by LVM".
- `/boot/efi` is FAT32 "because it has to be read before Linux is booted ...
  by the firmware".
- `VFree` of 0: "it is completely using all space ... we can't expand it
  without a new disk".
- The evidence for the new disk: its size and location `0:0:0:2`, "like when
  we attached it", and that `wipefs` prints nothing for a disk with no
  signature.

### Corrections and Explanations

- The learner asked whether these topics had been covered; they had not, and
  the questions had come before the concepts. Disks, partitions, mount
  points, the installer's four areas and LVM's three layers were explained
  first, and the questions asked again.
- `sr0` was taken for the firmware; it is the DVD drive. The firmware is not
  a block device.
- "Only filesystems have a UUID": anything with a signature has one,
  including swap and an LVM physical volume. A signature is a header with a
  magic number at a known offset, which probing tools compare with known
  formats; `lsblk -f`'s `FSTYPE` shows any signature, not only filesystems.
- The learner named size and location as the evidence and size as the
  clearest. The third piece is the absence of a signature, and location is
  the strongest of the three, because another disk of the same size would
  match too; the rule is all three together. `lsblk` rounds sizes, so `-b`
  gave the exact byte count. Device names follow discovery order at each boot
  and can change.
- `4GB` in PowerShell is 4 × 1024³ bytes, 4 GiB.

### Facilitator Checks

Over SSH, read-only, at the start: the release, kernel, default target, time
zone and synchronisation, the SSH, firewall, nginx and Hyper-V services,
SELinux enforcing, memory, the manifest verifying with 21 entries, and 200 for
the page. In PowerShell: `Get-VM` and `Get-VMNetworkAdapter` for the address,
the DNS name resolving to it, and after the attach `Get-VMHardDiskDrive` and
`Get-VHD` for the new disk (dynamic, 4 GiB, a few MB on the laptop). At the
end, after the learner's `Stop-VM`: the VM off, disks at locations 0 and 2,
and `baseline-installed` the only checkpoint.

### Next

Session 2, provision: decide whether to partition `sdb` or use the whole disk
as the physical volume (open question 1), then create the physical volume,
volume group, logical volume and a labelled filesystem, and mount it by hand.
Before anything writes to the disk, check its identity again: HCTL `0:0:0:2`,
4294967296 bytes, no signature.

## Lab 5 Session 2 — 2026-11-30

Provisioning the first lab disk with LVM. The learner started the VM and ran
every command in the Terminal panel, and the facilitator read the output
there. Length: about 1 hour, by the learner's estimate.

### What Was Done

- Checked the disk's identity again before any write, since device names can
  change between boots: still `sdb`, HCTL `0:0:0:2`, exactly 4294967296
  bytes, and no signature from `wipefs`.
- Open question 1 decided: partition first. With `parted --script`, wrote a
  GPT table and one partition, `sdb1`, named `lvm-data`, from 1 MiB to the
  end, with the LVM flag. `wipefs /dev/sdb` then listed the primary GPT
  header, the backup header in the last sector and the protective MBR;
  `sdb1` had no signature of its own. Both `sdb1` and the installer's `sda1`
  start at sector 2048, 1 MiB.
- `pvcreate /dev/sdb1`: `pvs` showed it with no VG and `Attr` `---`, and
  `wipefs /dev/sdb1` showed `LVM2_member`; the disk's own signatures were
  unchanged.
- `vgcreate data /dev/sdb1`: the PV became allocatable (`a--`), the VG just
  under 4 GiB.
- `lvcreate --name www --size 2G data`: `vgs` showed just under 2 GiB free,
  left in the VG on purpose for growth. `lvs` showed `www` active but not
  open; `lsblk` showed disk, partition and `data-www`.
- `wipefs /dev/data/www` printed nothing, then `mkfs.xfs -L webdata
  /dev/data/www`. `lsblk -f` showed the filesystem with the label `webdata`
  and a UUID.
- Mounted it by hand at `/mnt/webdata`; `df -hT` showed XFS, 2.0G with 71M
  used, beside the installer's root on `rl-root`. Nothing is in `/etc/fstab`
  yet. The VM was shut down at the end.

### What the Learner Explained

- Predicted that `wipefs /dev/sdb` would show something after `parted`
  ("we just created a partition table"), and found that a partition's own
  signature is read with `wipefs /dev/sdb1`.
- Predicted the PV would have no VG after `pvcreate`, would become
  allocatable once in a VG, and that about 2 GiB would be left free after a
  2 GiB LV.
- Predicted the new filesystem would have a label, from `-L`.
- After a reboot, `/mnt/webdata` "wouldn't be mounted next time because it
  isn't in fstab. All the work we did would still exist, it would just not
  be mounted."
- "Layers upon layers, everything in IT is layers of abstraction."

### Corrections and Explanations

- Open question 1: the learner first preferred the whole disk as the PV,
  "because in my mind a PV is a full disk", then took the facilitator's
  recommendation to partition first: a partition table makes the disk look
  in use to tools that are not LVM-aware, it matches the installer, and
  session 4 shows the extra growth step. Corrected: a PV is any block device
  carrying LVM's label; the installer's PV is the partition `sda3`. The
  choice is recorded as the facilitator's recommendation, accepted.
- HCTL was explained again: host, channel, target and LUN; the last number is
  the Hyper-V location chosen at the attach. "No partition" and "no
  filesystem" are not separate checks from "no signature": a partition table
  is a signature too.
- The 1 MiB start was first explained in detail (the GPT area in the first
  sectors, physical blocks, alignment), which the learner found too much; the
  short version: tools leave room for the table and line up with the
  hardware's block size.
- `FSTYPE` was offered as the second identifier; the type is the same for
  every XFS filesystem, so it identifies none. The two identifiers are the
  label and the UUID, and the installer's root has only the UUID.
- `<` in `pvs` and `vgs` means just under: the partition table, LVM's
  metadata area and whole 4 MiB extents take a little. A new XFS filesystem
  is never empty: its internal log alone is 64 MiB.

### Facilitator Checks

In PowerShell, read-only, before the start: `Get-VM` (off), the disks at SCSI
0 locations 0 and 2, and `baseline-installed` the only checkpoint. At the
end: the VM off.

### Next

Session 3, move the data and persist the mount: decide between the UUID and
the label for `/etc/fstab` and whether the boot waits for the volume (open
question 2); move the site's data from `/var/www/html` onto `webdata` and
verify it against the manifest; restore the SELinux labels; back up
`/etc/fstab`, add the entry, validate it with the console open, and reboot
under control; show which filesystem nginx serves from.

## Lab 5 Session 3 — 2026-12-04

Moving the site's data onto the LVM volume and persisting the mount. The
learner started the VM, opened the Hyper-V console and ran every command in
the Terminal panel; the facilitator read the output there. Length: about
1 hour, by the learner's estimate.

### What Was Done

- Confirmed the prediction from session 2: after the boot, `findmnt
  /mnt/webdata` printed nothing, while `lsblk -f` still showed `data-www`
  with the label `webdata` and its UUID. LVM had activated the volume group
  at boot without any configuration.
- Read the installer's `/etc/fstab`: every line names its device by UUID;
  the FAT partition's "UUID" is its short volume serial; XFS lines have fsck
  order 0.
- Open question 2 decided: mount by UUID, with `nofail`, and make nginx
  require the mount with a systemd drop-in.
- Verified the source against the manifest, mounted the volume by hand at
  `/mnt/webdata`, copied the site with `cp -a /var/www/html/. /mnt/webdata/`
  and verified the copy against the manifest. `ls -Z` showed
  `httpd_sys_content_t` on the copied files and on the new filesystem's top
  directory.
- Stopped nginx, unmounted, moved the old directory aside to
  `/var/www/html.pre-lab5` as the rollback and created an empty mount point;
  backed up `/etc/fstab`, appended the entry
  (`UUID=… /var/www/html xfs defaults,nofail 0 0`), ran `daemon-reload`,
  and `findmnt --verify --verbose` reported no errors or warnings, with the
  UUID translated to `/dev/mapper/data-www`.
- `mount -a` mounted it at `/var/www/html`; `lvs` showed `www` open (`o`);
  the manifest verified on the mounted volume; `restorecon -Rnv` listed
  nothing to change.
- Added `/etc/systemd/system/nginx.service.d/requires-webdata.conf` with
  `RequiresMountsFor=/var/www/html`; `systemctl show nginx` listed
  `var-www-html.mount` in both `Requires=` and `After=`, and `status` showed
  the drop-in.
- `findmnt -T` placed a served data file on `data-www`, not the root
  filesystem.
- Controlled reboot with the console open: the volume mounted from
  `/etc/fstab`, nginx active, a data file returned 200, the manifest
  verified, and the manifest's SHA-256 on the VM matched the copy kept on
  the laptop since the build.

### What the Learner Explained

- `findmnt` would find nothing, "mount points don't survive a restart
  unless we set them up in fstab", while the label and UUID, being written
  on the volume, would persist.
- Asked whether `cp -a` would copy the SELinux labels as well, and was
  right; predicted `restorecon -n` would list nothing.
- The boot behaviour chosen: `nofail` lets the boot carry on if `webdata` is
  missing, and the drop-in's `RequiresMountsFor` keeps nginx from starting
  without it, "machine and SSH still up but nginx refuses", with "no
  semi-working nginx".

### Corrections and Explanations

- The learner asked what `sha256sum -c` compares against: the manifest
  holds one hash and path per file, and `-c` hashes each file again and
  compares. It checks only listed files, and the manifest lives on the same
  volume as the data.
- `sudo systemctl start nginx` was skipped in the list, so `curl` printed
  `000`, which the learner first read as fine. `000` means no HTTP response
  at all. The learner found nginx stopped and started it; it had been
  stopped for the switch-over, and changing unit configuration starts
  nothing. A check is passed only when its output is read.
- The comparison with the laptop's manifest was first explained as checking
  that the hash survived the reboot. Corrected: `sha256sum -c` checks the
  data against the reference; comparing the manifest with a copy kept off
  the VM checks the reference itself, which `-c` cannot.
- The learner ran the laptop-side `ssh … sha256sum` inside the VM's shell,
  so the VM connected to itself, accepted its own host key at a fingerprint
  prompt answered without checking, and logged in by password; the
  PowerShell line then failed in bash. The result was still valid (the
  facilitator checked the fingerprint against the VM's own ED25519 key), but
  the habits matter: read the prompt to know which machine a command runs
  on, and never accept a host key unchecked.
- The drop-in is a separate file layered on the package's unit, not
  appended to it, so package updates do not overwrite it.

### Facilitator Checks

In PowerShell, read-only, before the start: `Get-VM` (off), disks at SCSI 0
locations 0 and 2, and `baseline-installed` the only checkpoint. Over SSH,
read-only, after the reboot: the VM's ED25519 fingerprint matching the one
the learner accepted, `/var/www/html` on `data-www`, nginx enabled, the
backups of `/etc/fstab` and the old directory present, and the new fstab
line. At the end, after the learner's `Stop-VM`: `Get-VM` showed the VM off.

### Next

Session 4, grow: decide between enlarging the disk, adding a second disk to
the volume group, or both (open question 3); grow the logical volume into
the 2 GiB left free in `data` and grow the XFS filesystem, verifying each
layer. Remove `/var/www/html.pre-lab5` once the volume has been verified
again at the start of the session. The VM's `known_hosts` entry for itself,
added by mistake, can be removed with `ssh-keygen -R`.

## Lab 5 Session 4 — 2026-12-05

Growing the data volume, first into the volume group's free space and then by
enlarging the lab disk. The learner started the VM, ran the guest commands
over SSH in one Terminal panel tab and the Hyper-V commands in a second; the
facilitator read the output there. Length: about 1 hour, by the learner's
estimate.

### What Was Done

- Verified again at the start: `/var/www/html` mounted from `/etc/fstab` on
  `data-www`, the manifest verified, `data` `<4.00g` with `<2.00g` free and
  `www` `2.00g`, open (`-wi-ao----`). Then removed the rollback directory
  `/var/www/html.pre-lab5`, and with `ssh-keygen -R` the VM's mistaken
  `known_hosts` entry for itself (three lines, one per host key type).
- Open question 3 decided by the learner: both, enlarging the disk and adding
  a second disk, "to see how that works", over two sessions. The facilitator
  had recommended enlarging the disk only; the trade-off was explained (an LV
  spread over two disks is lost if either disk is lost; LVM adds space, not
  redundancy).
- `lvextend -L +1G data/www`, without `-r`: 512 to 768 extents of 4 MiB,
  `lvs` 3.00g, `VFree` `1020.00m`, while `df` still showed 2.0G.
- `xfs_growfs /var/www/html` while mounted and serving: data blocks 524288 to
  786432 at 4096 bytes, `df` 3.0G; the manifest verified.
- On the laptop, `Get-VM` (Running) recorded first; `Get-VHD` showed the lab
  disk `Dynamic` with no parent, so `baseline-installed` (taken before the
  disk was attached) did not block it; `Resize-VHD` to 6 GiB with the VM
  running: 4294967296 to 6442450944 bytes.
- In the guest the disk still showed 4G, at HCTL `0:0:0:2`; `dmesg` had no
  capacity-change message. Writing `1` to `/sys/class/block/sdb/device/rescan`
  made the kernel read the size again: 6G.
- `parted /dev/sdb print free` warned that the GPT did not use the whole disk
  (the backup table was still at the old end); answered `Fix`, which showed
  2 GiB free after partition 1.
- Recorded `sdb1` in sectors (start `2048s`, end `8386559s`), then `parted
  /dev/sdb resizepart 1 100%`: start unchanged, end `12582878s`, the last 33
  sectors left for the backup GPT. `parted` grew the partition while in use
  without a prompt; `lsblk` showed `sdb1` at 6G at once.
- `pvs` still showed `<4.00g` until `pvresize /dev/sdb1`; then the PV and VG
  were `<6.00g` with `<3.00g` free, left unused for growth, the capacity work
  and the second disk.

### What the Learner Explained

- Predicted every layer correctly: `lvs` 3G with `df` still 2G ("df checks
  the filesystem"), no stop or unmount for `xfs_growfs`, `df` 3G after it,
  only `sdb` growing after the host resize, and `pvs` still 4G after the
  partition grew. Worked out `VFree` once reminded of the figures: about
  1 GiB left plus 2 GiB added.
- Why each layer needs its own grow command: "Layers upon layers. We start
  at lowest level, hardware wise and go up the ladder of abstraction."

### Corrections and Explanations

- The free space `parted` showed is after partition 1, not "after the
  filesystem": `parted` sees partitions only, and its file system column is
  empty for `sdb1` because the partition holds a PV; XFS is two layers up.
- The learner's answer on layers gives the order, not the reason. The
  reason: each layer keeps its own size in its own metadata (the GPT, the PV
  label and VG metadata, the XFS superblock), none watches the layer below,
  and growing is a deliberate choice because the space below may be meant
  for something else.
- The kernel caches a disk's size; Hyper-V did not prompt a rescan here, so
  the guest needed one. `sudo echo 1 > file` fails because the redirection
  runs in the unprivileged shell, hence `tee`.
- XFS grows online but cannot shrink, so growth is done in steps, leaving
  free space in the VG. `parted`'s "You may need to update /etc/fstab" is
  generic: the fstab entry names the filesystem's UUID, which growing does
  not change.
- `Stop-VM` was typed into the VM's shell (`command not found`), the same
  slip as `ssh` in session 3: the prompt shows which machine a command runs
  on.

### Study Material

At the learner's request, the facilitator drew the layers and the order of
the session as a diagram, which proved too small to read, and then as an
interactive page,
[`docs/visuals/lab5-storage-layers.html`](visuals/lab5-storage-layers.html):
every layer on one 0–6 GiB scale, stepped from the start of the session to
`pvresize`, with each step's grow and check commands and the output read in
the session; where each layer records its size; the three ways to get more
space; and the rules learned. It is a facilitator-made summary of this
session's evidence, not learner work. Open the file in a browser; it needs
no server.

### Facilitator Checks

In PowerShell, read-only, before the start: `Get-VM` (off), disks at SCSI 0
locations 0 and 2, the OS disk on a checkpoint's differencing disk and the lab
disk on its own `.vhdx`, and `baseline-installed` the only checkpoint. At the
end, after the learner's `Stop-VM` from the laptop: `Get-VM` showed the VM
off.

### Next

Session 4, part 2: add a second lab disk at SCSI 0 location 3, identify it by
evidence before anything writes to it, partition it, add it to `data` with
`pvcreate` and `vgextend`, and see where `www`'s extents are with
`lvs -o +devices`; then decide whether `www` spans both disks or is moved off
the second with `pvmove`. Then session 5, capacity.

## Lab 5 Session 4, Part 2 — 2026-12-07

Adding a second disk to the volume group, and moving part of the live volume
onto it and back. The learner started the VM, ran the guest commands over SSH
in one Terminal panel tab and the Hyper-V commands in a second; the
facilitator supplied the commands and read the output there. Length: about
1 hour, by the learner's estimate.

### What Was Done

- Starting state after the boot: `/var/www/html` mounted on `data-www`,
  `data` `<6.00g` with `<3.00g` free on one PV, and `www` 3.00g, all on
  `/dev/sdb1(0)`.
- On the laptop, recorded `Get-VM` (Running) and the attached disks, then
  created a 2 GiB dynamic disk, `lab-02`, and attached it at SCSI 0 location 3
  with the VM running.
- Identified it before any write: `sdc`, HCTL `0:0:0:3`, exactly 2147483648
  bytes as `New-VHD` reported, and no signature from `wipefs`.
- With `parted --script`, a GPT table and one partition from 1 MiB to the
  end, named `lvm-data-02`, with the LVM flag. `pvcreate /dev/sdc1`: `pvs`
  showed it with no VG and `Attr` `---`.
- `vgextend data /dev/sdc1`: two PVs, `VSize` 7.99g, `VFree` 4.99g; `www`
  unchanged on `/dev/sdb1(0)`.
- The learner decided that `www` stays on one disk. To see a split first,
  `pvmove /dev/sdb1:0-255 /dev/sdc1` moved 256 extents (1 GiB) while mounted:
  `lvs -o +devices` showed two segments, `/dev/sdc1(0)` and
  `/dev/sdb1(256)`, and `df` still 3.0G. `pvmove /dev/sdc1 /dev/sdb1:0-255`
  moved them back: one segment, `sdc1` fully free. The manifest verified
  before the first move and after each one.
- Unplanned: the learner ran `lvextend -L +1G data/www /dev/sdb1`, which the
  facilitator had given as an example not to run, and said so at once. `www`
  went from 768 to 1024 extents (4 GiB) with XFS still at 3 GiB. Completed
  with `xfs_growfs` rather than reversed with `lvreduce`: data blocks 786432
  to 1048576, `df` 4.0G, `www` still one segment on `/dev/sdb1(0)`, and the
  manifest verified.
- `sdc1` stays in `data`, empty, for session 5's scratch volume: the
  facilitator's suggestion, which the learner accepted as long as it does not
  harm the plan.

### What the Learner Explained

- The evidence for the new disk: "HCTL location and size", and that it is
  "brand new", "unwritten".
- After `pvcreate`: "We got the PV but it is not assigned to any VG yet".
- `vgextend` gives `data` 2 GB more than before and leaves `www` on `sdb1`.
- Why `www` stays on one disk: using both "just introduces more future
  problems in case one fails".
- Retiring a failing disk that can still be read: `pvmove` first to move the
  extents, then `vgreduce`, then detach the disk.

### Corrections and Explanations

- The facilitator first asked for figures from the last session from memory;
  the learner rightly said they had to run the commands to see them.
- Asked which device `www` was on, the learner offered the VG `data`. The VG
  is the pool; the extents are on a PV, then only `/dev/sdb1`.
- The learner called the split "striping". It is a linear volume spanning two
  disks; striping alternates small chunks across disks. Neither keeps a
  second copy.
- The two `lvs` rows were not clear at first: one row per segment, each
  repeating the volume's total size, with the starting extent on that PV in
  brackets.
- The learner expected `df` to change after `pvmove`. It changes where the
  extents are, not how many there are, and XFS does not see it.
- The order for retiring a disk was the learner's; the reason was the
  facilitator's: `vgreduce` refuses a PV whose extents are in use, and
  detaching first would take part of `www` away.
- With two PVs in the VG, a plain `lvextend` may use either; naming the PV at
  the end keeps the volume on one disk.

### Facilitator Checks

In PowerShell, read-only, before the start: `Get-VM` (off), disks at SCSI 0
locations 0 and 2, and `baseline-installed` the only checkpoint. At the
end, after the learner's `Stop-VM` from the laptop: the VM off, with the lab
disks at locations 2 and 3.

### Next

Session 5, capacity: find what is using space, see block exhaustion and inode
exhaustion on a scratch volume placed on `sdc1`, and choose thresholds (open
question 4) and write the check.

## Lab 5 Session 5 — 2026-12-11

Capacity: what uses space, block exhaustion and inode exhaustion on a scratch
volume, and the thresholds. The learner started the VM and ran the guest
commands over SSH in a Terminal panel tab; the facilitator supplied the
commands and read the output there. Length: about 1 hour, by the learner's
estimate.

### What Was Done

- Starting state after the boot: `/var/www/html` mounted on `data-www`,
  `www` 4.00g in one segment on `/dev/sdb1(0)`, `data` 3.99g free (`pvs`:
  `<2.00g` on each PV), and the manifest verified.
- Survey: `df -hT` and `df -i` without the RAM-backed filesystems, and
  `du -xh --max-depth=1 /` sorted with `sort -h`. `/boot` was the fullest by
  blocks (49% of 960M) and `/` the largest inode user (about 126,000, 1%);
  `/usr` was the largest consumer on `/` (4.1G). `du -x /` totalled 4.2G
  against 5.0G used in `df`.
- The gap explained from the data volume: `du` 6.9M of files against `df`
  117M used on the 4G XFS, about 2.7% for XFS's own metadata, which scaled to
  35G covers the 0.8G on `/`.
- `lvcreate -n scratch -L 256M data /dev/sdc1`: `lvs -o +devices` showed it on
  `/dev/sdc1(0)`. `lvcreate` reported an XFS signature at offset 0 and the
  learner answered `y` to wipe it; `blkid` then found none. The signature was
  a stale copy of `www`'s superblock left on `sdc1` by session 4's `pvmove`
  there and back.
- `mkfs.ext4 -L scratch -N 2048`: 262144 1k blocks and 2048 inodes; mounted
  by hand at `/mnt/scratch`, not in `/etc/fstab`. `df`: 246M, 229M available,
  11 inodes already used.
- Block exhaustion: `dd` from `/dev/zero` until `No space left on device`
  (241 MiB): `Use%` 100%, `Avail` 0, inodes 12 used (1%); `touch` of an empty
  file still worked.
- Inode exhaustion, after removing those files: a loop of `touch` in a new
  directory failed at file 2037 with `No space left on device`: `IUse%` 100%,
  `Use%` 1% (54K used). Creating a new file with `tee` failed; appending to an
  existing one with `tee -a` worked.
- `xfs_info /var/www/html`: `isize=512`, `imaxpct=25`.
- Open question 4, thresholds, proposed by the facilitator at the learner's
  request and accepted by the learner: blocks warn 80% and critical 90%,
  `/boot` 70% and 80%; inodes warn 70% and critical 85% on every filesystem.
  The check is to exit 0, 1 or 2 for OK, warn and critical.
- `scratch` was left mounted and full of inodes, for testing the check in
  part 2.

### What the Learner Explained

- Predicted the inode loop would fail at file 2037: 2037 inodes free and one
  taken by `mkdir`. Correct.
- Predicted `Use%` would stay about the same, "since they are empty".
- Predicted which write fails: "we cannot create anything that needs an
  inode, new file/directory. We can append things to an already existing file
  so the -a should work". Correct.
- Why `/boot` gets a stricter threshold: "Kernel updates fail".

### Corrections and Explanations

- `df` and `du` differ: `df` asks the filesystem for its allocated blocks,
  `du` adds up the files it can reach. The learner did not know why they
  differ; the facilitator explained metadata and files hidden under a mount
  point, and showed the first on the data volume. The learner asked which to
  trust for free space: `df`, since a write fails when it reaches zero; `du`
  then finds what is using the space.
- The facilitator first said ext4 would give a 256M filesystem about 16,384
  inodes. Corrected from `/etc/mke2fs.conf`: under 512 MB it is the `small`
  type, with 1 KiB blocks and one inode per 4 KiB, so about 65,536.
- `Avail` is less than `Size` minus `Used` on ext4 because 5% is reserved for
  root, and `df`'s `Use%` is calculated against used plus available, so it
  already counts the reserve.
- The `lvcreate` wipe prompt was the moment the ticket's evidence rule
  applies: freeing extents in LVM does not erase them. The answer should be
  `n` until the signature is explained. It was safe here because `www` was
  mounted from `sdb1` and verified.
- The same error, `No space left on device`, comes from both kinds of
  exhaustion; only `df -h` and `df -i` together tell them apart, so the check
  reads both.
- XFS has no fixed inode count: it allocates inodes from free space up to
  `imaxpct` (25% here), the figure `df -i` shows, and the ceiling can be
  raised while mounted. The learner's `df -i` figures matched it: 4 GiB × 25%
  ÷ 512 bytes = 2,097,152.
- The learner's "kernel updates fail" was completed by the facilitator: `/boot`
  is small, so 80% leaves about 190M, roughly one kernel and its initramfs,
  and an update that runs out partway can leave the new kernel unbootable.
- A line of the facilitator's text was pasted into the shell
  (`command not found`); harmless.

### Facilitator Checks

In PowerShell, read-only, before the start: `Get-VM` (off), disks at SCSI 0
locations 0, 2 and 3, and `baseline-installed` the only checkpoint. At the
end, after the learner's `Stop-VM` from the laptop: the VM off.

### Next

Session 5, part 2: write the capacity check with these thresholds, exiting 0,
1 or 2, and prove it against `scratch`: critical for inodes as it stands, and
for blocks after a `dd` fill. Then decide whether `scratch` stays for the
incident sessions or is removed with `lvremove`.

## Review of Labs 0, 1, 2 and 4 — 2026-12-12

The review package run by the facilitator from a fresh clone at `f7f21f1`
([review](reviews/2026-12-12-labs-0-1-2-4.md)). Static checks: all four test
scripts parse, ShellCheck finds no warnings (10 intended SC2016 notes), 174
relative links resolve. Gitleaks over 71 commits and the tree: no leaks. The
known Mac username path in the early history of two test scripts (26 July to
4 October) is the only privacy finding, so the history stays private; the
publish decision is put to the owner. Next: the learner re-runs
`make test-all` on the Mac; on a full pass, Labs 0, 1, 2 and 4 move to
`reviewed` in the completion matrix.

## Review Test Re-run — 2026-12-12

The learner ran `git pull`, `orb start linux-ops-lab linux-ops-rhel-01` and
`make test-all` on the Mac at about 10:37 UTC. Lab 0 17/17, Lab 1 5/5 and
Lab 2 102/102 passed. Lab 4 failed 2 of 47: on each node, "TCP 80 listens on
every IPv4 and IPv6 address" expected `0.0.0.0:80 [::]:80` and observed
`[::]:80 0.0.0.0:80`, so both listeners were present in a different order.
The comparison sorted on the Mac with a locale-dependent `sort`; the expected
value is in byte order. The facilitator made each compared sort in
`tests/test-lab4.sh` use `LC_ALL=C sort`, as `tests/test-lab2.sh` already
did. Nothing on the nodes was changed. Next: `make test-lab4` again.
- 10:53 UTC: the learner re-ran `make test-lab4` after `git pull`: 47/47.
  Labs 0, 1, 2 and 4 moved to `reviewed`.
