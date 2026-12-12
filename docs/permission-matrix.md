# Permission Matrix

Intended access for the three Lab 2 roles on both nodes, what grants or blocks
each action, and the evidence. Written in session 4 (17 October 2026) from the
results of sessions 1–3 and that day's checks, and updated on 18 and 20 October
as the changes are made; dates refer to entries in the
[command journal](command-journal.md). Since 21 November
[`tests/test-lab2.sh`](../tests/test-lab2.sh) checks the nodes against this
matrix on every run (`make test-lab2`).

- **Yes** / **No**: intended, and what the nodes do.
- **Gap**: intended, but a node does not do it yet. See
  [Changes still to make](#changes-still-to-make).
- *Not tested*: follows from the configuration, but nobody has tried it.

## Roles

| | `deployer` | `auditor` | `sysadmin` |
| --- | --- | --- | --- |
| Job | Publishes web content; tests, reloads and restarts nginx | Reads logs and service status; changes nothing | Full administrator |
| Role group | `deployers` | `auditors` | `sysops` |
| Other groups, Ubuntu / Rocky | — | `adm` / `adm` and `systemd-journal` | `sudo` / `wheel` |
| UID, Ubuntu / Rocky | 1000 / 1000 | 1001 / 1001 | 1003 / 1002 |
| Password | Locked | Locked | Set; used only by sudo |

Every role logs in with its own ED25519 key. Private keys stay on the control
point, outside the repository.

## SSH

| Action | `deployer` | `auditor` | `sysadmin` | Granted or blocked by | Evidence |
| --- | --- | --- | --- | --- | --- |
| Log in with the role's own key | Yes | Yes | Yes | The user's `authorized_keys` | Both nodes, 6 and 10 Oct |
| Log in with a password | No | No | No | `PasswordAuthentication no` and `KbdInteractiveAuthentication no` in `10-hardening.conf` | Both nodes, 10 Oct |
| Log in as `root`, even with an authorized key | No | No | No | `PermitRootLogin no` | Both nodes, 10 Oct: key accepted, login refused |

## Web Content

| Action | `deployer` | `auditor` | `sysadmin` | Granted or blocked by | Evidence |
| --- | --- | --- | --- | --- | --- |
| Create, edit and delete pages in `/var/www/html` | Yes | No | Through sudo only | Directory group `deployers` with setgid; ACL `group:deployers:rwx`, access and default; everyone else `other::r-x` | Deployer both nodes, 15 Oct; auditor refused both nodes, 17 Oct; sysadmin *not tested* |
| Read pages | Yes | Yes | Yes | `other` has `r-x` on the directory and `r--` on pages | nginx serves `200` on both nodes, 15 and 17 Oct |

- A page a deployer creates gets group `deployers` and `rw-rw-r--` from the
  setgid bit and default ACL, whatever the writer's umask (`0002` on Ubuntu,
  `0022` on Rocky). Overwriting a page keeps its owner, group, mode and ACL.
- nginx's workers are not in `deployers`; they read pages through `other`.
- Write access to the directory lets a deployer delete any file in it,
  including root-owned ones such as Ubuntu's `index.nginx-debian.html`.
- Every file, not only every folder, must be writable by `deployers`
  (decided 21 November), so that any member can update any page. A plain
  `cp` gives a new file the source's mode, and a 644 source leaves the group
  `r--`, so release files are installed with `install -m 664`. r2's
  `style.css` and Ubuntu's `index.nginx-debian.html` were set to 664 on
  21 November; the default page was kept, because the nginx package
  recreates it at 644 whenever it is missing.

## nginx Service

| Action | `deployer` | `auditor` | `sysadmin` | Granted or blocked by | Evidence |
| --- | --- | --- | --- | --- | --- |
| `sudo nginx -t` | Yes, no password | No | Yes | `50-deployer`: `%deployers ALL=(root) NOPASSWD:` with the three commands; the auditor has no sudo rule | Deployer Ubuntu 12 Oct, Rocky 17 Oct |
| `sudo systemctl reload nginx` | Yes, no password | No | Yes | As above | Deployer Ubuntu 12 Oct, Rocky 14 and 17 Oct; auditor refused both nodes, 14 Oct |
| `sudo systemctl restart nginx` | Yes, no password | No | Yes | As above | Deployer Ubuntu 15 Oct, Rocky 17 Oct; auditor refused Ubuntu 12 Oct, Rocky *not tested* |
| Any other command as root, such as `stop` or `reload nginx.service` | No | No | Yes | sudo matches the command and its arguments exactly | Deployer refused Ubuntu 12 Oct, Rocky 13 Oct; a temporary `deployers` member refused `stop` on both nodes, 14 Oct |
| `systemctl reload` or `restart` without sudo | No | No | No | polkit is not installed, so systemd lets only root manage units | Auditor Ubuntu 12 Oct; deployer Rocky 17 Oct |
| `systemctl status nginx` | Yes | Yes | Yes | Needs no privilege; log lines appear only for users who can read the journal | Deployer Ubuntu 12 Oct, without log lines |
| Edit nginx's configuration | No | No | Yes, with `sudoedit` | The configuration files are root's | Sysadmin Rocky 14 Oct; deployer and auditor *not tested* |
| List own sudo rules, `sudo -l` | Yes, no password | No | Yes, with password | Listing needs a password unless one of the user's rules is `NOPASSWD`; the auditor's password is locked | Deployer Ubuntu 12 Oct, Rocky 17 Oct; auditor refused Ubuntu 12 Oct, Rocky 17 Oct |

