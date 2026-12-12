# Runbook: SSH Access Recovery

## Purpose and Applicability
Procedure for a lab role that cannot log in over Secure Shell (SSH), and for
an sshd change that locks the network path, on Ubuntu 24.04 LTS (unit `ssh`)
and Rocky Linux 9 (unit `sshd`). Written in Lab 2 session 10 (21 November
2026) by the facilitator from the lab's recorded evidence: the stale host
keys of 6 and 10 October, the attempt limit and root refusal of 10 October,
and the hardening drop-in. The learner's answers on it are in the
[command journal](../command-journal.md).

## Preconditions and Safety Warnings
- **The OrbStack console is the way back in:** `orb -m <node> -u root`. It
  uses neither the network nor sshd, so no SSH or firewall setting can lock
  it. Open it before changing sshd.
- **Keep one SSH session open while changing sshd, and test with new ones.**
  An open session survives a reload, so it proves nothing about the change.
- **Check before every reload:** `sudo sshd -t` must print nothing. Preview
  the result with `sudo sshd -T`.
- **Do not get in by weakening the door.** No password logins, no root login
  and no `StrictHostKeyChecking=no` to work around a refusal; find the cause.
- Do not test a role through `orb -u <user>`, which turns on lingering; use
  SSH with the role's own key.

## Expected Healthy State
1. sshd is active on both nodes, and TCP 22 is allowed from the lab networks
   only ([flow table](../network-flows.md)).
2. `sshd -T`: `permitrootlogin no`, `passwordauthentication no`,
   `kbdinteractiveauthentication no`, `gssapiauthentication no`,
   `pubkeyauthentication yes`, `maxauthtries 3`, `x11forwarding no`, from
   `/etc/ssh/sshd_config.d/10-hardening.conf`, the same file on both nodes.
3. Each role logs in with its own key on the first attempt.
4. `make test-lab2` passes.

## Procedure

### 1. Read the Client's Message
```bash
ssh -v <role>@<node>.orb.local true
```
`-v` shows which keys the client offers and what the server answers. The
message points to the layer:

| Message | Likely cause | Go to |
| --- | --- | --- |
| `REMOTE HOST IDENTIFICATION HAS CHANGED` | The saved host key does not match | Step 2 |
| `Too many authentication failures` | Other keys offered first, against `MaxAuthTries 3` | Step 3 |
| `Permission denied (publickey)` | The key was not accepted, or the account is refused | Step 4 |
| `Connection refused` or a timeout | sshd is not listening, or the firewall or path drops it | Step 5 |

### 2. A Changed Host Key
Compare the key the server presents with the key read inside the node through
the console, a channel that does not depend on the network or the name:
```bash
ssh-keyscan -t ed25519 <node>.orb.local 2>/dev/null | ssh-keygen -lf -
orb -m <node> -u root ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```
If they match, the saved entry is stale: remove it and reconnect.
```bash
ssh-keygen -R <node>.orb.local
```
If they do not match, stop: something else answers for that name. On
6 October the stale entry came from August, when `StrictHostKeyChecking=no`
had saved OrbStack's own SSH server key under the node names. `accept-new`
is the safe setting for scripts.

### 3. Too Many Authentication Failures
```bash
ssh -G <role>@<node>.orb.local | grep -E '^(identityfile|identitiesonly) '
```
sshd counts every key the client offers. If the agent's keys come before the
lab key, the limit is reached before the right key is tried (10 October).
The control point's lab `Host` block sets `IdentityFile` to the key named
after the remote user (`id_%r`) and `IdentitiesOnly yes`, so one key is
offered. For a one-off: `ssh -o IdentitiesOnly=yes -i <key> ...`.

### 4. The Key Is Not Accepted
The client is told only which methods can continue; the reason is in the
server's log. Read it through the console, or as `auditor`:
```bash
journalctl -u ssh --since -15min    # Ubuntu; also /var/log/auth.log
journalctl -u sshd --since -15min   # Rocky
```
- `Authentication refused: bad ownership or modes`: `StrictModes yes`
  refuses a home, `.ssh` or `authorized_keys` that others can write. Fix with
  `chmod 700 ~<role>/.ssh`, `chmod 600 ~<role>/.ssh/authorized_keys` and
  `chown` to the role.
- No `Accepted publickey` and no refusal line: the offered key is not in
  `authorized_keys`. Compare fingerprints with `ssh-keygen -lf` on both ends.
- `ROOT LOGIN REFUSED`: `PermitRootLogin no` is working as intended.
- `User ... account has expired`, or a locked account: the account was
  offboarded ([user access and offboarding](user-access-and-offboarding.md)).

### 5. Connection Refused or Timed Out
```bash
orb -m <node> -u root sh -c 'systemctl status ssh sshd --no-pager; ss -tlnp "sport = :22"'
```
If sshd will not start after a change, `sshd -t` names the bad line; fix the
drop-in from the console. Most settings keep the first value read, and the
`10-` name sorts the hardening file before the vendors' `50-` files. If sshd
listens, follow the
[connectivity troubleshooting runbook](connectivity-troubleshooting.md). If a
node's name stops answering after a restart while its own address works,
OrbStack's forwarding for that name may be stale; on 21 November a second
`orb restart` of Rocky brought it back.

### 6. Validate
Log in with a new SSH connection as each affected role, then run
`make test-lab2`, which checks the effective settings, the key files and a
login for every role on both nodes.

## Rollback
For an sshd change: restore the drop-in from the copy taken before the change
(in root's home, not in `sshd_config.d`, where any `*.conf` file is read),
run `sshd -t`, reload, and test with a new connection.

## Commands Used in the Lab
```bash
ssh-keygen -R <node>.orb.local                       # 6 and 10 October
ssh -G deployer@linux-ops-lab.orb.local
sudo sshd -t && sudo sshd -T | grep -E 'permitrootlogin|passwordauthentication'
sudo systemctl reload ssh                            # Ubuntu; sshd on Rocky
journalctl -u ssh --since today | grep 'ROOT LOGIN REFUSED'
make test-lab2
```
