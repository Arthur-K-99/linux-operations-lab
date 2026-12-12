# Runbook: User Access and Offboarding

## Purpose and Applicability
Procedure for giving a person one of the lab roles, changing their role, and
removing their access, on Ubuntu 24.04 LTS and Rocky Linux 9. The intended
access is the [permission matrix](../permission-matrix.md); `make test-lab2`
checks the nodes against it. Written in Lab 2 session 10 (21 November 2026)
by the facilitator from the lab's recorded evidence: the August setup, the
`deploytest` account of 14 October, the auditor's `adm` change of 20 October
and Incident 02. The learner's answers on it are in the
[command journal](../command-journal.md).

## Preconditions and Safety Warnings
- **Access comes from groups, never from a name.** `deployers` gives the web
  root (its ACL) and nginx's three commands (`%deployers` in `50-deployer`).
  `adm`, and `systemd-journal` on Rocky, give the logs. `sudo` on Ubuntu and
  `wheel` on Rocky give full root, with the user's password. `sysops` and
  `auditors` are labels and grant nothing.
- **Work as `sysadmin` with `sudo`,** so every change is in the sudo trail.
  Root at the OrbStack console leaves no name (Incident 02). Keep the console,
  `orb -m <node> -u root`, for recovery.
- **Never act as a role through the console** (`orb -u <user>`): it turns on
  systemd lingering for that user, and a lingering user's manager keeps
  running with nobody logged in. Test roles over SSH with their own key.
- **Group changes reach new logins only.** A session that is already open,
  sudo included, keeps the groups it started with.
- **Make the same change on both nodes,** and update the permission matrix
  and the expected lists in `tests/test-lab2.sh` with it. The test is exact,
  so a new member of `deployers` fails it until the record says so.
- Keep passwords and private keys out of Git and chat.

## Expected Healthy State
1. Each role group has only its intended members, and each user has only the
   groups the matrix gives its role (`id -nG <user>`).
2. Only accounts that use sudo with a password have one; the others are
   locked (`passwd -S`: `L` or `LK`).
3. Each user has one ED25519 key in `~/.ssh/authorized_keys`; `.ssh` is 700
   and the file 600, both owned by the user.
4. Nothing in the web root belongs to an account that no longer exists.
5. `make test-lab2` passes.

## Procedure: Give a Person a Role

### 1. Check the Name
```bash
getent passwd <user>; getent group <user>
```
Both should print nothing. Ubuntu ships system groups such as `operator`;
in August, `useradd operator` failed with exit code 9 because that group
already existed.

### 2. Create the Account
```bash
sudo useradd -m -s /bin/bash -G <role group> <user>
```
`-m` creates the home folder, `-G` adds the role group, and the user gets a
private group of its own name. The password stays locked. Only an
administrator gets one, for sudo, set with `sudo passwd <user>` and kept in
the owner's password manager: `-G sudo` on Ubuntu or `-G wheel` on Rocky,
plus `sysops`. An auditor also gets `adm`, and `systemd-journal` on Rocky.
The nodes' user IDs (UIDs) can differ; restoring a user's files on the other
node needs them aligned first (permission matrix, decisions).

### 3. Install the Key
Generate one ED25519 key for the user on the control point, named
`id_<user>`, which the SSH client's lab `Host` block offers for that user
(`IdentityFile ... id_%r`, `IdentitiesOnly yes`). Then copy the public key
across and install it:
```bash
scp id_<user>.pub sysadmin@<node>.orb.local:
ssh -t sysadmin@<node>.orb.local 'sudo install -d -m 700 -o <user> -g <user> /home/<user>/.ssh &&
  sudo install -m 600 -o <user> -g <user> id_<user>.pub /home/<user>/.ssh/authorized_keys &&
  rm id_<user>.pub'
```
`install -d` creates the folder and `install -m` copies the file, each with
its owner, group and mode in one step. sshd refuses a key whose folder or file
others can write (`StrictModes yes`).

### 4. Validate
Over SSH, with the user's own key, test what should work and what should
not. A test proves the change only if its result would be different without
it (the `deploytest` lesson, 14 October).
```bash
ssh <user>@<node>.orb.local 'id; sudo -n -l systemctl reload nginx; echo $?; sudo -n -l systemctl stop nginx; echo $?'
```
For a deployer: `deployers` in `id`, and exit statuses 0 then 1. For an
auditor: `adm` in `id`, and a log read such as `journalctl -n 1`. Then
update the matrix and the test's lists, and run `make test-lab2`.

## Procedure: Change a Role
```bash
sudo usermod -aG <new group> <user>
sudo gpasswd -d <user> <old group>
```
Without `-a`, `usermod -G` replaces every supplementary group (20 October).
`id <user>` reads the account database and shows the change at once; `id`
inside an open session shows the groups that session started with. Ask the
user to log in again, or end their sessions (offboarding, step 3).

## Procedure: Offboard a Person

### 1. Record the Current Access
```bash
id <user>; sudo -l -U <user>; loginctl user-status <user> --no-pager
sudo find / -xdev -user <user> -not -path '/proc/*' 2>/dev/null
```
The last line lists the files the user owns, such as pages in the web root.

### 2. Stop New Logins
```bash
sudo rm /home/<user>/.ssh/authorized_keys
sudo usermod -L -e 1 <user>
```
`-L` locks the password and `-e 1` sets the account's expiry date in the
past, so sshd refuses the account through PAM (pluggable authentication
modules) even if a key is still authorized somewhere.

### 3. End Sessions and Lingering
```bash
sudo loginctl terminate-user <user>
sudo loginctl disable-linger <user>
pgrep -u <user>
```
`pgrep` should print nothing. Open sessions keep their groups and their sudo
access until they end. `userdel` refuses while the user has processes: on
14 October `deploytest`'s lingering manager blocked it until
`disable-linger`.

### 4. Hand Over Their Files
```bash
sudo chown root <file>...
```
A file whose owner is deleted keeps the number, and a later account given the
same UID would own it. Web root files keep group `deployers` and their mode,
so the other deployers can still update them, provided each file is
group-writable (Incident 02's open item, decided 21 November).

### 5. Remove the Account
```bash
sudo userdel -r <user>
```
`-r` removes the home folder, with its keys, and the private group.

### 6. Validate
```bash
id <user>; getent group <role group>; sudo find / -xdev -nouser -not -path '/proc/*' 2>/dev/null
```
`id` should report no such user, the role group should no longer list them,
and `-nouser` should find no file without an owner. Remove the user from the
matrix and the test's lists, run `make test-lab2`, and delete or archive the
user's key pair on the control point.

## Rollback
- Before step 5, everything can be reversed: `sudo usermod -U -e '' <user>`,
  the key installed again (step 3 of giving a role) and the groups added back.
- After `userdel -r`, the home folder and keys are gone. Create the account
  again from step 2, and give back the files handed over in step 4.

## Commands Used in the Lab
```bash
loginctl list-users                       # 14 October, removing deploytest

loginctl disable-linger deploytest
userdel -r deploytest
sudo usermod -aG adm auditor              # 20 October, on Rocky
id auditor
make test-lab2
```