## Logs

The auditor is meant to read every log on both nodes: the journal with its
history, the sudo and login trail, and nginx's access and error logs.

| Action | `deployer` | `auditor` | `sysadmin` | Granted or blocked by | Evidence |
| --- | --- | --- | --- | --- | --- |
| Read the journal since the last boot | No | Yes | Yes, through sudo | Ubuntu: `adm`, through an ACL on the journal files; Rocky: `systemd-journal`, the journal files' group, or `adm`, through an ACL | Auditor Ubuntu 12 Oct, Rocky 13 Oct and, from the disk, 18 and 20 Oct |
| Read the journal from earlier boots | No | Yes | Yes, through sudo | Both nodes keep the journal in `/var/log/journal`. Rocky kept it in memory (`Storage=auto` without that directory) until 18 Oct and now has `Storage=persistent` in `journald.conf.d/50-persistent.conf`; `systemd-tmpfiles` sets the directories' group and ACLs. Rocky's boots before 14 Oct are lost | 17 Oct: Ubuntu holds three boots back to 4 Oct. 20 Oct: after a restart, the auditor on Rocky reads two boots, back to the 14 Oct restart |
| Read the sudo and login trail | No | Yes | Yes, through sudo | Ubuntu: `auth.log` is `syslog:adm 0640`, and the journal. Rocky: the journal; `/var/log/secure` stays `root:root 0600`. On disk, a user's sudo lines go to that user's `user-UID.journal`, which must carry the journal's group and ACL | Auditor Rocky 13 Oct (`secure` refused), 17 Oct (the 14 Oct trail gone), 20 Oct: after the restart, `sysadmin`'s trail since 18 Oct was unreadable in a `root:root` `user-1002.journal`; readable after the fix |
| Read nginx's access and error logs | No | Yes | Yes, through sudo | Ubuntu: `www-data:adm 0640` in a `root:adm 0755` directory. Rocky: `nginx:adm 0640` (older `.gz` logs `root:adm 0640`) in a `root:adm 0751` directory; logrotate creates new logs with `create 0640 nginx adm` | Auditor 17 Oct: read on Ubuntu, refused on Rocky. 20 Oct: read and listed on Rocky, before and after a restart. 15 Nov: a real rotation on Rocky created `access.log` as `nginx:adm 0640`, and nginx wrote to it |

On Rocky, `/var/log/nginx` is `0751`: `adm` can list it, and everyone else
can only pass through, which nginx's workers (user `nginx`) need to reopen
their logs after a rotation. The package's `/usr/lib/tmpfiles.d/nginx.conf`
resets the directory to `0711 root:root` at every boot, so
`/etc/tmpfiles.d/nginx.conf` replaces it with the same lines and
`751 root adm`. The two `-20261016.gz` logs were `root:root 0644`, readable by
anyone, until 20 October: nginx had created the originals with mode 0644
before the first rotation.

## Administration

| Action | `deployer` | `auditor` | `sysadmin` | Granted or blocked by | Evidence |
| --- | --- | --- | --- | --- | --- |
| Any command as root | No | No | Yes, with its password | Ubuntu `%sudo ALL=(ALL:ALL) ALL`; Rocky `%wheel ALL=(ALL) ALL`. `sysops` is in no rule | Sysadmin Ubuntu 12 Oct, Rocky 13 Oct |
| Install packages, manage accounts, edit sudoers | No | No | Yes, through sudo | As above | Sysadmin Rocky 14 Oct |

## Rules Outside the Roles

- **OrbStack console.** OrbStack's default user has `NOPASSWD: ALL` in
  `/etc/sudoers.d/orbstack` on both nodes, and `orb -u root` opens a root shell
  directly. This is the recovery path the ticket requires, and it is outside the
  role model. Running a command as another user through the console turns on
  systemd lingering for that user.
