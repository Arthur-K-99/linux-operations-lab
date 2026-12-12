# Build and Teardown

## Safety Warning

OrbStack machine deletion is permanent. Use only the exact names below. Do not
substitute `--all`, and do not run `orb stop` without explicit machine names.

This procedure creates no cloud or billable resources.

The OrbStack nodes come first. The Hyper-V virtual machine for Lab 5 and the
gauntlet is in [Full VM on Hyper-V](#full-vm-on-hyper-v).

## Prerequisites

- OrbStack installed and running
- `orb` available on the command path
- Apple silicon for the commands as currently tested; another architecture
  requires an explicit image and compatibility review

Before building, record the existing inventory:

```bash
orb list
```

Any machine not named `linux-ops-lab` or `linux-ops-rhel-01` is unrelated to
this project and must remain untouched.

## Create the Nodes

The current Ubuntu machine existed before this repository and contains a
facilitator-seeded incident. Do not recreate it while that incident is active.
A future clean rebuild uses:

```bash
orb create \
  --cpus 2 \
  --memory 2G \
  --disk 20G \
  ubuntu:24.04 \
  linux-ops-lab
```

That command creates a clean Ubuntu node; it does not recreate an incident.
Fault injection is deliberately separate from learner-facing build steps.

Create the Rocky node:

```bash
orb create \
  --cpus 2 \
  --memory 2G \
  --disk 20G \
  --isolated \
  rocky:9 \
  linux-ops-rhel-01
```

On the tested OrbStack release, Rocky attempts to mount the kernel debug
filesystem even though the lightweight runtime does not expose it. The failed
mount makes `systemd` report `degraded`. The lab does not use debugfs, so apply
the narrow compatibility setting and clear only that failure:

```bash
orb -m linux-ops-rhel-01 -u root \
  systemctl mask sys-kernel-debug.mount

orb -m linux-ops-rhel-01 -u root \
  systemctl reset-failed sys-kernel-debug.mount
```

Do not generalize this compatibility step to a normal VM or physical Rocky
server.

## Enter a Node

```bash
orb -m linux-ops-lab
orb -m linux-ops-rhel-01
```

OrbStack console access is the initial bootstrap path. Network SSH and
least-privilege key access will be configured and tested in the identity and
access lab before they are claimed.

## Verify Resource Controls

```bash
orb config get machine.linux-ops-lab.cpu
orb config get machine.linux-ops-lab.memory_mib
orb config get machine.linux-ops-lab.disk_bytes

orb config get machine.linux-ops-rhel-01.cpu
orb config get machine.linux-ops-rhel-01.memory_mib
orb config get machine.linux-ops-rhel-01.disk_bytes
```

Inside a node, effective CPU and memory limits can also be checked with:

```bash
cat /sys/fs/cgroup/cpu.max
cat /sys/fs/cgroup/memory.max
```

Do not use guest-wide `nproc`, `/proc/meminfo`, or backing-filesystem capacity
alone as evidence of a node's allocation.

## Stop Without Deleting

```bash
orb stop linux-ops-lab linux-ops-rhel-01
```

Start them again:

```bash
orb start linux-ops-lab linux-ops-rhel-01
```

## Permanent Teardown

First confirm that the exact targets match the architecture:

```bash
orb list
```

Then, only after preserving required sanitized evidence:

```bash
orb delete linux-ops-lab linux-ops-rhel-01
```

Re-run `orb list` and confirm that all unrelated machines retain their original
state.

## Tested Lifecycle Evidence

On 2026-07-26, the facilitating agent:

1. Created `linux-ops-rhel-01` from the documented command.
2. Deleted that empty Rocky node by exact name.
3. Recreated it from the same command.
4. Reapplied the documented debugfs compatibility setting.
5. Confirmed that the count, state, distribution, and architecture of unrelated
   machines did not change.

The existing Ubuntu incident node was intentionally not deleted. A complete
two-node teardown and rebuild remains untested and cannot be claimed yet.

## Full VM on Hyper-V

The procedure for `linux-ops-rhel-vm-01`
([architecture](architecture.md#full-virtual-machine-for-storage-and-boot-work)),
added on 21 November 2026. The first build and a rebuild from these commands
on 28 November are recorded under
[its lifecycle evidence](#hyper-v-lifecycle-evidence); teardown is untested. Run every command
on the Windows laptop in PowerShell opened as administrator (the Hyper-V
commands need administrator rights or membership of Hyper-V Administrators).
It creates no cloud or billable resources.

### Safety Warning

- Name this VM explicitly in every command. Do not pipe `Get-VM` into
  `Stop-VM`, `Remove-VM`, `Checkpoint-VM` or `Restore-VMSnapshot`.
- `Remove-VM` deletes the VM's configuration, not its disk files. The VM's
  folder is removed separately, by exact path, after the target is confirmed.
- Never attach a physical (pass-through) disk to this VM.
- The VM's files and installer images stay outside the repository.

### Prerequisites

- Windows with Hyper-V enabled, on a CPU with the x86-64-v3 instruction set
  (Rocky Linux 10's baseline).
- The installer image, checked against the vendor's SHA-256 checksum before
  use. The first build uses `Rocky-10.1-x86_64-dvd1.iso`, checked against the
  `.CHECKSUM` file in the Rocky vault for 10.1.

Record the existing inventory first. Any VM listed is unrelated and stays
untouched:

```powershell
Get-VM | Select-Object Name, State
```

### Create the VM

The first build (21 November 2026) used Hyper-V Manager's New Virtual Machine
wizard and then the VM's Settings, with the values below. The rebuild on
28 November used these commands (without the `Set-VMProcessor` line, whose
setting is already off by default), and the check below matched the first
build; both are in [the lifecycle evidence](#hyper-v-lifecycle-evidence).
Without `-Path`, the configuration goes to the host's default
folder, and the OS disk goes in the default virtual hard disk folder named in
`$vhd`.

```powershell
$vm  = 'linux-ops-rhel-vm-01'
$vhd = 'C:\ProgramData\Microsoft\Windows\Virtual Hard Disks'
$iso = '<folder outside the repository>\Rocky-10.1-x86_64-dvd1.iso'

New-VM -Name $vm -Generation 2 -MemoryStartupBytes 4GB `
  -NewVHDPath "$vhd\$vm.vhdx" -NewVHDSizeBytes 40GB `
  -SwitchName 'Default Switch'
Set-VM -Name $vm -ProcessorCount 2 -StaticMemory `
  -AutomaticCheckpointsEnabled $false -CheckpointType Standard
Set-VMProcessor -VMName $vm -CompatibilityForMigrationEnabled $false
Set-VMFirmware -VMName $vm -EnableSecureBoot On `
  -SecureBootTemplate MicrosoftUEFICertificateAuthority
Add-VMDvdDrive -VMName $vm -Path $iso
Set-VMFirmware -VMName $vm -FirstBootDevice (Get-VMDvdDrive -VMName $vm)
```

Check the result before starting it (`Format-List` and `Format-Table` keep
each object's columns when the commands are pasted as one line):

```powershell
Get-VM -Name $vm | Format-List Name, Generation, ProcessorCount, MemoryStartup, DynamicMemoryEnabled, CheckpointType, AutomaticCheckpointsEnabled
Get-VMFirmware -VMName $vm | Format-List SecureBoot, SecureBootTemplate
Get-VMProcessor -VMName $vm | Format-List Count, CompatibilityForMigrationEnabled
Get-VMHardDiskDrive -VMName $vm | Format-Table ControllerType, ControllerNumber, ControllerLocation, Path
Get-VMDvdDrive -VMName $vm | Format-Table ControllerNumber, ControllerLocation, Path
```

### Install Rocky Linux

```powershell
Start-VM -Name $vm
vmconnect.exe localhost $vm
```

In the installer:

- Installation destination: the 40 GiB disk, the only one attached, with
  automatic partitioning. It creates `/boot/efi`, `/boot` and an LVM volume
  group for root and swap.
- Software selection: Minimal Install. There is no desktop: work is done over
  SSH, and the console is for installation and recovery. The DVD's default is
  Server with GUI; if it is installed by mistake, as in the rebuild on
  28 November, it can stay, because the disk layout comes from automatic
  partitioning and not from the software selection. Make it boot to a text
  console like a server with
  `sudo systemctl set-default multi-user.target` and a reboot. It also
  enables Cockpit, a web console on port 9090, which the lab does not use.
- Network and host name: turn the adapter on; host name
  `linux-ops-rhel-vm-01`.
- Time and date: UTC, with network time on. The installer may choose a local
  zone from the network instead (it did on 28 November); check it with
  `timedatectl` at the first boot and fix it with
  `sudo timedatectl set-timezone UTC`.
- Root account: leave it locked.
- User: `sysadmin`, made an administrator (a member of `wheel`), with a
  password.

If the installer does not start with Secure Boot on, record what was seen,
turn it off with `Set-VMFirmware -VMName $vm -EnableSecureBoot Off`, try
again, and record in the architecture which setting is in use.

Before choosing Reboot System at the end of the installation, empty the DVD
drive (in the console window: Media, DVD Drive, Eject), or the VM boots the
installer again. The drive stays, for booting a rescue image later. The
PowerShell equivalent:

```powershell
Set-VMDvdDrive -VMName $vm -Path $null
```

At the first boot, in the console as `sysadmin`:

```bash
cat /etc/rocky-release
sudo dnf -y upgrade
sudo systemctl reboot
```

Then confirm the result:

```bash
cat /etc/rocky-release
uname -r
/lib64/ld-linux-x86-64.so.2 --help | grep x86-64-v
getenforce
systemctl is-active hypervkvpd
ip -br address
```

If `hypervkvpd` is not installed, install `hyperv-daemons` and enable it, so
Hyper-V can report the guest's address with
`Get-VMNetworkAdapter -VMName $vm | Select-Object IPAddresses`.

### SSH Access from the Laptop

Read the address with
`Get-VMNetworkAdapter -VMName $vm | Select-Object IPAddresses` in
administrator PowerShell, or `ip -br address` in the console. Read the host
key fingerprint with `sudo ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub`
in the console, and compare it with the one the first SSH connection shows
before accepting it.

In PowerShell on the laptop, create a key used only for this VM. On a fresh
Windows profile the `.ssh` folder does not exist yet, and `ssh-keygen` does
not create it:

```powershell
New-Item -ItemType Directory -Force $env:USERPROFILE\.ssh
ssh-keygen -t ed25519 -f $env:USERPROFILE\.ssh\linux-ops-rhel-vm-01 -C "lab5 sysadmin"
```

Add a host entry to `~/.ssh/config`, so that the key is the only one offered.
The Default Switch usually gives the VM a new address after Windows restarts,
but its DNS resolves `<host name>.mshome.net` to the current one, so the entry
uses that name; `HostKeyAlias` stores the host key under a fixed name rather
than the address. Write it as ASCII: the Windows SSH client cannot read the
encodings Windows PowerShell uses by default (UTF-16, or UTF-8 with a
byte-order mark). This overwrites the file, so append the entry by hand if it
already has others:

```powershell
@'
Host linux-ops-rhel-vm-01
    HostName linux-ops-rhel-vm-01.mshome.net
    HostKeyAlias linux-ops-rhel-vm-01
    User sysadmin
    IdentityFile ~/.ssh/linux-ops-rhel-vm-01
    IdentitiesOnly yes
'@ | Set-Content -Encoding ascii $env:USERPROFILE\.ssh\config
```

Install the key for `sysadmin`. This first connection shows the host key
fingerprint and asks for the password:

```powershell
Get-Content $env:USERPROFILE\.ssh\linux-ops-rhel-vm-01.pub | ssh linux-ops-rhel-vm-01 "mkdir -p ~/.ssh && chmod 700 ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys && restorecon -Rv ~/.ssh"
```

`ssh linux-ops-rhel-vm-01 "hostname; id"` must log in without a password. If
the name does not resolve, `Resolve-DnsName linux-ops-rhel-vm-01.mshome.net`
shows it, and `Get-VMNetworkAdapter -VMName $vm` gives the address to put in
`HostName` for the time being; the key stays under its alias, so no new
fingerprint prompt appears.

### Sample Site

nginx serves `/var/www/html`, as on the OrbStack nodes, with a page, 20 data
files and a SHA-256 manifest that is the reference for "nothing was lost".
When pasting this block into an SSH session, run `sudo -v` on its own first:
a sudo password prompt would take the next pasted line as the password.

```bash
sudo dnf -y install nginx
sudo mkdir -p /var/www/html
sudo sed -i.orig 's#^\(\s*root\s\+\)/usr/share/nginx/html;#\1/var/www/html;#' /etc/nginx/nginx.conf
grep -n 'root' /etc/nginx/nginx.conf

sudo tee /var/www/html/index.html >/dev/null <<'EOF'
<!doctype html><title>linux-ops-rhel-vm-01</title><h1>Lab 5 sample site</h1>
EOF
sudo mkdir -p /var/www/html/data
for i in $(seq -w 1 20); do head -c 256K /dev/urandom | base64 | sudo tee /var/www/html/data/record-$i.txt >/dev/null; done
cd /var/www/html && sudo find . -type f -print0 | sort -z | xargs -0 sha256sum | sudo tee SHA256SUMS >/dev/null

sudo restorecon -Rv /var/www
sudo nginx -t
sudo systemctl enable --now nginx
sudo firewall-cmd --permanent --add-service=http && sudo firewall-cmd --reload
curl -sS -o /dev/null -w '%{http_code}\n' http://localhost/data/record-01.txt
```

`restorecon` is required because SELinux is enforcing: `mkdir` gives the new
directories their parent's label, `var_t`, which nginx may not read, and
`restorecon` applies the policy's label for the path, `httpd_sys_content_t`.
Keep a byte-exact copy of the manifest outside the VM. `scp` copies the file
unchanged; a `>` redirect in Windows PowerShell can rewrite it as UTF-16 with
Windows line endings, which `sha256sum -c` cannot read:

```powershell
scp linux-ops-rhel-vm-01:/var/www/html/SHA256SUMS $env:USERPROFILE\lab5-SHA256SUMS.txt
```

### Checkpoints

```powershell
Checkpoint-VM -Name $vm -SnapshotName 'baseline-installed'
Get-VMSnapshot -VMName $vm | Select-Object Name, CreationTime
Restore-VMSnapshot -VMName $vm -Name 'baseline-installed' -Confirm:$false
Get-VMSnapshot -VMName $vm -Name 'baseline-installed' | Remove-VMSnapshot
```

Take `baseline-installed` with the VM shut down, so that it holds no saved
memory and restoring it gives a clean boot. In Hyper-V Manager: right-click
the VM, Checkpoint, then rename the new checkpoint.

Removing a checkpoint merges it into the disks. A disk that has checkpoints
cannot be grown, so remove them before `Resize-VHD`. This applies to the disks
the checkpoint covers; a disk attached later is not covered
([Lab Disks](#lab-disks)).

### Lab Disks

Lab disks are created next to the OS disk, named after the VM so they cannot
be confused with other VMs' disks, and attached to SCSI controller 0 from
location 2 (location 0 is the OS disk and 1 the DVD drive). The session that
uses a disk sets its number and size.

```powershell
$vm  = 'linux-ops-rhel-vm-01'
$vhd = 'C:\ProgramData\Microsoft\Windows\Virtual Hard Disks'
New-VHD -Path "$vhd\$vm-lab-01.vhdx" -SizeBytes 4GB -Dynamic
Add-VMHardDiskDrive -VMName $vm -ControllerType SCSI -ControllerNumber 0 `
  -ControllerLocation 2 -Path "$vhd\$vm-lab-01.vhdx"
Get-VMHardDiskDrive -VMName $vm | Select-Object ControllerNumber, ControllerLocation, Path
```

The second lab disk (7 December, with the VM running) is `lab-02`, 2 GiB, at
location 3:

```powershell
New-VHD -Path "$vhd\$vm-lab-02.vhdx" -SizeBytes 2GB -Dynamic
Add-VMHardDiskDrive -VMName $vm -ControllerType SCSI -ControllerNumber 0 `
  -ControllerLocation 3 -Path "$vhd\$vm-lab-02.vhdx"
```

Grow a disk, only when the disk itself has no checkpoint: `Get-VHD` shows an
empty `ParentPath`. A lab disk attached after `baseline-installed` is not part
of that checkpoint and can be grown while it stays (done on 5 December, with
the VM running):

```powershell
Get-VHD -Path "$vhd\$vm-lab-01.vhdx" | Select-Object VhdType, Size, ParentPath
Resize-VHD -Path "$vhd\$vm-lab-01.vhdx" -SizeBytes 6GB
```

The guest may not notice the new size until it is asked to read it again
(`echo 1 | sudo tee /sys/class/block/sdX/device/rescan`, after identifying the
disk); the partition, physical volume, logical volume and filesystem are then
each grown in turn.

Detach a disk, keeping its file. Detach it only once the guest has stopped
using it, unless a session says otherwise:

```powershell
Remove-VMHardDiskDrive -VMName $vm -ControllerType SCSI -ControllerNumber 0 -ControllerLocation 2
```

### Stop Without Deleting

```powershell
Stop-VM -Name linux-ops-rhel-vm-01
Start-VM -Name linux-ops-rhel-vm-01
```

`Stop-VM` asks the guest to shut down cleanly; `-TurnOff` is the equivalent
of pulling the power and is used only in teardown.

### Permanent Teardown

Confirm the exact target, merge its checkpoints, record its disk files, then
remove the VM and exactly those files:

```powershell
$vm = 'linux-ops-rhel-vm-01'
Get-VM -Name $vm | Select-Object Name, State
Stop-VM -Name $vm -TurnOff
Get-VMSnapshot -VMName $vm | Remove-VMSnapshot
Get-VMHardDiskDrive -VMName $vm | Select-Object Path
```

Repeat the last command until every path ends in `.vhdx`, which shows the
checkpoint merge has finished. Then:

```powershell
$disks = (Get-VMHardDiskDrive -VMName $vm).Path
Remove-VM -Name $vm -Force
Remove-Item -LiteralPath $disks
Get-ChildItem 'C:\ProgramData\Microsoft\Windows\Virtual Hard Disks' -Filter "$vm-lab-*.vhdx"
Get-VM | Select-Object Name, State
```

Remove any detached lab disk the second-to-last command lists, by exact name.
The last command should list every unrelated VM in its original state. The
Default Switch is shared with other VMs and is not removed.

### Hyper-V Lifecycle Evidence

On 21 November 2026 the learner built the VM, guided by the facilitator, who
read each step's output:

1. Created it with the New Virtual Machine wizard: Generation 2, 4096 MB with
   Dynamic Memory off, the Default Switch, a new 40 GB dynamically expanding
   disk in the default folder, and the Rocky Linux 10.1 DVD image attached.
   The image was not checked against its published checksum, by the owner's
   choice.
2. In Settings: the Microsoft UEFI Certificate Authority Secure Boot template,
   2 virtual processors, Standard checkpoints, automatic checkpoints off;
   processor compatibility left off.
3. With Secure Boot on, the image's GRUB 2.12 menu and the graphical installer
   started, which also showed the CPU meets Rocky 10's x86-64-v3 baseline.
4. Installed with Minimal Install, automatic partitioning on the only disk,
   the host name `linux-ops-rhel-vm-01`, `sysadmin` as administrator and the
   root account locked. The DVD was ejected before the first reboot.
5. After `dnf upgrade` and a reboot: Rocky Linux 10.3, kernel
   `6.12.0-264.17.1.el10_3`, x86-64-v3 reported as supported, SELinux
   enforcing, `hypervkvpd` active.
6. The host key fingerprint read in the console matched the one the first SSH
   connection showed. Key login with the dedicated key and `IdentitiesOnly`
   worked without a password, and `sysadmin` is in `wheel`.
7. nginx 1.26.3 served `/var/www/html`, relabelled from `var_t` to
   `httpd_sys_content_t` by `restorecon`, with HTTP allowed in `firewalld`:
   the page and a data file returned from the VM itself (200) and the page
   from the laptop. The manifest has 21 entries, and a copy was saved on the
   laptop.
8. The VM was shut down and the `baseline-installed` checkpoint taken in
   Hyper-V Manager (reported by the learner).

The time zone chosen in the installer was not read back.

On 28 November 2026 the learner rebuilt the VM after the laptop's Windows was
reinstalled, which had removed the VM, its disk, the SSH key and host entry,
and the laptop's copy of the manifest. The facilitator ran on the same laptop
this time, read the output from the learner and the Terminal panel, and once
key login worked made read-only checks over SSH:

1. Hyper-V was already enabled (`Enable-WindowsOptionalFeature` reported no
   restart needed). The VM was created with the commands in
   [Create the VM](#create-the-vm), without the `Set-VMProcessor` line. The
   check showed Generation 2, 2 processors, 4 GiB with Dynamic Memory off,
   Standard checkpoints with automatic checkpoints off, Secure Boot on with
   the Microsoft UEFI Certificate Authority template, processor compatibility
   off, the OS disk at SCSI 0 location 0 and the DVD drive at location 1,
   empty.
2. Installed from the same 10.1 image with automatic partitioning on the only
   disk, but with Server with GUI instead of Minimal Install, by mistake. It
   was kept. The installer had chosen a local time zone.
3. After `dnf upgrade`, Rocky Linux 10.3 was installed but the 10.1 kernel
   was still running. The default target was set to `multi-user.target` and
   the time zone to UTC, then the VM rebooted: kernel
   `6.12.0-264.21.1.el10_3`, x86-64-v3 supported, SELinux enforcing,
   `hypervkvpd`, `sshd` and `firewalld` active. Memory in use after boot fell
   from about 1.6 GB at the graphical target to about 0.5 GB.
4. The host key fingerprint read in the console matched the one the first SSH
   connection showed. A new dedicated key and an ASCII host entry gave key
   login without a password, and `sysadmin` is in `wheel`. The facilitator's
   shell used the same host entry.
5. nginx 1.26.3 served `/var/www/html`, relabelled from `var_t` to
   `httpd_sys_content_t`, with HTTP allowed in `firewalld`: a data file
   returned 200 on the VM and the page 200 from the laptop. The new manifest
   has 21 entries and verifies with `sha256sum -c`; the copy taken with `scp`
   has the same SHA-256 as the original. It differs from the first build's
   manifest because the data is random.
6. The VM was shut down with `Stop-VM` and `baseline-installed` taken with
   `Checkpoint-VM`; `Get-VMSnapshot` lists only that checkpoint.

Later on 28 November, after a Windows restart, the VM had a new address on a
new Default Switch subnet and SSH to the old one timed out. The owner's
account was added to Hyper-V Administrators, so the Hyper-V commands run
without an elevated prompt. `linux-ops-rhel-vm-01.mshome.net` resolved to the
new address, and the host entry was changed to that name with `HostKeyAlias`;
the known host keys, verified at the build, were moved from the old address to
the alias, and key login worked without a password or a new fingerprint
prompt.

Teardown is untested: the first VM was lost with the Windows reinstall, not
torn down.
