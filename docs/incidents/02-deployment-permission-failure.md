# Incident 02: Deployment Blocked by a Moved-In Folder

## Status
Resolved on 16 November 2026. The incident was reported on 15 November.
Evidence was collected on 15 and 16 November (Lab 2 session 5), and the fault
was corrected and validated on 16 November (session 6). The sessions were
guided: the facilitator set up the fault before the report, explained each
command and drafted this report from the learner's explanations and the
session evidence ([command journal](../command-journal.md)), and the learner
ran the diagnostic and corrective commands.

## Concepts Practiced and Learning Notes
- **Inheritance happens only at creation.** A folder's setgid bit and default
  ACL act on what is created inside it. A folder made elsewhere and moved in
  by `mv` between filesystems, `cp -a`, `cp -p`, `rsync -a` or `tar` keeps
  its own owner, group, mode and timestamps. A plain `cp` creates a new file,
  which follows the destination folder's rules.
- **The ACL mask.** On a file with an ACL, the mask caps the named entries and
  the owning group, but not `other`, and `chmod`'s group digit sets the mask.
  `group:deployers:rwx #effective:r-x` means that the entry is intact and the
  mask cuts it.
- **404 is not 403.** A 404 means the file is not there; a 403 means it is
  there and the web server cannot read it. Here nginx was never blocked: the
  stylesheet was missing because the copy had failed.
- **Timestamps as evidence.** A folder modified before its birth time has had
  an older timestamp copied onto it, so it was made somewhere else.
- **Compare with a working node.** Rocky's `assets`, made in place, showed the
  intended state line by line.
- **A missing record is not proof.** No sudo record shows that a change did
  not go through sudo; it does not show who made it.
- **Least disruptive.** The site still worked and only the deployment was
  broken, so the fix changed attributes in place, removed nothing and changed
  nothing that visitors could see.
- **Test a hypothesis harmlessly.** Two empty folders, one moved in and one
  made in place, reproduced the mechanism without touching `assets`.