- **Ubuntu `90-incus`**, removed on 18 October. It held
  `ubuntu ALL=(ALL) NOPASSWD:ALL`, for a user that did not exist. No package
  owned the file, and the node has no cloud-init to recreate it.
- **Ubuntu `/etc/sudoers`.** `%admin ALL=(ALL) ALL`, for a group that does not
  exist. The file belongs to the `sudo` package, and its header asks for local
  rules to go in `/etc/sudoers.d/`.
- **polkit** is not installed on either node. If it were, its rules could let
  users manage services without any sudoers line showing it.
- **Lingering.** On Ubuntu, `deployer` and `auditor` linger because of earlier
  console use, so each keeps a user service manager running with nobody logged
  in. Offboarding has to end it before `userdel`.

## Decisions

Made by the learner on 17 October 2026, and the last two on 21 November.

| Question | Decision | Learner's reason |
| --- | --- | --- |
| Does `deployers` keep `reload`? | Keep `reload`, `restart` and `nginx -t`, as the ticket requests | The role needs them |
| How does the auditor get its logs on Rocky? | Keep the journal on disk; add `auditor` to `adm`; have logrotate create nginx's logs as group `adm` | The same mechanism as Ubuntu |
| What happens to Ubuntu's dormant full-root rules? | Remove `90-incus`. Leave `/etc/sudoers` unedited and add a test that fails if an `admin` group appears | Follow the usual practice of keeping local rules in `/etc/sudoers.d/` |
| Should `sysadmin`'s UIDs be aligned? | Yes, through Ansible in Lab 10, with fixed UIDs for every role | Automation |
| Where does `sysadmin`'s sudo come from? | Keep `sudo` on Ubuntu and `wheel` on Rocky; `sysops` stays the role's label | The usual practice for local administrator accounts |
| Must files, not only folders, be writable by `deployers`? (21 Nov) | Yes; release files are installed with `install -m 664` | Chosen with the facilitator's recommendation: deploying is a role, as for the sudo rule on 13 October |
| Should deployers read nginx's error log? (21 Nov) | No; they ask the auditor or `sysadmin` | Chosen with the facilitator's recommendation: in Incident 02 `cp`'s error and `curl` were enough, and the narrow grant would need an ACL kept across every rotation |

Notes on the decisions:

- `restart` also re-reads nginx's configuration, so dropping `reload` would
  remove no power, only the gentler option. With a broken configuration,
  `reload` leaves nginx running on the old one, while `restart` leaves it
  stopped. Neither node's `nginx.service` sets `Restart=`, so a crashed nginx
  stays down until someone restarts it.
- The learner first chose to remove both dormant rules. Editing `/etc/sudoers`
  would make the next `sudo` upgrade ask whether to keep the local copy, and
  `unattended-upgrades` holds back packages that would ask. The learner then
  chose to leave the file unedited.
- If Lab 6 restores `sysadmin`'s files on the other node, the UIDs have to be
  aligned before then.

## Changes Still To Make

1. Done 18 October. Rocky: keep the journal on disk with a journald drop-in
   setting `Storage=persistent`. journald created `/var/log/journal` as
   `root:root` with no ACL, so the auditor could not read it until
   `systemd-tmpfiles --create --prefix /var/log/journal` applied the boot-time
   rules from `/usr/lib/tmpfiles.d/systemd.conf`.
2. Done 20 October. Rocky: added `auditor` to `adm`; changed logrotate's
   nginx rule to `create 0640 nginx adm`; changed the existing logs to group
   `adm` and the two world-readable ones to `0640`; set `/var/log/nginx` to
   `0751 root:adm` through a same-named file in `/etc/tmpfiles.d/`.
3. Done 18 October. Ubuntu: remove `/etc/sudoers.d/90-incus` and check with
   `visudo -c`, which now parses `/etc/sudoers`, `50-deployer`, `README` and
   `orbstack`.
4. Done 20 October. Restarted Rocky and repeated the auditor's checks. The
   journal, its earlier boot and nginx's logs read; `sysadmin`'s sudo trail
   since 18 October did not, because `user-1001.journal` and
   `user-1002.journal` were made before `systemd-tmpfiles` ran and kept
   `root:root`. They were given group `systemd-journal` and the `adm` and
   `wheel` ACL entries.
5. Done 15 November. Rocky: a real rotation with the new logrotate rule
   created `access.log` as `nginx:adm 0640`, and nginx wrote to it.

## Open Questions

None. The last one, whether deployers should read nginx's error log, was
decided on 21 November (see [Decisions](#decisions)).
