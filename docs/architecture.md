# Lab Architecture

## Status and Provenance

This document describes the Lab 0 environment prepared by a facilitating agent
and, from 21 November 2026, the
[full virtual machine](#full-virtual-machine-for-storage-and-boot-work) added
for Lab 5 and the gauntlet.
It does not establish learner-performed administration or troubleshooting.

## Topology

| Component | Runtime name | Distribution | Role | Current access |
| --- | --- | --- | --- | --- |
| Control point | macOS host | macOS | Operator terminal; later Ansible control | Local terminal |
| Ubuntu node | `linux-ops-lab` | Ubuntu 24.04 LTS | Web/service incident node | OrbStack console |
| RHEL-family node | `linux-ops-rhel-01` | Rocky Linux 9 | Cross-distribution managed node | OrbStack console |

```text
                    outbound HTTPS to approved repositories
                                      ^
                                      |
macOS control point ---- private OrbStack network ----+
                         |                             |
                 linux-ops-lab              linux-ops-rhel-01
                 Ubuntu 24.04 LTS            Rocky Linux 9
```

The macOS host is the smallest practical control point for the MVP. A separate
Ubuntu control machine is unnecessary until an operational requirement proves
otherwise. Ansible and SSH-key access are not claimed at this stage.

## Resource Model

Each managed node has an OrbStack allocation of:

- 2 effective CPUs
- 2 GiB effective memory
- 20 GiB machine storage

OrbStack guests can display the shared runtime's full processor, memory, and
backing-filesystem values. The effective CPU and memory controls are visible in
the guests' cgroup limits, while the configured storage allocation is visible
through OrbStack. Public evidence must not confuse the shared backing pool with
resources dedicated to one node.

Both guests currently use the OrbStack-provided kernel and `systemd` as PID 1.
The user-space distributions differ even though the kernel build is shared by
the runtime.

## Network Boundary

- Both nodes receive private runtime addresses. Addresses are intentionally
  omitted from public evidence.
- The nodes resolve each other by their OrbStack-local names and communicate
  over the private path.
- Outbound DNS and HTTPS are allowed for approved distribution repositories.
- Neither node has a cloud instance, public cloud address, or intentionally
  configured router port-forward.
- The host's global port-forwarding policy is outside this repository and is not
  changed because doing so could affect unrelated machines. Run the lab only on
  a trusted local network until the guest firewall exercises are complete.

The future firewall labs will define explicit source, destination, protocol, and
port rules inside each guest.

## Isolation and Safety

`linux-ops-rhel-01` was created with OrbStack's isolated-machine mode, which
disables host file sharing and integration mounts. The previously prepared
`linux-ops-lab` machine is dedicated to this project but is not in isolated
mode. It can see runtime integration mounts, so destructive storage exercises
must never target devices or paths based only on guest-wide discovery output.

Safety rules:

1. Operate only on the two runtime names in the topology table.
2. Never use OrbStack's all-machines flags for this project.
3. Never run a no-argument stop command, which would stop the entire runtime.
4. Identify destructive storage targets from exact, lab-specific evidence.
5. Keep raw discovery output out of Git when it exposes host paths, unrelated
   machine names, runtime IDs, addresses, or local usernames.
6. Keep facilitator fault-injection details outside the learner-facing tree.

## Full Virtual Machine for Storage and Boot Work

Added on 21 November 2026, when [Ticket 05](tickets/05-storage-and-capacity.md)
was written and before the machine was built. The OrbStack nodes boot the
runtime's shared kernel with an empty `/boot`, have no GRUB and no software
RAID, and expose no block device that can be added, removed or grown. Lab 5
and the gauntlet's RAID and GRUB incidents therefore run on a separate full
virtual machine, chosen by the owner on 21 November.

| Component | Runtime name | Distribution | Role | Access |
| --- | --- | --- | --- | --- |
| Hypervisor host and control point | Windows laptop | Windows with Hyper-V | Runs the VM; operator terminal; PowerShell for host-side disk changes | Local |
| Full VM | `linux-ops-rhel-vm-01` | Rocky Linux 10 | Storage node for Lab 5; RAID and boot node for the gauntlet | Hyper-V console; SSH from the laptop once configured |

```text
Windows laptop (Hyper-V host; control point for this node)
   |
   +-- Hyper-V "Default Switch" (NAT and DHCP; reachable only from the laptop)
          |
          linux-ops-rhel-vm-01   Rocky Linux 10: own kernel, GRUB, SELinux
            SCSI 0, location 0   OS disk, 40 GiB
            SCSI 0, location 1   DVD drive (installer; empty after install)
            SCSI 0, location 2+  lab disks, added and removed in sessions
```

### Why Hyper-V and Rocky Linux 10

- Hyper-V is the hypervisor already running on the laptop. VMware
  Workstation would run on top of it through the Windows Hypervisor Platform,
  which is slower and has functional limits.
- Virtual disks can be created, attached, detached and grown from PowerShell,
  and disks on the SCSI controller can be grown while the VM runs. That keeps
  setup, teardown and fault injection exact and scriptable.
- Checkpoints give a fast rollback for exercises that break the boot.
- Rocky Linux 10 was the owner's choice, from an installer image he already
  had (10.1, updated to the current 10.x after installation). It is the same
  RHEL family as `linux-ops-rhel-01` (Rocky 9) one major version later: LVM,
  XFS, `firewalld` and `dnf` work the same way. Lab 5's commands and runbooks
  are checked on Rocky 10 only.

### Resources

- Generation 2 (UEFI), Secure Boot with the Microsoft UEFI Certificate
  Authority template (the installer and the installed system boot with it on)
- 2 virtual processors; processor compatibility mode off, because Rocky 10
  requires the x86-64-v3 instruction set and that mode hides it
- 4 GiB static memory (the owner's choice; the host has plenty)
- 40 GiB dynamically expanding OS disk, in the host's default virtual hard
  disk folder; lab disks are small, dynamically
  expanding and added per session
- Standard checkpoints, taken by hand; automatic checkpoints off
- Since the rebuild on 28 November (after the laptop's Windows was
  reinstalled): Rocky Linux 10 Server with GUI instead of the first build's
  Minimal Install, booting to the text `multi-user.target`; time zone UTC.
  The disk layout is the installer's automatic one in both builds

### Differences from the OrbStack Nodes

- The VM has its own kernel, initramfs and GRUB, so a reboot is a real boot
  that reads `/etc/fstab`. A mistake there can stop the boot in emergency
  mode. The Hyper-V console does not use the network and is the recovery
  route.
- SELinux is enforcing, as on a normal Rocky install. It is disabled on
  `linux-ops-rhel-01`.
- The Default Switch hands out addresses by DHCP and its subnet can change
  when Windows restarts, so the VM's address is read each session, not
  recorded. The VM is not reachable from the Mac, so its tests run from the
  laptop and `make test-all` on the Mac does not cover it.
- Disk names such as `sda` are not stable identifiers. Before any disk is
  formatted, Lab 5's first session checks how Hyper-V's controller location
  appears in the guest.

### Safety Rules for This Node

1. Operate only on `linux-ops-rhel-vm-01`, by exact name. Record `Get-VM`
   before host-side changes; never pipe all VMs into a stop, remove or
   checkpoint command.
2. The VM's files and installer images live outside the repository, in the
   folder named in [build and teardown](build-and-teardown.md#full-vm-on-hyper-v).
3. Never attach a physical (pass-through) disk to this VM.
4. Identify every destructive storage target from exact, lab-specific
   evidence: size, controller location, and no existing signature.
5. A virtual disk with checkpoints cannot be grown: remove the checkpoints
   first, or add another disk instead.
6. Keep fault-injection details in the ignored `facilitator-private/`
   folder on the laptop, as on the Mac.

## Operational Vocabulary

- A **distribution** is the user-space operating system and package ecosystem,
  such as Ubuntu or Rocky Linux.
- The **kernel** manages hardware-facing resources and system calls. In this
  runtime, both distributions share an OrbStack-provided kernel build.
- A **shell** interprets interactive commands; Bash is available in both nodes.
- An **init system** starts and supervises system services; both nodes use
  `systemd`.
- A **process** is a running program instance. A **daemon** is a long-running
  background process.
- A **service unit** tells `systemd` how to manage a service. A **socket** is an
  operating-system communication endpoint. A **listening port** is a network
  socket waiting for connections.

A service's unit state, process state, and port ownership are related but are not
the same observation. That distinction is central to the first incident.

## Why the Baseline Matters

An incident responder needs a known comparison point. Distribution versions,
kernel, resource controls, mounts, routes, resolvers, enabled units, and time
synchronization determine which tools and defaults apply and whether a symptom
is new, expected, or outside the incident's scope.
