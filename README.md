# Linux Operations Engineering Lab

This is an interactive Linux administration and troubleshooting project using
Ubuntu LTS and Rocky Linux 9. It is being built one lab at a time, with emphasis
on preserved evidence, safe recovery, reproducible tests, and clear limits on
what the evidence proves.

## About This Copy

This is a public snapshot of a private working repository, taken on
12 December 2026 after the review of Labs 0, 1, 2 and 4
([review](docs/reviews/2026-12-12-labs-0-1-2-4.md)). Its history starts at
the snapshot; the full commit history stays private because its early commits
carry a local machine path. The snapshot is refreshed at later milestones.

## Current Status

- Lab 0 foundation: completed; 17/17 acceptance tests pass
- Lab 1 service/port incident: completed; 5/5 acceptance tests pass
- Lab 2 identity and access: completed on 21 November; `make test-lab2`
  passes 102/102, and `make test-all` passed after restarting both nodes.
  Accounts, keys, SSH hardening and the
  `deployers` sudo rule are in place, nginx serves `/var/www/html` on both
  nodes, SSH access and the sudo boundary were checked on both nodes, and
  `deployer` published content on both (6–15 October); a
  [permission matrix](docs/permission-matrix.md) records intended access and
  the learner's decisions (17 October); Ubuntu's dormant `90-incus` rule was
  removed and Rocky's journal moved to disk (18 October); on Rocky the auditor
  got nginx's logs through `adm` and kept its access across a restart, after a
  gap in its sudo trail was fixed (20 October); paused on 20 October;
  resumed in a trimmed form on 15 November, when a real log rotation on Rocky
  gave the new log `nginx adm 0640` and nginx wrote into it; a deployment
  incident reported on 15 November had its evidence collected on 15 and
  16 November, and it was corrected, validated and written up as
  [Incident 02](docs/incidents/02-deployment-permission-failure.md) the same
  day; on 21 November `tests/test-lab2.sh` was added and first failed on two
  files only their owner could update, which were fixed, and the
  [user-access-and-offboarding](docs/runbooks/user-access-and-offboarding.md)
  and [SSH-access-recovery](docs/runbooks/ssh-access-recovery.md) runbooks
  were written, two weeks before the 6 December target
  ([plan](#plan--decided-15-november-2026))
- Lab 4 networking and host firewalls: completed on 8 November;
  `make test-lab4` passes 47/47. Both nodes mapped and a
  [network-flow table](docs/network-flows.md) drafted (21 October); `ufw`
  on Ubuntu (22 and 25 October) and `firewalld` on Rocky with a source-based
  `lab` zone (26 and 29 October), with allowed and refused flows tested over
  IPv4 and IPv6; a reported incident diagnosed (30 October), corrected
  (1 November) and written up as
  [Incident 04](docs/incidents/04-multi-layer-connectivity-failure.md)
  (2 November); the tests added, with a removed HTTP allow rule on each node
  failing the expected checks and passing once restored (7 November); both
  nodes restarted with every test passing, and the
  [connectivity-troubleshooting](docs/runbooks/connectivity-troubleshooting.md)
  and [host-firewall-change](docs/runbooks/host-firewall-change.md) runbooks
  written (8 November), a week before the 15 November target
- Lab 5 storage: [Ticket 05](docs/tickets/05-storage-and-capacity.md)
  written on 21 November; runs on a new Hyper-V virtual machine,
  `linux-ops-rhel-vm-01` (Rocky Linux 10), built on 21 November (session 0)
  and rebuilt on 28 November after the laptop's Windows was reinstalled, with
  the sample site and a baseline checkpoint; inventory done and the first lab
  disk attached and identified (session 1, 28 November); the disk partitioned
  and an LVM volume with a labelled XFS filesystem built on it, mounted by
  hand (session 2, 30 November); the site's data moved onto it and the mount
  persisted by UUID, with nginx requiring it, verified across a reboot
  (session 3, 4 December); the volume and filesystem grown into free space
  and the lab disk enlarged from 4 to 6 GiB, each layer verified (session 4
  part 1, 5 December); a second disk added to the volume group and part of
  the live volume moved onto it and back, the site's volume kept on one disk
  (session 4 part 2, 7 December); block and inode exhaustion seen on a
  scratch volume and the capacity thresholds chosen (session 5 part 1,
  11 December); the capacity check (session 5 part 2) is next
- Completed learner incidents: 3
  ([01: nginx port conflict](docs/incidents/01-nginx-port-conflict.md),
  [02: deployment permission failure](docs/incidents/02-deployment-permission-failure.md),
  [04: multi-layer connectivity failure](docs/incidents/04-multi-layer-connectivity-failure.md))
- Review of Labs 0, 1, 2 and 4: done on Saturday 12 December
  ([review](docs/reviews/2026-12-12-labs-0-1-2-4.md)); static checks and the
  secret scan clean, every test passing on re-run after a test-ordering fix
  in Lab 4, all four labs now `reviewed`; a clean public copy is published
  as `linux-operations-lab`
- Cloud resources: none

The environment setup and initial checks were performed by a facilitating agent.
They are setup evidence, not evidence of learner-performed administration or
troubleshooting.

## Plan — decided 15 November 2026

The owner asked whether a Linux certification would help the CV more than this
lab. It would not: none of the Dublin job postings asks for one, but all of
them test Linux skill in interviews. So the lab stays, trimmed to the owner's
real pace of about 2.5 hours a week. This was the owner's decision. It
replaces the [plan of 1 November](#plan--decided-1-november-2026), which
assumed about 6 hours a week from 7 December.

1. **Lab 2, trimmed, by Sunday 6 December 2026**, as already planned
   (completed on 21 November). It
   restarts from [Ticket 02](docs/tickets/02-identity-and-access.md) on Monday
   16 November at 20:30 with the real log rotation check, then sessions 5 and
   6 (the deployment incident), session 9 (the tests), and sessions 10 and 11
   (the access-and-offboarding and SSH-recovery runbooks and the close-out),
   which may be merged. Sessions 7 and 8 and the third runbook (Ubuntu and
   Rocky differences) stay dropped.
2. **Review, Sunday 13 December 2026.** Run the
   [review package](docs/curriculum.md#review-package-to-bring-back) on
   Labs 0, 1, 2 and 4, and decide, with the facilitator's help, between a
   clean public copy of this repository and keeping it private. The early
   history carries the owner's local username in two test scripts, so the
   history cannot be published as it stands. The same day, one Linux project
   line for the CV is drafted in the owner's private records from the reviewed
   evidence, worded to match it (the sessions were guided). This brings the
   review, the publish decision and the CV line forward from the job-ready
   milestone of Sunday 31 January 2027, which stays: that day the review is
   run again on any lab finished since.
3. **Lab 5, then the gauntlet, from Monday 7 December 2026 to Sunday
   14 March 2027.** Lab 5 (storage) first, then a four-incident gauntlet
   (Lab 12). Two of the four incidents are set: a failed disk in a redundant
   array of independent disks (RAID) set, and a machine that will not boot
   past the GRand Unified Bootloader (GRUB). The other two are chosen when the
   gauntlet's ticket is written. Ticket 05 (storage) has to be written before
   7 December. Neither set incident can run on the current nodes (checked on
   15 November): both boot OrbStack's shared kernel with an empty `/boot` and
   no GRUB, and neither has Linux software RAID. Both incidents therefore need
   a full virtual machine with its own boot loader and virtual disks, on the
   Mac or on the owner's Windows laptop. The choice, and whether Lab 5 also
   uses that machine, is made when Ticket 05 is written, and the machine is
   added to [the architecture](docs/architecture.md) before it is used.
   Decided on 21 November, when Ticket 05 was written: Hyper-V on the
   Windows laptop, a Rocky Linux 10 machine named `linux-ops-rhel-vm-01`,
   and Lab 5 uses it too
   ([architecture](docs/architecture.md#full-virtual-machine-for-storage-and-boot-work)).
   The owner brought Lab 5's start forward to 21 November.
4. **Labs 6, 8, 9 and 10 on hold.** They come back only if the review on
   Sunday 3 January 2027 finds the owner has been doing about 6 hours a week.
   Lab 8 (SELinux) is the first of them to drop. From 16 November each journal
   entry records the session's length, so that the review can measure the
   hours.
5. **No Linux certification.** After the lab, the owner's study goes to the
   Cisco Certified Network Professional (CCNP) Data Center core exam from
   Monday 15 March 2027. AZ-104 happens only if a check on Sunday 2 May 2027
   triggers it.

The extension and optional labs (3, 7, 11 and 13) stay parked: they remain
`planned` and start only when the owner says so.

**What 14 March delivers.** On this plan the lab closes with Labs 0, 1, 2, 4
and 5 and the gauntlet. That is short of the curriculum's
[MVP](docs/curriculum.md#definition-of-the-mvp), which also requires backup
exercises and an Ansible run that changes nothing the second time (Labs 6 and
10). Unless the 3 January review brings those labs back, the result is
described as those labs, not as the MVP.

**Why the trim.** At about 2.5 hours a week, the fourteen weeks from
7 December to 14 March give roughly 30 to 35 hours once Christmas is allowed
for: enough for Lab 5 and the gauntlet, not for the six labs the 1 November
plan put there at about 6 hours a week.

**Study hours.** About 2.5 hours a week, in place of the 1 November figures
(about 4 hours a week until 6 December and about 6 from 7 December). Two
rules from 1 November are unchanged: a missed block is made up on Sunday
morning at 11:00, and from Saturday 9 January 2027 every second Saturday block
is one of the owner's data-centre interview drills, not a lab session.

### Plan — decided 1 November 2026

Replaced on 15 November. It is summarised here because older records link to
it; the full text is in this file's Git history (for example at commit
`a20a637`). The owner had asked whether to carry on with this lab. The plan:
finish Lab 4 (done on 8 November), close Lab 2 in a trimmed form by
6 December, then the rest of the MVP (Labs 5, 6, 8, 9 and 10, then the
gauntlet) at about 6 hours a week by 14 March 2027, with a job-ready milestone
on 31 January 2027 (the review package, the publish decision and the CV
lines), and after the lab the CCNP Data Center core. A first version that day
parked the project from 7 December for a CCNA renewal exam; it was corrected
when the owner's Cisco account showed the CCNA already extended to July 2028.

## Evidence Boundary

Nothing in this repository should be treated as a resume claim until the
relevant lab is completed, its acceptance tests pass, and the evidence is
independently reviewed. Incident reports record the concepts practiced,
important corrections, and what the learner can explain or repeat afterward.

Fault-injection instructions and facilitator-only notes are not part of the
learner-facing repository.

## Safety Boundary

- The core lab is local and disposable; it creates no cloud resources.
- Only machines named in [the architecture](docs/architecture.md) are in scope.
- Private keys, credentials, state files, raw captures, and facilitator notes
  are excluded from Git.
- Public evidence must omit private addresses, host paths, local usernames,
  account identifiers, and unrelated machine details.
- Billable AWS work is optional and requires separate approval.

## Working Method

Labs are guided by default. The facilitator explains concepts and unfamiliar
commands, the learner runs the meaningful checks and changes, and both interpret
the evidence together. The learner then explains the result in their own words
and participates in validation.

One or two optional minimal-hint capstone incidents may be used later to test
retention. They are not required to complete or publish the project.

See:

- [Curriculum](docs/curriculum.md): purpose, labs 0–13, the MVP definition and
  working standards
- [Architecture](docs/architecture.md)
- [Build and teardown](docs/build-and-teardown.md)
- [Completion matrix](docs/completion-matrix.md)
- [Command journal](docs/command-journal.md)
- [Current learner ticket: Ticket 05 (storage), written 21 November](docs/tickets/05-storage-and-capacity.md)
- [Previous ticket, completed 21 November](docs/tickets/02-identity-and-access.md)
- [Lab 4 ticket, completed 8 November](docs/tickets/04-networking-and-firewalls.md)
- [Lab 1 ticket](docs/tickets/01-nginx-service-failure.md)
