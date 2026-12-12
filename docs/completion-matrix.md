# Completion Matrix

## Status Definitions

- `planned`: scope exists, but no execution evidence has been recorded.
- `attempted`: work or tests started, but one or more deliverables or acceptance
  tests remain incomplete.
- `completed`: required deliverables exist and every acceptance test passes.
- `reviewed`: completed evidence was independently checked for correctness,
  reproducibility, sanitization, and claim support.

An agent-created environment, test, document, or solution does not establish
that the learner personally performed the work. Incident records instead capture
the concepts practiced, important corrections, and what the learner can explain
or repeat after the guided exercise.

## Labs

| Lab | Scope | Status | Acceptance evidence | Learning notes |
| --- | --- | --- | --- | --- |
| 0. Repository, safety, and baseline | MVP | reviewed | `make test-lab0`: 17/17 pass; reviewed 12 Dec 2026, re-run 17/17 ([review](reviews/2026-12-12-labs-0-1-2-4.md)) | Environment setup and node baseline verified |
| 1. Service failure and port ownership | MVP | reviewed | `make test-lab1`: 5/5 pass; reviewed 12 Dec 2026, re-run 5/5 ([review](reviews/2026-12-12-labs-0-1-2-4.md)) | Resolved legacy-httpd conflict, restored nginx, verified port 80 & headers |
| 2. Identity, permissions, sudo, and SSH | MVP | reviewed | `make test-lab2`: 102/102 pass (21 Nov, and with `make test-all` after restarting both nodes); every deliverable exists; reviewed 12 Dec 2026, re-run 102/102 ([review](reviews/2026-12-12-labs-0-1-2-4.md)) | Roles, keys, SSH hardening, deployer sudo rule and setgid/ACL web directory set up 16 Aug and 4 Sep; SSH access and sudo boundary checked on both nodes 6–13 Oct; sudo rule moved to the `deployers` group and nginx added on Rocky 14 Oct; `deployer` published content on both nodes 15 Oct; [permission matrix](permission-matrix.md) written and access decisions made 17 Oct; Ubuntu's `90-incus` removed and Rocky's journal moved to disk 18 Oct; auditor given nginx's logs on Rocky through `adm` and checked across a restart, which found and fixed a gap in its sudo trail, 20 Oct; paused 20 Oct for Lab 4, with the incident, tests and runbooks remaining ([Ticket 02](tickets/02-identity-and-access.md)); resumed 15 Nov in a trimmed form, sessions 7 and 8 dropped, target 6 Dec (decided 1 Nov, kept 15 Nov, [plan](../README.md#plan--decided-15-november-2026)), with a real log rotation on Rocky: the new log was `nginx adm 0640` and nginx wrote into it; a deployment incident reported 15 Nov and its evidence collected 15–16 Nov, nothing changed (session 5); corrected in place as `sysadmin` and validated across a restart 16 Nov, `make test-all` passing (session 6 part 1); [incident report](incidents/02-deployment-permission-failure.md) written 16 Nov (session 6 part 2); `tests/test-lab2.sh` added (written by the facilitator, with the learner's folder check and shared-group check), its first run failed on two files only their owner could update and passed once they were set to 664, the [user-access-and-offboarding](runbooks/user-access-and-offboarding.md) and [SSH-access-recovery](runbooks/ssh-access-recovery.md) runbooks written (drafted by the facilitator, checked through recall questions), both nodes restarted and `make test-all` passed, completed 21 Nov (target was 6 Dec); in the 13 Dec review with Labs 0, 1 and 4 |
| 3. Packages, processes, services, and scheduled work | Extension | planned | — | Parked until the owner restarts it ([plan](../README.md#plan--decided-15-november-2026)) |
| 4. Networking, DNS, and host firewalls | MVP | reviewed | `make test-lab4`: 47/47 pass (7 Nov, and 8 Nov after restarting both nodes); every deliverable exists; reviewed 12 Dec 2026: the re-run failed 2/47 on a locale-dependent sort in the test, fixed in the test, then 47/47 ([review](reviews/2026-12-12-labs-0-1-2-4.md)) | [Ticket 04](tickets/04-networking-and-firewalls.md) written 20 Oct; addresses, routes, resolvers, listeners and name targets mapped, and the [flow table](network-flows.md) drafted 21 Oct; `ufw` enabled on Ubuntu 22 Oct; Ubuntu's allowed and refused flows tested over IPv4 and IPv6 25 Oct; `firewalld` enabled on Rocky with a source-based `lab` zone and its flows tested over IPv4 and IPv6 26 Oct; runtime matched against permanent, every Lab 2 role logged in to Rocky over IPv4 and IPv6, DHCPv4 renewal confirmed and the two tools compared 29 Oct; both firewalls checked across a reboot and the incident's evidence collected 30 Oct; both faults corrected and every HTTP flow validated over IPv4 and IPv6 with no firewall change 1 Nov; [incident report](incidents/04-multi-layer-connectivity-failure.md) written 2 Nov; `tests/test-lab4.sh` added (written by the facilitator), a removed HTTP allow rule on each node failed the expected checks and passed once restored with no other firewall change, and `make test-all` passes, 7 Nov; both nodes restarted and `make test-all` passed again, the [connectivity-troubleshooting](runbooks/connectivity-troubleshooting.md) and [host-firewall-change](runbooks/host-firewall-change.md) runbooks written from the learner's answers, completed 8 Nov (target was 15 Nov) |
| 5. Storage, LVM, capacity, and persistent mounts | MVP | attempted | — | [Ticket 05](tickets/05-storage-and-capacity.md) written 21 Nov; runs on the gauntlet's full VM, `linux-ops-rhel-vm-01` (Rocky Linux 10 under Hyper-V on the Windows laptop, [architecture](architecture.md#full-virtual-machine-for-storage-and-boot-work)); start brought forward from 7 Dec to 21 Nov by the owner; VM built, updated to Rocky 10.3, sample site served and baseline checkpoint taken 21 Nov (session 0, setup); rebuilt 28 Nov after the laptop's Windows was reinstalled (Server with GUI, booting to text); target 14 Mar 2027 with the gauntlet ([plan](../README.md#plan--decided-15-november-2026)) |
| 6. Backup, integrity, and restore | MVP | planned | — | On hold since 15 Nov 2026; comes back only if the 3 Jan 2027 review finds about 6 hours a week ([plan](../README.md#plan--decided-15-november-2026)) |
| 7. Patching, reboots, and change validation | Extension | planned | — | Parked until the owner restarts it ([plan](../README.md#plan--decided-15-november-2026)) |
| 8. RHEL-family security with SELinux | MVP | planned | — | On hold since 15 Nov 2026; comes back only if the 3 Jan 2027 review finds about 6 hours a week, and is the first held lab to drop ([plan](../README.md#plan--decided-15-november-2026)) |
| 9. Bash operations and defensive scripting | MVP | planned | — | On hold since 15 Nov 2026; comes back only if the 3 Jan 2027 review finds about 6 hours a week ([plan](../README.md#plan--decided-15-november-2026)) |
| 10. Ansible multi-distribution configuration | MVP | planned | — | On hold since 15 Nov 2026; comes back only if the 3 Jan 2027 review finds about 6 hours a week ([plan](../README.md#plan--decided-15-november-2026)) |
| 11. Monitoring, alerting, and log investigation | Extension | planned | — | Parked until the owner restarts it ([plan](../README.md#plan--decided-15-november-2026)) |
| 12. Incident gauntlet | MVP | planned | — | Four incidents after Lab 5, target 14 Mar 2027; two are set, a failed disk in a RAID set and a machine that will not boot past GRUB, and both need a full VM because the OrbStack nodes have no boot loader or software RAID (checked 15 Nov; [plan](../README.md#plan--decided-15-november-2026)); the VM was chosen on 21 Nov: `linux-ops-rhel-vm-01`, shared with Lab 5 |
| 13. Optional AWS reproduction | Optional | planned | — | Parked until the owner restarts it ([plan](../README.md#plan--decided-15-november-2026)) |

## Evidence Promotion

1. A ticket and acceptance criteria establish `planned` scope.
2. A command journal, incident draft, or test run moves work to `attempted`.
3. Required deliverables plus passing acceptance tests move work to `completed`.
4. A separate evidence and safety review may move work to `reviewed`.

Failed tests remain visible. Status is not promoted based on narrative alone.
