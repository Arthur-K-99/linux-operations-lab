# Ticket 05: Storage, LVM, Capacity, and Persistent Mounts

## Status

Written on 21 November 2026, before the lab starts. The
[plan](../../README.md#plan--decided-15-november-2026) put the start on
Monday 7 December; the owner brought it forward and began the build on
21 November. The target is unchanged: Lab 5 and the gauntlet both finished by
Sunday 14 March 2027.

The lab runs on a new full virtual machine, `linux-ops-rhel-vm-01`: Rocky
Linux 10 under Hyper-V on the owner's Windows laptop, described in the
[architecture](../architecture.md#full-virtual-machine-for-storage-and-boot-work)
and built from [build and teardown](../build-and-teardown.md#full-vm-on-hyper-v).
The OrbStack nodes expose no block device that can be added, removed or
grown, so the lab would fall back to loopback files there, and they have no
boot loader or initramfs of their own. The same machine is used later for the
gauntlet's RAID and GRUB incidents.

Session 0, the build, was done on 21 November and repeated on 28 November
after the laptop's Windows was reinstalled. Session 1 (inventory) was done on
28 November, session 2 (provision) on 30 November, session 3 (move the
data and persist the mount) on 4 December and session 4 (grow) on 5 and
7 December; session 5 (capacity) part 1 was done on 11 December, and
part 2, the capacity check, is next.

## Priority

Normal within the disposable lab. There is no production or external-user impact.

## Request

The node will serve the lab's web page with nginx from `/var/www/html`, on
the root filesystem, with a set of sample data. Move the site's data onto
managed storage:

- Inventory the node's disks, partitions, LVM objects and filesystems, and
  explain from evidence which is which.
- Prepare a dedicated lab disk, added to the VM for this lab, with LVM: a
  physical volume, a volume group and a logical volume, carrying a labelled
  filesystem.
- Mount it by UUID or another stable identifier, persistently, and move the
  site's data onto it without losing any of it.
- Grow it when asked, both the logical volume and the filesystem, and verify
  each.
- Find what is using space, tell a filesystem that is out of blocks from one
  that is out of inodes, and set thresholds that warn before the site fails.

Later in the lab a storage outage will be reported.

## Constraints

- Work only on `linux-ops-rhel-vm-01`. On the laptop, record `Get-VM` before
  any host-side change and touch only this VM, by exact name, and its own disk
  files. Anything else listed is unrelated and stays untouched.
- Never partition, format or wipe a device until it has been identified by
  exact lab-specific evidence, recorded first: its size, its controller
  location as Hyper-V reports it and as the guest sees it, and the absence of
  any existing signature. A name such as `/dev/sdb` on its own is not
  evidence: device names can change between boots.
- Back up `/etc/fstab` before every change to it, and validate the change
  before any reboot.
- Keep the Hyper-V console open for any change that affects booting. It does
  not use the network, so it is the recovery route if the node stops in
  emergency mode.
- SELinux stays enforcing. When a new filesystem is mounted where nginx reads,
  its labels are restored; SELinux is not relaxed to make the site work.
- Use only disposable lab data. The sample data's checksum manifest is the
  reference for "nothing was lost".
- Make host-side disk changes (create, attach, detach, grow) only with the
  commands in [build and teardown](../build-and-teardown.md#lab-disks).
  A virtual disk that has checkpoints cannot be grown until the checkpoints
  are removed.

## Acceptance Criteria

- The data volume is mounted by a stable identifier and survives a controlled
  reboot.
- nginx serves the site from the intended filesystem, not from the directory
  underneath its mount point.
- The logical volume and the filesystem have both been grown, and each growth
  is verified.
- A capacity threshold check, with thresholds the learner chose and can
  justify, detects the reported issue.
- Recovery preserves the sample data: its checksum manifest verifies.
- Every destructive command in the lab's record names a device that was
  identified by evidence first.
- `make test-lab5` passes.

## Deliverables

- `docs/runbooks/lvm-provision-and-expand.md`
- `docs/runbooks/disk-capacity-response.md`
- `docs/incidents/05-storage-capacity-outage.md`
- `tests/test-lab5.sh` and a `test-lab5` Makefile target, including the
  capacity threshold check

## Open Questions

Decided by the learner during the lab, with the reasons recorded:

1. Partition the lab disk first, or use the whole disk as the physical volume?
   (Session 2.)
2. Mount by UUID or by label, and with which options, in particular whether
   the boot should wait for the data volume or carry on without it?
   (Session 3.)
3. Grow by enlarging the disk, by adding a second disk to the volume group, or
   both? (Session 4.)
4. Which thresholds, for blocks and for inodes, and why? (Session 5.)
5. Where `tests/test-lab5.sh` runs. The VM is reachable only from the laptop,
   so `make test-all` on the Mac cannot reach it; Git Bash or WSL on the
   laptop, over SSH, are the candidates. (Session 8.)

## Session Plan

Each session is about 45 minutes and may be split into parts.

0. **Build the node:** verify the installer image and the host; create the VM
   from the documented PowerShell; install Rocky Linux 10.1 from the DVD and
   update it to the current 10.x; set up SSH by key from the laptop for
   `sysadmin`; install nginx serving `/var/www/html` with the sample data;
   take a `baseline-installed` checkpoint. This is setup and is recorded as
   such. Likely two parts.
   - Done 21 November, in one sitting: built with the Hyper-V Manager wizard
     (4 GiB static memory and a 40 GiB disk, the owner's choices), Minimal
     Install, updated to Rocky 10.3, host key checked through the console,
     key login from the laptop, nginx and the sample data with SELinux
     labels restored, and the checkpoint taken with the VM off
     ([lifecycle evidence](../build-and-teardown.md#hyper-v-lifecycle-evidence)).
   - Rebuilt 28 November, after the laptop's Windows was reinstalled and the
     VM lost with it: created from the documented PowerShell, installed with
     Server with GUI by mistake and kept, booting to text, time zone UTC; a
     new SSH key, a new sample data set and manifest, and a new
     `baseline-installed` checkpoint.
1. **Inventory:** read the node's disks, partitions, LVM objects, filesystems,
   mounts and identifiers, and explain the installer's layout. Attach the
   first lab disk from the laptop, and identify it by evidence before anything
   touches it.
   - Done 28 November: the installer's layout read and explained (an EFI
     system partition, `/boot`, and one physical volume whose volume group
     `rl` holds `root` and `swap` with no free space); a 4 GiB lab disk
     attached at SCSI 0 location 2 and identified by its location, exact size
     and the absence of any signature, with nothing written to it
     ([journal](../command-journal.md#lab-5-session-1--2026-11-28)).
2. **Provision:** a physical volume, a volume group, a logical volume and a
   labelled filesystem; mount it by hand and compare it with the installer's
   volumes.
   - Done 30 November: the disk identified again; open question 1 decided as
     partition first, on the facilitator's recommendation (a partition table
     makes the disk look in use to tools that are not LVM-aware); a GPT
     partition `sdb1` from 1 MiB, the physical volume on it, volume group
     `data`, a 2 GiB logical volume `www` with about 2 GiB left free, and XFS
     labelled `webdata`, mounted by hand at `/mnt/webdata`
     ([journal](../command-journal.md#lab-5-session-2--2026-11-30)).
3. **Move the data and persist the mount:** move the site's data onto the
   volume and check it against the manifest; restore the SELinux labels; add
   the `/etc/fstab` entry, validate it, and reboot under control. Show which
   filesystem nginx is serving from.
   - Done 4 December: open question 2 decided as UUID with `nofail`, and
     nginx made to require the mount with a systemd drop-in
     (`RequiresMountsFor=/var/www/html`), so a missing volume stops the site
     but not the boot or SSH; the data copied with `cp -a` and verified
     against the manifest, the old directory kept as a rollback, `/etc/fstab`
     backed up, the entry validated with `findmnt --verify`, labels already
     correct; after a controlled reboot the volume was mounted, nginx served
     from it, and the manifest verified and matched the copy kept on the
     laptop ([journal](../command-journal.md#lab-5-session-3--2026-12-04)).
4. **Grow:** grow the logical volume and the filesystem, verify each layer,
   and compare the ways to get more space.
   - Part 1 done 5 December: open question 3 decided by the learner as both
     ways, over two parts; `www` grown by 1 GiB with `lvextend` and XFS with
     `xfs_growfs` while serving, each layer checked; the lab disk enlarged
     from 4 to 6 GiB with the VM running (the checkpoint does not cover it),
     the guest's view rescanned, the backup GPT moved to the new end, `sdb1`
     grown with its start unchanged, and `pvresize` leaving `data` with
     `<3.00g` free; the manifest verified
     ([journal](../command-journal.md#lab-5-session-4--2026-12-05),
     [layers page](../visuals/lab5-storage-layers.html)).
   - Part 2 done 7 December: a 2 GiB second disk attached at SCSI 0
     location 3, identified by location, size and no signature, partitioned
     and added to `data` with `vgextend`; 1 GiB of `www` moved onto it and
     back with `pvmove` while mounted; the learner decided `www` stays on one
     disk, because spanning two adds a second disk whose failure loses it;
     `www` and XFS grown to 4 GiB (the extend was unplanned); `sdc1` left
     empty in `data` for session 5; the manifest verified
     ([journal](../command-journal.md#lab-5-session-4-part-2--2026-12-07)).
5. **Capacity:** find what is using space; see block exhaustion and inode
   exhaustion on a scratch volume; choose thresholds and write the check.
   - Part 1 done 11 December: space surveyed with `df -h`, `df -i` and
     `du -x`, and `df` against `du` explained; a 256M scratch LV on `sdc1`
     only, ext4 with 2048 inodes, mounted by hand at `/mnt/scratch`; blocks
     filled with `dd` (100% blocks, 1% inodes) and inodes filled with empty
     files (100% inodes, 1% blocks), both with the same error; open
     question 4 decided as thresholds proposed by the facilitator and
     accepted by the learner: blocks 80%/90% (`/boot` 70%/80%), inodes
     70%/85% ([journal](../command-journal.md#lab-5-session-5--2026-12-11)).
6. **Incident, part 1:** a storage outage is reported. Collect evidence and
   change nothing.
7. **Incident, part 2:** recover without losing data, validate across a
   reboot, and write the incident report.
8. **Acceptance tests:** write `tests/test-lab5.sh`; see it fail on a broken
   state, then pass.
9. **Runbooks and close out:** write both runbooks, run all tests, and update
   the completion matrix and README.

## Guided Learning Workflow

The same method as [Ticket 01](01-nginx-service-failure.md#guided-learning-workflow):
the facilitator explains unfamiliar concepts and commands, the learner runs the
meaningful checks and changes, and both interpret the evidence. The learner then
explains the result in their own words. Guidance is expected and is not scored.
