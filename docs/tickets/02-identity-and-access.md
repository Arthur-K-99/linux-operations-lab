# Ticket 02: Role-Based Access for the Lab Nodes

## Status

**Completed on 21 November 2026**, two weeks before the 6 December target.
`make test-lab2` passes 102 of 102 checks, and after both nodes were
restarted `make test-all` passed (Labs 0, 1, 2 and 4). Sessions 9, 10 and 11
were done together: the tests, the
[user access and offboarding](../runbooks/user-access-and-offboarding.md) and
[SSH access recovery](../runbooks/ssh-access-recovery.md) runbooks, and the
close-out. Next: [Ticket 05](../../README.md#plan--decided-15-november-2026)
(storage), to be written before 7 December.

Paused on 20 October 2026 at the learner's request, to work on
[Ticket 04](04-networking-and-firewalls.md) first. The nodes keep this
ticket's configuration.

**Trimmed close-out, decided 1 November 2026**
([plan](../../README.md#plan--decided-1-november-2026)): resumes in the first
block after Lab 4 closes, and by Monday 16 November at the latest. In order:
the real log rotation check (session 4's open item), the deployment incident
(sessions 5 and 6), the acceptance tests (session 9), the access-and-offboarding
and SSH-recovery runbooks (session 10) and the close-out (session 11);
sessions 10 and 11 may be merged. Sessions 7 and 8 and the third runbook
(Ubuntu and Rocky differences) are dropped. Target: complete by Sunday
6 December 2026. Lab 5 follows from 7 December.

**Resumed 15 November 2026**, a day before the planned block, with the real
log rotation check (session 4 part 4). The deployment incident below was
reported on 15 November, and its evidence was collected on 15 and
16 November with nothing changed (session 5), and it was corrected and
validated on 16 November (session 6 part 1), and
[Incident 02](../incidents/02-deployment-permission-failure.md) was written
the same day (session 6 part 2). Next: the acceptance tests (session 9).

Progress before the pause: the accounts, keys, SSH hardening, sudo rule and shared web
directory were set up on 16 August and 4 September 2026. SSH access was checked
and the hardening finished on 6 and 10 October (session 1). The sudo boundary
was tested on Ubuntu on 12 October and on Rocky on 13 October (session 2).
On 14 October the sudo rule was switched to the `deployers` group on both
nodes, and Rocky was made a web node too, with nginx serving `/var/www/html`.
On 15 October `deployer` published a page on both nodes (session 3). On
17 October the untested access was checked and the
[permission matrix](../permission-matrix.md) written, with the learner's
decisions (session 4 part 1). On 18 October Ubuntu's dormant `90-incus` rule
was removed and Rocky's journal moved to disk (session 4 part 2). On
20 October the auditor got `adm` and nginx's logs on Rocky, and a restart
check found and fixed a gap in its sudo trail (session 4 part 3). On
15 November a real rotation on Rocky gave the new log `nginx adm 0640`, and
nginx wrote into it (session 4 part 4). On 15 and 16 November the
deployment incident's evidence was collected (session 5), and on
16 November it was corrected, validated and written up (session 6). The tests
and the runbooks remain.

## Reported Incident (15 November)

Release r2 of the web page adds a stylesheet in a new `assets/` folder. That
folder, with the site logo in it, was added to the web root on both nodes
earlier on 15 November. The deployer then ran r2 on each node, as `deployer`,
from the release copy in its home directory, with the release's two steps:

```bash
cp ~/release-r2/assets/style.css /var/www/html/assets/
cp ~/release-r2/index.html /var/www/html/
```

- Rocky: both steps succeeded, and Rocky serves release r2.
- Ubuntu: the first step failed with `Permission denied`, so the deployer
  stopped there. Ubuntu still serves the October page.
- No change to nginx, sudo or SSH was reported.

Expected: both nodes serve release r2, and the deployer can deploy it without
an administrator's help.

Resolved on 16 November: see
[Incident 02](../incidents/02-deployment-permission-failure.md).

## Priority

Normal within the disposable lab. There is no production or external-user impact.

## Request

Three roles need access to both lab nodes:

- **deployer** updates website content and may reload, restart or test nginx.
  It must not get any other root access.
- **auditor** reads service logs and status but cannot change services.
- **sysadmin** is the full administrator.

Remote access uses SSH keys only. Root must not log in over SSH.

## Already in Place

See the [command journal](../command-journal.md#lab-2-progress--16-august-and-4-september-2026)
for the sanitized record.

- Role groups `deployers`, `auditors` and `sysops`, with users `deployer`,
  `auditor` and `sysadmin` on both nodes.
- One ED25519 key per role in that user's `authorized_keys`. Private keys stay on
  the control point, outside the repository.
- An sshd drop-in, `10-hardening.conf`, identical on both nodes. It turns off
  root login and password, keyboard-interactive and GSSAPI authentication,
  keeps public-key authentication, limits authentication attempts and disables
  X11 forwarding. Its `10-` name sorts it before the vendors' `50-` files, so
  its values win. It was checked with `sshd -t` before each reload.
- On the control point, the SSH client offers the lab nodes only the lab key of
  the account being logged in to.
- A sudoers include file that lets members of `deployers` run only the nginx
  reload, restart and configuration test as root. It is mode 0440 and was
  checked with `visudo -c`. It named the user `deployer` until 14 October.
- nginx on both nodes, serving `/var/www/html`. Rocky's was installed and
  enabled by `sysadmin` on 14 October.
- `/var/www/html` owned by group `deployers`, with the setgid bit and access and
  default ACLs that give the group read, write and execute.
- `sysadmin` has a password for sudo on both nodes, kept in the owner's
  password manager. SSH remains key-only (12 and 13 October).

## Open Questions

Found on 12 October:

- polkit is not installed on either node, so only root can manage services
  through systemd. If that changes, its rules could grant access that the
  sudoers files do not show.

Found on 13 October:

- On Rocky, `/bin` is a link to `/usr/bin` and comes first in `secure_path`.
  Refused commands are logged as `/bin/...` and allowed ones with the rule's
  `/usr/bin/...` path, so log checks should match the program's base name.

Found on 14 October:

- Running a command through the OrbStack console as a user (`orb -u`) turns on
  systemd lingering for that user, so `deployer` and `auditor` on Ubuntu keep a
  user service manager running with nobody logged in. `userdel` refuses while
  it runs; offboarding has to end sessions and lingering first.

Found on 15 October:

- `deployer`'s umask over SSH is `0002` on Ubuntu and `0022` on Rocky. The web
  directory's setgid bit and default ACL give new pages the same group and mode
  on both nodes.

Found on 17 October:

- Should deployers read nginx's error log to diagnose a failed deployment?
  Today they cannot. Revisit after the deployment incident. Decided
  21 November: no. In Incident 02 the deployer needed only `cp`'s own error
  and `curl`; the auditor and `sysadmin` read the log.

Found on 15 November:

- OrbStack's server detection sends nginx a `HEAD /favicon.ico` alongside
  requests from the control point, which logs a 404 in `access.log` and two
  lines in `error.log`. Tests and log checks must allow for it.

Found on 21 November:

- After `orb restart` of both nodes, OrbStack's forwarding address for
  Rocky's name timed out from the Mac, from Ubuntu and from Rocky itself,
  while Rocky's own address worked and its services and firewall were
  unchanged. A second restart of Rocky brought it back. Lab 0's ping check
  and every by-name check depend on these names; the cause was not found.
- Files must be writable by `deployers`, not only folders (decided
  21 November). A plain `cp` gives a new file the source's mode, so release
  files are installed with `install -m 664`. Ubuntu's nginx package recreates
  `index.nginx-debian.html` at 644 whenever it is missing, so it was kept and
  set to 664.

Found on 16 November:

- A command run as root through the OrbStack console leaves no sudo record,
  so the nodes' change trail covers only changes made through sudo. Ubuntu's
  auth log has no sudo command on 15 November, the day the `assets/` folder
  was added.

Decided in the [permission matrix](../permission-matrix.md#decisions) on
17 October; the changes are in session 4 parts 2 and 3 unless noted:

- The auditor's logs on Rocky. Its journal is kept only in memory, so it loses
  all history at each restart; both nodes restarted on 14 October and the
  auditor lost that day's sudo trail. `/var/log/secure` and
  `/var/log/messages` are root-only, and nginx's logs are `nginx:root 0640`,
  so the auditor cannot read them either. Decided: keep the journal on disk,
  add `auditor` to `adm` and give nginx's logs to `adm`, as on Ubuntu.
  The journal has been on disk since 18 October, with the entries since the
  14 October restart. On 20 October `auditor` joined `adm`, nginx's logs and
  their directory went to `adm`, and the auditor read the journal across a
  restart. That check found `sysadmin`'s sudo trail since 18 October in two
  `root:root` `user-*.journal` files; they were given the journal's group and
  ACL.
- Ubuntu's two dormant full-root rules, `ubuntu ALL=(ALL) NOPASSWD:ALL` in the
  image's `/etc/sudoers.d/90-incus` and `%admin ALL=(ALL) ALL` in
  `/etc/sudoers`. Decided: remove `90-incus`; leave the package's
  `/etc/sudoers` unedited and add a test that fails if an `admin` group
  appears. `90-incus` was removed on 18 October; the test is for session 9.
- Whether `deployers` keep `reload`. Decided: keep `reload`, `restart` and
  `nginx -t`. `restart` re-reads the configuration too, so dropping `reload`
  would only remove the gentler option.
- `sysadmin` has UID 1003 on Ubuntu and 1002 on Rocky. Decided: align every
  role's UID through Ansible in Lab 10, or before Lab 6 if it restores
  `sysadmin`'s files across nodes.
- `sysadmin`'s sudo comes from `sudo` on Ubuntu and `wheel` on Rocky; its role
  group `sysops` is in no rule. Decided: keep it that way; no change.

Resolved:

- Key-only login works for every role on both nodes, password logins are
  refused, and the stale saved host keys for both OrbStack names were replaced
  after console checks (6 and 10 October).
- The control point's agent offered two other keys before the lab key, against
  `MaxAuthTries 3`. The client now offers only the lab key (10 October).
- `PermitRootLogin no` is proven on both nodes: with a temporary key authorized
  for root, sshd accepted the key and still refused the login, logging
  `ROOT LOGIN REFUSED`. The key was then removed (10 October).
- Rocky's `50-redhat.conf` turns on GSSAPI and sets `X11Forwarding yes`. The
  hardening file is now `10-hardening.conf`, so it sorts first by number, and it
  sets `GSSAPIAuthentication no` on both nodes. Rocky now offers only
  `publickey` (10 October).
- `sysadmin`'s password was locked on both nodes from the August setup, so its
  sudo rule, which asks for a password, could never be used. A password was
  chosen over a `NOPASSWD` rule and set on Ubuntu (12 October) and Rocky
  (13 October).
- Refused `sudo -n` attempts are not logged on either node: Rocky's sudo
  1.9.17 behaves like Ubuntu's 1.9.15. Refusals without `-n` are logged as
  `command not allowed`. Tests can rely on `sudo -n` failing, not on the log
  (13 October).
- Rocky had no nginx, so the deployer's rule there named a missing service, and
  its `nginx -t` matched nothing because `/usr/sbin/nginx` did not exist. The
  learner chose to make Rocky a web node so the deployer role is the same on
  both nodes. `sysadmin` installed nginx, pointed it at `/var/www/html` and
  enabled it; the rule's commands now work there (14 October).
- The sudo rule named the user `deployer`. The learner chose the group
  `deployers`, because deploying is a role (13 October). It was switched on
  both nodes and proved with a temporary member of `deployers`, refused before
  the change and allowed after (14 October).
- Rocky's `/` returned 403 because its web directory was empty. A page written
  there by `deployer` got group `deployers` and `rw-rw-r--` from the
  directory's setgid bit and default ACL, and is served with 200 (15 October).

## Constraints

- Keep the OrbStack console path working before changing SSH or sudo. It is the
  recovery route if a change locks the network path.
- Validate sshd with `sshd -t` and sudoers with `visudo -c` before activating a
  change.
- Test what should work and what should be refused.
- Use the lab keys only for this lab, and never commit private keys.

## Acceptance Criteria

- The deployer can perform only the documented deployment operation.
- The auditor can read the intended logs but cannot restart the service.
- Unauthorized SSH and sudo actions fail.
- Root login and password authentication match the documented security decision.
- Permissions persist after content updates and service restarts.
- `make test-lab2` passes, and `make test-all` still passes.

## Deliverables

- A permission matrix showing intended access by role
  ([written 17 October](../permission-matrix.md))
- [`docs/runbooks/user-access-and-offboarding.md`](../runbooks/user-access-and-offboarding.md)
  (written 21 November)
- [`docs/runbooks/ssh-access-recovery.md`](../runbooks/ssh-access-recovery.md)
  (written 21 November)
- [`docs/incidents/02-deployment-permission-failure.md`](../incidents/02-deployment-permission-failure.md)
  (written 16 November)
- [`tests/test-lab2.sh`](../../tests/test-lab2.sh) and a `test-lab2`
  Makefile target (written 21 November; 102 checks)

## Session Plan

Each session takes about 45 minutes. A session can be split or merged as needed.

1. **Check the door:** log in with each role's key on both nodes; confirm that
   password and root attempts are refused; read the effective sshd settings.
   - Part 1, done 6 October: verified Ubuntu's host key through the console,
     replaced a stale saved key and logged in as `deployer` on Ubuntu.
   - Part 2, done 10 October: fixed Rocky's stale host key the same way; logged
     in with every role on both nodes; showed password logins refused; read
     `sshd -T` on both nodes and traced Rocky's extra GSSAPI methods to its
     vendor drop-in. A root attempt failed on too many key offers, which does not
     test `PermitRootLogin`.
   - Part 3, done 10 October: made the client offer only the lab key; proved
     `PermitRootLogin no` with a temporarily authorized root key and removed
     it; renamed the hardening drop-in to `10-hardening.conf` and turned off
     GSSAPI on both nodes, validated with `sshd -t` and `sshd -T` and re-tested
     after reload.
2. **Check the sudo boundary:** for each role, try what is allowed and what is
   not, and find where refusals are logged.
   - Part 1, done 12 October, on Ubuntu: the deployer's `nginx -t` and
     `reload` run (`restart` was not tried) and other commands are refused,
     including the same reload written as `nginx.service`; refusals reach the
     log only without `-n`. The auditor
     cannot list sudo rules or restart nginx through sudo or systemd, and
     reads logs through `adm`. `sysadmin` could not use sudo because its
     password was locked; it now has one, and SSH still refuses passwords.
   - Part 2, done 13 October, on Rocky: set `sysadmin`'s password; the
     deployer's `systemctl reload nginx` is allowed and fails only on the
     missing unit, while `nginx -t` matches no rule; `-n` refusals are not
     logged, as on Ubuntu; the auditor reads only the in-memory journal.
     Chose the `deployers` group for the sudo rule.
3. **Deploy content:** switch the sudo rule to `%deployers` on both nodes with
   `visudo`, validate it, and repeat the allowed and refused tests, including a
   user outside the group. Then, as the deployer, publish a page; check the
   inherited group and ACL; reload nginx and fetch the page. Decide Rocky's web
   role.
   - Part 1, done 14 October, on Ubuntu: chose nginx on Rocky; listed every
     sudo rule and found two that name nobody; switched the rule to
     `%deployers` with `visudo` and proved it with a temporary member of
     `deployers`, refused before and allowed after, while `stop` stayed
     refused; removed the temporary user after turning off its lingering.
   - Part 2, done 14 October, on Rocky, as `sysadmin` over SSH: installed
     nginx, which Rocky leaves stopped and disabled, pointed it at
     `/var/www/html` with `sudoedit`, validated and enabled it; made the same
     rule switch with the same before-and-after tests; read the resulting
     audit trail as `auditor`.
   - Part 3, done 15 October, as `deployer` over SSH: published `index.html`
     on Rocky and read its inherited group, mode and ACL; fetched it with 200
     and no reload; on Ubuntu, overwrote the page and restarted nginx through
     sudo, and the file's owner, group, mode and ACL were unchanged.
4. **Permission matrix:** write down who can do what, based on sessions 1–3.
   - Part 1, done 17 October: filled the untested cells (the deployer's
     `nginx -t` and `restart` on Rocky, the auditor writing the web root, the
     auditor reading nginx's logs and older journal entries); found that the
     auditor on Rocky cannot read nginx's logs and has lost its history since
     the 14 October restart; decided the open questions; wrote the
     [permission matrix](../permission-matrix.md).
   - Part 2, done 18 October, as `sysadmin` over SSH: removed Ubuntu's
     `90-incus` and compared `visudo -c` before and after; on Rocky, set
     `Storage=persistent` in a journald drop-in, checked it with
     `systemd-analyze cat-config`, restarted journald and flushed the journal
     to disk. The new files were `root:root` and the auditor could read
     nothing until `systemd-tmpfiles` applied the journal's boot-time rules;
     after that it read the journal back to the 14 October restart.
   - Part 3, done 20 October, as `sysadmin` over SSH: added `auditor` to
     `adm`; changed logrotate's nginx rule to `create 0640 nginx adm` and
     checked it with `logrotate -d`; changed the existing logs to `adm 0640`;
     found that the package's tmpfiles rule resets `/var/log/nginx` at boot
     and replaced it with `/etc/tmpfiles.d/nginx.conf` for `0751 root:adm`.
     After a restart the auditor read both boots and nginx's logs, but not
     `sysadmin`'s sudo trail since 18 October, which was in a `root:root`
     `user-1002.journal` made before part 2's tmpfiles run. Fixed its group
     and ACL, and the trail read.
   - Part 4, done 15 November, on Rocky, as `auditor` and `sysadmin` over
     SSH: every log made by a nightly rotation since 20 October was
     `nginx adm 0640`; `logrotate.service` was started between two labelled
     requests, and the new `access.log` was `nginx adm 0640` and got the
     second request, while the first stayed in the renamed log.
5. **Incident, part 1:** a deployment is reported as failing. Collect evidence.
   - Done 15 and 16 November, as `deployer` and `auditor` over SSH, with
     nothing changed: reproduced the `Permission denied` in `assets/`;
     Ubuntu served the October page and a 404 for the stylesheet, Rocky
     served r2. Ubuntu's `assets` was `root root 755` with no setgid bit, and
     its ACL entry for `deployers` was cut to `r-x` by the mask, while its
     default entries matched the web root's; Rocky's was `root deployers`
     with setgid. Its modify time was 2 ms before its birth time, so it was
     made elsewhere and moved or copied in with its original attributes. No
     sudo command on 15 November in Ubuntu's auth log. The before state was
     saved to an ignored file for the report.
6. **Incident, part 2:** correct it, validate, and write the incident report.
   - Part 1, done 16 November, over SSH: as `deployer`, an empty folder moved
     in from `/tmp` kept its own group and had no setgid bit, while one made
     in place got `deployers` and setgid. The learner chose to fix `assets`
     in place rather than rebuild it. As `sysadmin` with sudo: `chgrp
     deployers` on `assets` and the logo, `chmod 2775` on `assets` and
     `chmod 664` on the logo, matching Rocky. As `deployer`, both of r2's
     steps then succeeded, and both nodes served r2 and its stylesheet with
     200. After restarting Ubuntu nothing had changed; `auditor` read the
     three sudo commands in the auth log; `make test-all` passed.
   - Part 2, done 16 November: wrote
     [Incident 02](../incidents/02-deployment-permission-failure.md) from the
     learner's root cause and prevention, and checked three of its claims
     with the learner (404 against 403, where the mask came from, and the
     timestamps).
7. **Dropped 1 November 2026 (optional).** **Access problem:** a user reports that they cannot see something they
   should.
8. **Dropped 1 November 2026 (optional).** **Change review:** a proposed sudo change needs checking before it is
   accepted.
9. **Acceptance tests:** write `tests/test-lab2.sh`; see it fail on a broken
   state, then pass.
   - Done 21 November: the learner decided that files, not only folders,
     must be writable by `deployers`, and that deployers keep no access to
     nginx's error log. The facilitator drafted the script, 102 checks, and
     went through it section by section; the learner's point about shared
     groups added a member check for `adm`, `sudo`, `wheel` and
     `systemd-journal`. The first run failed only the file check, on r2's
     `style.css` on both nodes and Ubuntu's nginx default page. The learner
     ran `chmod 664` on `style.css` as `deployer` and on the default page as
     `sysadmin` with sudo, and the run passed. A separate break-it exercise
     was dropped at the learner's request to speed up.
10. **Runbooks:** access and offboarding; SSH access recovery. (The third,
    Ubuntu and Rocky differences, was dropped on 1 November 2026.)
    - Done 21 November: drafted by the facilitator from the recorded
      evidence and checked with two recall questions.
11. **Close out:** run all tests and update the completion matrix and README.
    - Done 21 November, with session 10: both nodes restarted; Rocky's name
      did not answer until a second restart of Rocky; then `make test-all`
      passed, Lab 2 102/102.

## Guided Learning Workflow

The same method as [Ticket 01](01-nginx-service-failure.md#guided-learning-workflow):
the facilitator explains unfamiliar concepts and commands, the learner runs the
meaningful checks and changes, and both interpret the evidence. The learner then
explains the result in their own words. Guidance is expected and is not scored.