## Reported Symptoms
From the [ticket](../tickets/02-identity-and-access.md#reported-incident-15-november):
release r2 adds a stylesheet in a new `assets/` folder, which was added to the
web root on both nodes earlier on 15 November. The deployer ran r2's two steps
on each node:

```bash
cp ~/release-r2/assets/style.css /var/www/html/assets/
cp ~/release-r2/index.html /var/www/html/
```

- Rocky: both steps succeeded, and Rocky serves r2.
- Ubuntu: the first step failed with `Permission denied`, so the deployer
  stopped. Ubuntu still served the October page.
- No change to nginx, sudo or SSH was reported.

## Expected State
Both nodes serve release r2 with its stylesheet, and `deployer` deploys it
with no administrator's help. Every folder in the web root has group
`deployers`, the setgid bit and an ACL that gives `deployers` `rwx`, so new
content gets group `deployers` (the [permission matrix](../permission-matrix.md),
web content).

## Scope and Impact
- `linux-ops-lab` (Ubuntu 24.04 LTS): `/var/www/html/assets` and the logo in
  it. `deployer` could read and enter `assets` but not create files in it, so
  release r2 stopped at its first step.
- Ubuntu kept serving its October page. The logo returned 200 throughout, and
  `assets/style.css` returned 404 because it did not exist.
- `linux-ops-rhel-01` (Rocky Linux 9) was not affected.
- Disposable lab; no external users.

## Timeline
Times are the nodes' local time (EST, five hours behind UTC).
- **15 Nov 09:49**: `assets` and its logo were put in place on both nodes,
  on Ubuntu as root outside sudo. Release r2 was deployed on Rocky.
- **15 Nov 09:56–10:35** (session 5): the failure reproduced, scope checked
  and the two `assets` folders compared. Nothing was changed.
- **16 Nov 14:07–14:17**: the change trail checked and the before state saved.
- **16 Nov 14:39**: the hypothesis tested with two empty folders.
- **16 Nov 14:59**: `assets` and the logo corrected as `sysadmin` with sudo.
- **16 Nov 15:02**: `deployer` ran r2 on Ubuntu.
- **16 Nov 15:12**: Ubuntu restarted. Validation afterwards, and
  `make test-all` passed at 15:15.

## Evidence Collected
1. The failure, reproduced as `deployer`:
   ```text
   $ ssh deployer@linux-ops-lab.orb.local 'cp ~/release-r2/assets/style.css /var/www/html/assets/'
   cp: cannot create regular file '/var/www/html/assets/style.css': Permission denied
   ```
   The refusal is in `assets/`, one level below the web root, where
   `deployer` can still write.
2. What each node served, from the control point (each page's heading, then
   the stylesheet's status):
   ```text
   <h1>Ubuntu: deployed by deployer at Thu Oct 15 03:18:32 PM EDT 2026</h1>
   linux-ops-lab stylesheet: 404
   <h1>Rocky: release r2</h1>
   linux-ops-rhel-01 stylesheet: 200
   ```
3. `ls -ld /var/www/html /var/www/html/assets` as `deployer` on both nodes:
   ```text
   == linux-ops-lab
   drwxrwsr-x+ 1 root deployers 78 Nov 15 09:49 /var/www/html
   drwxr-xr-x+ 1 root root      16 Nov 15 09:49 /var/www/html/assets
   == linux-ops-rhel-01
   drwxrwsr-x+ 1 root deployers 32 Nov 15 09:49 /var/www/html
   drwxrwsr-x+ 1 root deployers 34 Nov 15 09:49 /var/www/html/assets
   ```
   Ubuntu's `assets` has group `root`, no group write and no setgid bit.
4. `getfacl /var/www/html/assets` on Ubuntu:
   ```text
   # owner: root
   # group: root
   user::rwx
   group::rwx      #effective:r-x
   group:deployers:rwx     #effective:r-x
   mask::r-x
   other::r-x
   default:user::rwx
   default:group::rwx
   default:group:deployers:rwx
   default:mask::rwx
   default:other::r-x
   ```
   There is no `# flags: -s-` line. The `default:` entries are the same as
   the web root's, so the folder inherited them when it was created, and
   something set its group and mode afterwards.
5. The logo, and the folder's birth and modify times:
   ```text
   -rw-r--r--+ 1 root root 239 Nov 15 09:49 logo.svg
   /var/www/html/assets  birth 2026-11-15 09:49:04.194594293 -0500  modify 2026-11-15 09:49:04.192594281 -0500
   ```
   The folder was modified 2 milliseconds before it was born, so its
   timestamps were copied from somewhere else.
6. As `auditor`, 15 November's sudo commands in Ubuntu's auth log:
   `grep "^2026-11-15" /var/log/auth.log | grep "COMMAND="` printed nothing.

Items 3 to 5 were saved to a file in the ignored `artifacts/` folder before
the correction.

### How the Change Was Made
No sudo record exists on Ubuntu for 15 November. Root cannot log in over SSH,
and a root shell opened through sudo would itself be logged, so the change was
made by root outside sudo. The facilitator confirmed that the fault was set up
through the OrbStack console, which logs in as root. Nothing on the node
records who made the change.

## Hypotheses
1. *Something changed `assets` after it was created*: the learner's first
   hypothesis, from the timestamps. Refined: `assets` was made elsewhere and
   brought in by a tool that keeps the original attributes. Supported by the
   inherited `default:` entries, the modify time before the birth time and
   the folder test below.
2. *An administrator changed it through sudo*: ruled out; the auth log has no
   sudo command that day.
3. *nginx could not read the files*: raised when the root cause was first put
   into words, and ruled out. The logo returned 200, and the stylesheet's 404
   came from the failed copy.

Test of hypothesis 1, as `deployer` on Ubuntu (both folders removed in the
same command):

```text
$ ssh deployer@linux-ops-lab.orb.local 'mkdir /tmp/mvtest && mv /tmp/mvtest /var/www/html/ && mkdir /var/www/html/mktest && ls -ld /var/www/html/mvtest /var/www/html/mktest; rmdir /var/www/html/mvtest /var/www/html/mktest'
drwxrwsr-x+ 1 deployer deployers 0 Nov 16 14:39 /var/www/html/mktest
drwxrwxr-x+ 1 deployer deployer  0 Nov 16 14:39 /var/www/html/mvtest
```

On these nodes `/tmp` is a separate in-memory filesystem (tmpfs), so `mv`
copies the folder and deletes the original. The moved folder kept the
creator's own group and had no setgid bit; the folder made in place got
`deployers` and setgid. The moved folder kept a mask of `rwx` only because
`deployer` creates folders with mode 775.

## Root Cause
`assets` was made outside the web root as `root`, with group `root` and mode
755, and moved in by a tool that kept those attributes. So it never got the
web root's group or setgid bit, and mode 755 on a folder with an ACL set the
mask to `r-x`, which cut the `deployers` entry from `rwx` to `r-x`. `deployer`
could no longer create files in it. Rocky's `assets` was made in place, so it
inherited group `deployers`, setgid and a mask of `rwx`.

The evidence could not show which tool was used. The fault was set up with
`mv` from `/tmp`.

## Corrective Action
Decision: correct the attributes in place rather than delete and rebuild the
folder. In the learner's words: "no removal of files and folders, just
permission, group changes". A rebuild would have deleted Ubuntu's only copy
of the logo, which had been moved out of `/tmp`, not copied.

As `sysadmin` with sudo:

```text
$ ssh -t sysadmin@linux-ops-lab.orb.local 'sudo chgrp deployers /var/www/html/assets /var/www/html/assets/logo.svg && sudo chmod 2775 /var/www/html/assets && sudo chmod 664 /var/www/html/assets/logo.svg && ls -la /var/www/html/assets'
drwxrwsr-x+ 1 root deployers  16 Nov 15 09:49 .
drwxrwsr-x+ 1 root deployers  78 Nov 16 14:39 ..
-rw-rw-r--+ 1 root deployers 239 Nov 15 09:49 logo.svg
```

In `chmod 2775`, the `2` sets setgid, and on a file with an ACL the group
digit `7` sets the mask, so one command restored both. `assets` and the logo
now match Rocky's.

## Validation
- As `deployer`, both of r2's steps succeeded. The new `style.css` is
  `-rw-r--r--+ deployer deployers`: it got group `deployers` from the setgid
  bit.
- From the control point, both nodes serve release r2, and both stylesheets
  return 200.
- After `orb restart linux-ops-lab`: `assets` and its files unchanged, nginx
  `active`, the page still r2.
- As `auditor`, 16 November's `COMMAND=` lines in the auth log are the three
  `sysadmin` commands of the correction.
- `make test-all`: Labs 0, 1 and 4 pass.
- Not tested: a second member of `deployers` updating the files (see Open
  Item).

## Prevention and Earlier Detection
- **Create content in place, or copy it in with a plain `cp`** (the
  learner's). Do not bring content built elsewhere into the web root with
  `mv`, `cp -a`, `cp -p`, `rsync -a` or `tar`, which keep its original
  attributes. If a tool has to, check the result.
- **Test every folder under the web root** (the learner's, in
  `tests/test-lab2.sh` since 21 November): group `deployers`, the setgid bit,
  a mask of `rwx`, and `deployers` in the access and default ACLs. The test
  fails on a folder like this one before a deployer runs into it. Every file
  is checked too, for group `deployers` with read and write.
- **Make changes through an audited path** (as in Incident 04): as a named
  account through sudo, so that they are logged. Keep the OrbStack console for
  recovery.

## Open Item (Resolved 21 November)
A plain `cp` asks for the source file's mode, and a default ACL cannot add
permissions that were not asked for. Release r2's `style.css` is 644, so the
copies on both nodes had a mask of `r--`, and only their owner `deployer`
could overwrite them. There was no effect while `deployer` is the only member
of `deployers`.

Resolved in Lab 2 session 9: the learner decided that every file in the web
root must be writable by `deployers`, and `tests/test-lab2.sh` checks it. Its
first run failed on both `style.css` copies and on Ubuntu's nginx default
page; `deployer` ran `chmod 664` on `style.css` and `sysadmin` on the default
page, and the run passed. Release steps now install files with
`install -m 664`, which the test's probe release exercises on every run.

## Commands Used
```bash
ssh deployer@linux-ops-lab.orb.local 'cp ~/release-r2/assets/style.css /var/www/html/assets/'
for n in linux-ops-lab linux-ops-rhel-01; do curl -s http://$n.orb.local/ | grep '<h1>'; curl -s -o /dev/null -w "$n stylesheet: %{http_code}\n" http://$n.orb.local/assets/style.css; done
ssh deployer@<node>.orb.local 'ls -ld /var/www/html /var/www/html/assets'
ssh deployer@linux-ops-lab.orb.local 'getfacl /var/www/html/assets'
ssh deployer@linux-ops-lab.orb.local 'ls -l /var/www/html/assets; stat -c "%n  birth %w  modify %y" /var/www/html/assets'
ssh auditor@linux-ops-lab.orb.local 'grep "^2026-11-15" /var/log/auth.log | grep "COMMAND="'
ssh deployer@linux-ops-lab.orb.local 'ls -ld …; getfacl -p …; stat …' > artifacts/lab2-incident/ubuntu-assets-before.txt
ssh deployer@linux-ops-lab.orb.local 'mkdir /tmp/mvtest && mv /tmp/mvtest /var/www/html/ && mkdir /var/www/html/mktest && ls -ld …; rmdir …'
ssh -t sysadmin@linux-ops-lab.orb.local 'sudo chgrp deployers … && sudo chmod 2775 … && sudo chmod 664 … && ls -la /var/www/html/assets'
ssh deployer@linux-ops-lab.orb.local 'cp ~/release-r2/assets/style.css /var/www/html/assets/ && cp ~/release-r2/index.html /var/www/html/ && ls -l /var/www/html/assets'
orb restart linux-ops-lab
ssh deployer@linux-ops-lab.orb.local 'ls -la /var/www/html/assets; systemctl is-active nginx'
ssh auditor@linux-ops-lab.orb.local 'grep "^2026-11-16" /var/log/auth.log | grep "COMMAND="'
make test-all 2>&1 | grep acceptance
```

## Sanitization Notes
The lab's node names and role accounts are shown. No addresses, credentials,
keys or host paths are included, and the saved before-state file stays in the
ignored `artifacts/` folder.
