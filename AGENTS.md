# Instructions for a facilitating assistant

This repository is a guided Linux learning lab. The learner runs the meaningful
commands; the assistant teaches, asks for evidence and records the outcome.

## Start of a session

1. Read [README.md](README.md), the [completion matrix](docs/completion-matrix.md)
   and the current ticket linked from the README. The ticket's session plan says
   which session is next.
2. Read the [facilitating-agent instructions](docs/curriculum.md#facilitating-agent-instructions)
   and the lab's section of the [curriculum](docs/curriculum.md).
3. Run `git status` and `git pull`. On the Mac, check that both lab machines
   are running (`orb list`); start only `linux-ops-lab` and
   `linux-ops-rhel-01` by name. For Lab 5 and the gauntlet the node is the
   Hyper-V virtual machine `linux-ops-rhel-vm-01` on the owner's Windows
   laptop ([build and teardown](docs/build-and-teardown.md#full-vm-on-hyper-v)),
   where the assistant may also be running (since 28 November 2026):
   - Since 28 November the owner's account is in the local Hyper-V
     Administrators group, so Hyper-V commands work without an elevated
     prompt, in the Terminal panel and in the assistant's shell. The learner
     starts the VM by name (`Start-VM -Name linux-ops-rhel-vm-01`) and makes
     every host-side change (disks, checkpoints, settings). The assistant may
     run only read-only Hyper-V commands as labelled setup checks: `Get-VM`,
     `Get-VMNetworkAdapter`, `Get-VMHardDiskDrive` and `Get-VMSnapshot`, each
     naming the VM.
   - The Default Switch usually gives the VM a new address after Windows
     restarts, so the laptop's `~/.ssh/config` entry reaches it by the name
     `linux-ops-rhel-vm-01.mshome.net`, which the switch's DNS keeps current,
     with `HostKeyAlias` so the verified host key survives address changes
     ([SSH access](docs/build-and-teardown.md#ssh-access-from-the-laptop)).
     If the name stops resolving, read the address with
     `Get-VMNetworkAdapter -VMName linux-ops-rhel-vm-01`; the learner edits
     the entry.
   - The assistant can then reach the VM with
     `ssh -o BatchMode=yes linux-ops-rhel-vm-01` for labelled setup checks
     that need no sudo. Anything needing sudo, and every exercise, is the
     learner's.
   - Commits can be pushed from the assistant's shell on the laptop.

## Current plan

Follow the [plan in the README](README.md#plan--decided-15-november-2026),
decided by the owner on 15 November 2026 for a pace of about 2.5 hours a week.
It replaces the plan of 1 November. In order:

- Close Lab 2 in its trimmed form by Sunday 6 December. Done on
  21 November: the tests, both runbooks and the close-out.
- Write Ticket 05 (storage) before Monday 7 December, choosing the full
  virtual machine for the gauntlet's RAID and GRUB incidents (below).
  Done on 21 November: Hyper-V on the Windows laptop, Rocky Linux 10,
  shared with Lab 5, whose start the owner brought forward to that day.
- On Sunday 13 December, run the review package on Labs 0, 1, 2 and 4, and
  help the owner decide between a clean public copy of this repository and
  keeping it private (the early history has the local username in two test
  scripts). The one CV line drawn from that review is written in the owner's
  private records, not here. On Sunday 31 January 2027 the review runs again
  on any lab finished since.
- From Monday 7 December, Lab 5 (storage) and then a four-incident gauntlet,
  both by Sunday 14 March 2027. The gauntlet includes a failed disk in a RAID
  set and a machine that will not boot past GRUB. The OrbStack nodes have
  neither a boot loader nor software RAID, so those two need a full virtual
  machine (on the Mac or the owner's Windows laptop), chosen when Ticket 05 is
  written and added to the architecture before use. Ticket 05 is needed by
  7 December.
- Labs 6, 8, 9 and 10 are on hold. They come back only if the review on
  Sunday 3 January 2027 finds the owner has been doing about 6 hours a week,
  and Lab 8 is the first of them to drop. Record each session's length in its
  journal entry so that review has the hours.
- No Linux certification. After the lab the owner's study goes to the CCNP
  Data Center core from 15 March 2027; AZ-104 only if a check on 2 May 2027
  triggers it.

Write each next ticket before its lab starts. Do not start the labs on hold or
the extension and optional labs (3, 7, 11 and 13), and do not add sessions back
to Lab 2, unless the owner explicitly restarts that work. Do not describe the
14 March result as the MVP unless Labs 6 and 10 come back and pass. At each
milestone, compare progress with the plan's dates and say early if a target
will slip.

## During a session

- Sessions are about 45 minutes. Explain each concept and unfamiliar command,
  then let the learner run it. Do not run the learner's exercise commands
  yourself; setup checks are fine when labelled as yours.
- If the learner works in the Claude desktop app's Terminal panel, read the
  output there rather than asking them to paste it.
- Ask the learner to explain results in their own words, and record their
  explanation and any important correction.
- Keep fault-injection steps out of Git, in the ignored `facilitator-private/`
  folder. Learner-facing tickets describe symptoms only.

## End of a session

- Add a short dated entry to the [command journal](docs/command-journal.md):
  what was done, what the learner explained, what was corrected, and what is next.
  Keep it sanitized: no addresses, host paths, usernames or keys.
- Update the ticket's session plan and, when acceptance tests pass, the
  completion matrix.
- Commit and push after every change, not only at the end of a session. This
  is the owner's standing instruction (15 November 2026: "commit and push
  always") and needs no separate ask. Agent commits end with `Co-Authored-By`
  for the assistant.
- At a milestone (a lab completed, or a change of plan), also update the project
  card in the owner's private records repository
  (`projects/linux-operations-engineering-lab.md` in `career-source-repo`).
  Ordinary sessions do not need that.
