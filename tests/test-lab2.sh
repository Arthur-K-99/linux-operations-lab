#!/usr/bin/env bash
#
# Lab 2 acceptance tests: identity, permissions, sudo and SSH.
#
# Run from the control point (the Mac). Each node's settings are read as root
# through OrbStack's console path. What each role can and cannot do is tested
# over SSH as that role, with its own key. The console is never used to act as
# a role, because `orb -u` turns on systemd lingering for that user.
#
# The run changes little. As `deployer` it runs nginx's configuration test,
# reloads and restarts nginx, and publishes, updates and removes a probe page
# in a probe folder in the web root. Commands a role must not run are asked
# with `sudo -l`, which checks a command against the rules without running it.
#
# PASS lines print no addresses or local user names, so a passing run's output
# can be shared. FAIL lines show what was observed.

set -uo pipefail

ORB_BIN="${ORB_BIN:-orb}"
UBUNTU="linux-ops-lab"
ROCKY="linux-ops-rhel-01"
DOMAIN="orb.local"
ROLES="deployer auditor sysadmin"
WEB_ROOT="/var/www/html"
PROBE="lab2-probe"
DEPLOYER_RULE="(root) NOPASSWD: /usr/bin/systemctl reload nginx, /usr/bin/systemctl restart nginx, /usr/sbin/nginx -t"
SSHD_SETTINGS="^(gssapiauthentication|kbdinteractiveauthentication|maxauthtries|passwordauthentication|permitrootlogin|pubkeyauthentication|x11forwarding) "
SSHD_EXPECTED="gssapiauthentication no
kbdinteractiveauthentication no
maxauthtries 3
passwordauthentication no
permitrootlogin no
pubkeyauthentication yes
x11forwarding no"
failures=0

pass() {
  printf 'PASS: %s\n' "$1"
}

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  failures=$((failures + 1))
}

section() {
  printf '\n== %s\n' "$1"
}

assert_equal() {
  local description="$1"
  local expected="$2"
  local actual="$3"

  if [[ "$actual" == "$expected" ]]; then
    pass "$description"
  else
    fail "$description (expected '$expected', observed '$actual')"
  fi
}

# assert_none DESCRIPTION OUTPUT: passes when a check found nothing to report.
assert_none() {
  if [[ -z "$2" ]]; then
    pass "$1"
  else
    fail "$1 (found: ${2//$'\n'/; })"
  fi
}

# check_exit DESCRIPTION EXPECTED COMMAND...: passes when the command exits
# with status EXPECTED. A refusal must come from sudo, not from a failed login:
# ssh exits 255 when it cannot log in and timeout 124 when a command hangs, so
# neither counts as sudo's refusal (1).
check_exit() {
  local description="$1"
  local expected="$2"
  shift 2
  local output status
  output="$("$@" 2>&1)"
  status=$?
  if [[ "$status" == "$expected" ]]; then
    pass "$description"
  else
    fail "$description (expected exit $expected, observed $status: $(printf '%s' "$output" | tail -1))"
  fi
}

# on MACHINE COMMAND...: runs a command on a node as root.
on() {
  local machine="$1"
  shift
  "$ORB_BIN" -m "$machine" -u root "$@"
}

# as_role ROLE MACHINE COMMAND: runs COMMAND on MACHINE as ROLE, over SSH with
# the role's key and without prompting.
as_role() {
  timeout 20 ssh -n -o BatchMode=yes -o ConnectTimeout=5 "$1@$2.$DOMAIN" "$3"
}

label() {
  case "$1" in
    "$UBUNTU") echo "Ubuntu" ;;
    "$ROCKY") echo "Rocky" ;;
  esac
}

# expected MACHINE ITEM: the intended value of ITEM on MACHINE.
expected() {
  case "$1:$2" in
    *:groups-deployer) echo "deployer deployers" ;;
    "$UBUNTU":groups-auditor) echo "adm auditor auditors" ;;
    "$ROCKY":groups-auditor) echo "adm auditor auditors systemd-journal" ;;
    "$UBUNTU":groups-sysadmin) echo "sudo sysadmin sysops" ;;
    "$ROCKY":groups-sysadmin) echo "sysadmin sysops wheel" ;;
    "$UBUNTU":shared-groups) echo "adm sudo systemd-journal" ;;
    "$ROCKY":shared-groups) echo "adm systemd-journal wheel" ;;
    "$UBUNTU":shared-members)
      echo "adm:auditor,console,syslog sudo:console,sysadmin systemd-journal:" ;;
    "$ROCKY":shared-members)
      echo "adm:auditor,console systemd-journal:auditor wheel:console,sysadmin" ;;
    "$UBUNTU":sudoers.d) echo "50-deployer README orbstack" ;;
    "$ROCKY":sudoers.d) echo "50-deployer orbstack" ;;
    "$UBUNTU":sysadmin-rule) echo "(ALL : ALL) ALL" ;;
    "$ROCKY":sysadmin-rule) echo "(ALL) ALL" ;;
    "$UBUNTU":logs) echo "/var/log/journal /var/log/nginx /var/log/auth.log" ;;
    "$ROCKY":logs) echo "/var/log/journal /var/log/nginx" ;;
    "$UBUNTU":log-create) echo "0640 www-data adm" ;;
    "$ROCKY":log-create) echo "0640 nginx adm" ;;
    "$UBUNTU":log-folder) echo "root adm 755" ;;
    "$ROCKY":log-folder) echo "root adm 751" ;;
  esac
}

# password_states MACHINE: whether each role's password is locked or set.
password_states() {
  on "$1" sh -c 'for u in deployer auditor sysadmin; do
      case "$(passwd -S "$u" | cut -d " " -f 2)" in
        L*) echo "$u=locked" ;;
        P*) echo "$u=set" ;;
        *) echo "$u=none" ;;
      esac
    done' 2>&1 | xargs
}

# shared_members MACHINE: the members of the groups that give more than a role
# group does (logs, the journal, full sudo), sorted. OrbStack's console user
# is shown as "console", so that its local name is never printed.
shared_members() {
  local console group
  console="$("$ORB_BIN" -m "$1" id -un 2>/dev/null)"
  if [[ -z "$console" ]]; then
    echo "the console user could not be read"
    return
  fi
  for group in $(expected "$1" shared-groups); do
    printf '%s:%s\n' "$group" "$(on "$1" getent group "$group" 2>/dev/null |
      cut -d: -f4 | tr ',' '\n' | sed "s/^$console\$/console/" | grep . |
      LC_ALL=C sort | paste -sd , -)"
  done | xargs
}

# key_files MACHINE: each role's .ssh folder and authorized_keys (owner and
# mode), and the number and types of keys in it.
key_files() {
  on "$1" sh -c 'for u in deployer auditor sysadmin; do
      h=$(getent passwd "$u" | cut -d: -f6)
      keys=$(grep -v "^#" "$h/.ssh/authorized_keys" | grep .)
      echo "$u: $(stat -c "%U %a" "$h/.ssh" "$h/.ssh/authorized_keys" | xargs)," \
        "keys $(printf "%s\n" "$keys" | grep -c .)" \
        "$(printf "%s\n" "$keys" | cut -d " " -f 1 | sort -u | xargs)"
    done' 2>&1
}

# offered_methods MACHINE: for each role, the login methods sshd offers to a
# client that has no key to give, read from ssh's "Permission denied (...)".
# ssh ends that line with a carriage return, which tr removes.
offered_methods() {
  local role line
  for role in $ROLES; do
    line="$(timeout 20 ssh -n -o BatchMode=yes -o ConnectTimeout=5 \
      -o PubkeyAuthentication=no \
      -o PreferredAuthentications=password,keyboard-interactive \
      "$role@$1.$DOMAIN" true 2>&1 | tr -d '\r' | grep 'Permission denied')"
    printf '%s:%s\n' "$role" "$(sed -n 's/.*Permission denied (\(.*\))\./\1/p' <<<"$line")"
  done | xargs
}

# sudo_rules MACHINE USER: USER's sudo rules as root lists them, or sudo's
# answer when USER has none.
sudo_rules() {
  on "$1" sudo -l -U "$2" 2>&1 |
    awk '/is not allowed to run sudo/ { sub(/ on .*/, ""); print; exit }
         found { sub(/^ +/, ""); print }
         /may run the following commands/ { found = 1 }'
}

polkit_installed() {
  case "$1" in
    "$UBUNTU")
      [[ "$(on "$1" dpkg-query -W -f '${db:Status-Status}' polkitd 2>/dev/null)" == installed ]] ;;
    "$ROCKY")
      on "$1" rpm -q --quiet polkit >/dev/null 2>&1 ;;
  esac
}

# The web root check, run on a node as root with the folder to check as $1.
# It prints one line for each folder or file that does not give the deployers
# group what the web root is meant to give it, and nothing when all do.
#
# Folders: group deployers, the setgid bit, and rwx for deployers in the ACL
# and in the default ACL, after their masks.
# Files: group deployers, and read and write for that group after the mask.
# This is what `ls -l` shows as the group's permissions.
WEB_CHECK=$(cat <<'EOF'
top="$1"

# perms PATH ENTRY: the permissions ENTRY gives on PATH after the mask, as
# getfacl shows them ("#effective:" when the mask removes some), or "none"
# when PATH's ACL has no such entry.
perms() {
  getfacl -cp "$1" 2>/dev/null | awk -v entry="$2" '
    index($1, entry) == 1 {
      p = substr($1, length(entry) + 1)
      if ($2 ~ /^#effective:/) p = substr($2, 12)
    }
    END { print (p == "" ? "none" : p) }'
}

find "$top" | LC_ALL=C sort | while IFS= read -r path; do
  name=${path#"$top"}
  name=${name#/}
  [ -n "$name" ] || name=.
  group=$(stat -c %G "$path")
  if [ -d "$path" ]; then
    case "$(stat -c %A "$path")" in
      ??????s*) setgid=yes ;;
      *) setgid=no ;;
    esac
    access=$(perms "$path" group:deployers:)
    default=$(perms "$path" default:group:deployers:)
    [ "$group $setgid $access $default" = "deployers yes rwx rwx" ] ||
      echo "folder $name: group $group, setgid $setgid, deployers $access, default $default"
  elif [ -f "$path" ]; then
    access=$(perms "$path" group::)
    case "$group $access" in
      "deployers rw"?) ;;
      *) echo "file $name: group $group, group permissions $access" ;;
    esac
  else
    echo "other $name: not a folder or a regular file"
  fi
done
EOF
)

web_check() {
  on "$1" sh -c "$WEB_CHECK" sh "$2" 2>&1
}

# web_snapshot MACHINE: every owner, group, mode and ACL in the web root.
web_snapshot() {
  on "$1" sh -c 'find "$1" -printf "%M %u %g %P\n" | LC_ALL=C sort; getfacl -Rp "$1"' \
    sh "$WEB_ROOT" 2>&1
}

fetch_probe() {
  curl -4 -fsS --connect-timeout 3 --max-time 5 "http://$1.$DOMAIN/$PROBE/index.html" 2>&1
}

remove_probe() {
  as_role deployer "$1" "rm -rf $WEB_ROOT/$PROBE /tmp/$PROBE.html" >/dev/null 2>&1 || true
}

if ! command -v "$ORB_BIN" >/dev/null 2>&1; then
  if [[ -x "$HOME/.orbstack/bin/orb" ]]; then
    ORB_BIN="$HOME/.orbstack/bin/orb"
  else
    printf 'ERROR: orb was not found on the command path.\n' >&2
    exit 2
  fi
fi

if ! command -v timeout >/dev/null 2>&1; then
  printf 'ERROR: timeout was not found on the command path.\n' >&2
  exit 2
fi

# Each node's own clock at the start, to find this run's sudo records.
ubuntu_start="$(on "$UBUNTU" date '+%Y-%m-%d %H:%M:%S' 2>/dev/null)"
rocky_start="$(on "$ROCKY" date '+%Y-%m-%d %H:%M:%S' 2>/dev/null)"
if [[ -z "$ubuntu_start" || -z "$rocky_start" ]]; then
  printf 'ERROR: could not reach both nodes through the OrbStack console.\n' >&2
  exit 2
fi

remove_probe "$UBUNTU"
remove_probe "$ROCKY"
trap 'remove_probe "$UBUNTU"; remove_probe "$ROCKY"' EXIT

section "Accounts and groups"

for machine in "$UBUNTU" "$ROCKY"; do
  name="$(label "$machine")"
  for role in $ROLES; do
    groups="$(expected "$machine" "groups-$role")"
    assert_equal "$name: $role's groups are exactly: $groups" "$groups" \
      "$(on "$machine" id -nG "$role" 2>&1 | tr ' ' '\n' | LC_ALL=C sort | xargs)"
  done
  assert_equal "$name: each role group has only its role as a member" \
    "deployers:deployer auditors:auditor sysops:sysadmin" \
    "$(on "$machine" getent group deployers auditors sysops 2>&1 | cut -d: -f1,4 | xargs)"
  assert_equal "$name: $(expected "$machine" shared-groups | sed 's/ /, /g') have only their intended members" \
    "$(expected "$machine" shared-members)" "$(shared_members "$machine")"
  assert_equal "$name: deployer's and auditor's passwords are locked; sysadmin has one, for sudo" \
    "deployer=locked auditor=locked sysadmin=set" "$(password_states "$machine")"
done

assert_equal "Ubuntu: no admin group exists, so the %admin rule in /etc/sudoers grants nothing" \
  "" "$(on "$UBUNTU" getent group admin 2>&1)"

section "SSH"

for machine in "$UBUNTU" "$ROCKY"; do
  name="$(label "$machine")"
  check_exit "$name: sshd's configuration is valid (sshd -t)" 0 on "$machine" sshd -t
  assert_equal "$name: sshd runs with keys only, no root login, 3 tries and no X11 forwarding" \
    "$SSHD_EXPECTED" \
    "$(on "$machine" sshd -T 2>&1 | grep -E "$SSHD_SETTINGS" | LC_ALL=C sort)"
  for role in $ROLES; do
    assert_equal "$name: $role logs in with its own key" "$role" \
      "$(as_role "$role" "$machine" 'id -un' 2>/dev/null)"
  done
  assert_equal "$name: without a key, sshd offers each role only publickey (no password)" \
    "deployer:publickey auditor:publickey sysadmin:publickey" "$(offered_methods "$machine")"
  assert_equal "$name: each role's .ssh is 700 and authorized_keys 600, its own, with one ED25519 key" \
    "$(for role in $ROLES; do echo "$role: $role 700 $role 600, keys 1 ssh-ed25519"; done)" \
    "$(key_files "$machine")"
  check_exit "$name: root has no authorized_keys file" 0 on "$machine" \
    sh -c 'test ! -e /root/.ssh/authorized_keys && test ! -e /root/.ssh/authorized_keys2'
done

assert_equal "both nodes have the same hardening drop-in, 10-hardening.conf" \
  "$(on "$UBUNTU" sha256sum /etc/ssh/sshd_config.d/10-hardening.conf 2>&1 | cut -d ' ' -f 1)" \
  "$(on "$ROCKY" sha256sum /etc/ssh/sshd_config.d/10-hardening.conf 2>&1 | cut -d ' ' -f 1)"

section "sudo"

for machine in "$UBUNTU" "$ROCKY"; do
  name="$(label "$machine")"
  check_exit "$name: every sudoers file parses and has root's ownership and mode 0440 (visudo -c -O -P)" 0 \
    on "$machine" visudo -c -q -O -P
  assert_equal "$name: /etc/sudoers.d holds only: $(expected "$machine" sudoers.d)" \
    "$(expected "$machine" sudoers.d)" \
    "$(on "$machine" ls -A /etc/sudoers.d 2>&1 | LC_ALL=C sort | xargs)"
  assert_equal "$name: deployer's only sudo rule is nginx reload, restart and -t, without a password" \
    "$DEPLOYER_RULE" "$(sudo_rules "$machine" deployer)"
  assert_equal "$name: auditor has no sudo rule" \
    "User auditor is not allowed to run sudo" "$(sudo_rules "$machine" auditor)"
  assert_equal "$name: sysadmin's only sudo rule is any command, with its password" \
    "$(expected "$machine" sysadmin-rule)" "$(sudo_rules "$machine" sysadmin)"

  check_exit "$name: deployer runs sudo nginx -t" 0 \
    as_role deployer "$machine" 'sudo -n nginx -t'
  check_exit "$name: deployer runs sudo systemctl reload nginx" 0 \
    as_role deployer "$machine" 'sudo -n systemctl reload nginx'
  for command in "systemctl stop nginx" "systemctl reload nginx.service" "bash"; do
    check_exit "$name: deployer may not run sudo $command (asked with sudo -l, not run)" 1 \
      as_role deployer "$machine" "sudo -n -l $command"
  done

  assert_equal "$name: auditor cannot restart nginx through sudo" \
    "sudo: a password is required" \
    "$(as_role auditor "$machine" 'sudo -n systemctl restart nginx' 2>&1)"
  assert_equal "$name: auditor cannot restart nginx through systemd" \
    "Failed to restart nginx.service: Access denied" \
    "$(as_role auditor "$machine" 'systemctl --no-ask-password restart nginx' 2>&1 | head -1)"
  assert_equal "$name: sysadmin's sudo asks for its password" \
    "sudo: a password is required" "$(as_role sysadmin "$machine" 'sudo -n true' 2>&1)"
  if polkit_installed "$machine"; then
    fail "$name: polkit is not installed, so only sudo can let a role manage services"
  else
    pass "$name: polkit is not installed, so only sudo can let a role manage services"
  fi
done

section "Web content"

for machine in "$UBUNTU" "$ROCKY"; do
  name="$(label "$machine")"
  findings="$(web_check "$machine" "$WEB_ROOT")"
  assert_none "$name: every folder in the web root has group deployers, setgid, and deployers rwx in its ACL and default ACL" \
    "$(grep -v '^file ' <<<"$findings")"
  assert_none "$name: every file in the web root has group deployers, which can read and write it" \
    "$(grep '^file ' <<<"$findings")"
  assert_none "$name: auditor can read everything in the web root and write nothing" \
    "$(as_role auditor "$machine" "find $WEB_ROOT ! -readable -o -writable" 2>&1)"
done

section "Logs"

for machine in "$UBUNTU" "$ROCKY"; do
  name="$(label "$machine")"
  logs="$(expected "$machine" logs)"
  case "$machine" in
    "$UBUNTU") start="$ubuntu_start" ;;
    "$ROCKY") start="$rocky_start" ;;
  esac

  assert_none "$name: auditor can read every file in $logs" \
    "$(as_role auditor "$machine" "find $logs -type f ! -readable" 2>&1)"
  assert_none "$name: auditor can write none of them" \
    "$(as_role auditor "$machine" "find $logs -writable" 2>&1)"
  boots="$(as_role auditor "$machine" 'journalctl -q --no-pager --list-boots | wc -l' 2>/dev/null | tr -d ' ')"
  if [[ "$boots" =~ ^[0-9]+$ ]] && ((boots >= 2)); then
    pass "$name: auditor reads the journal from earlier boots"
  else
    fail "$name: auditor reads the journal from earlier boots (observed '$boots' boots)"
  fi
  assert_equal "$name: auditor finds deployer's sudo nginx -t from this run in the journal" "found" \
    "$(as_role auditor "$machine" "journalctl -q --no-pager _COMM=sudo --since '$start' -o cat |
        grep -q 'deployer : .*COMMAND=.*nginx -t' && echo found || echo 'not found'" 2>&1)"
  assert_none "$name: deployer cannot read nginx's current access and error logs" \
    "$(as_role deployer "$machine" 'for f in /var/log/nginx/access.log /var/log/nginx/error.log; do
        test -r "$f" && echo "$f"; done' 2>&1)"

  check_exit "$name: the system journal is written to disk, in /var/log/journal" 0 \
    on "$machine" sh -c 'test -f "/var/log/journal/$(cat /etc/machine-id)/system.journal"'
  assert_equal "$name: logrotate creates new nginx logs as $(expected "$machine" log-create)" \
    "$(expected "$machine" log-create)" \
    "$(on "$machine" awk '$1 == "create" { print $2, $3, $4 }' /etc/logrotate.d/nginx 2>&1)"
  assert_equal "$name: /var/log/nginx is $(expected "$machine" log-folder)" \
    "$(expected "$machine" log-folder)" "$(on "$machine" stat -c '%U %G %a' /var/log/nginx 2>&1)"
done

assert_equal "Rocky: journald is set to keep the journal on disk (Storage=persistent)" "persistent" \
  "$(on "$ROCKY" systemd-analyze cat-config systemd/journald.conf 2>/dev/null |
      sed -n 's/^Storage=//p' | tail -1)"
assert_equal "Rocky: /etc/tmpfiles.d sets /var/log/nginx back to 751 root adm at boot" "751 root adm" \
  "$(on "$ROCKY" awk '$1 == "d" && $2 == "/var/log/nginx" { print $3, $4, $5 }' \
      /etc/tmpfiles.d/nginx.conf 2>&1)"

section "Content update and nginx restart"

token="lab2-probe-$(date +%s)"

for machine in "$UBUNTU" "$ROCKY"; do
  name="$(label "$machine")"

  # A one-page release: the release file is made with mode 644, like r2's
  # files, and installed into the web root with install -m 664.
  check_exit "$name: deployer publishes a probe page in a new folder (mkdir, install -m 664)" 0 \
    as_role deployer "$machine" "mkdir $WEB_ROOT/$PROBE && umask 022 &&
      echo '$token-1' > /tmp/$PROBE.html &&
      install -m 664 /tmp/$PROBE.html $WEB_ROOT/$PROBE/index.html"
  check_exit "$name: deployer updates the probe page (install -m 664 over it)" 0 \
    as_role deployer "$machine" "umask 022 && echo '$token-2' > /tmp/$PROBE.html &&
      install -m 664 /tmp/$PROBE.html $WEB_ROOT/$PROBE/index.html && rm /tmp/$PROBE.html"
  assert_none "$name: the probe folder and page get group deployers, setgid and the ACL from the web root" \
    "$(web_check "$machine" "$WEB_ROOT/$PROBE")"
  assert_equal "$name: the control point gets the updated probe page" "$token-2" \
    "$(fetch_probe "$machine")"

  before="$(web_snapshot "$machine")"
  check_exit "$name: deployer restarts nginx through sudo" 0 \
    as_role deployer "$machine" 'sudo -n systemctl restart nginx'
  assert_equal "$name: nginx is active after the restart" "active" \
    "$(on "$machine" systemctl is-active nginx 2>&1)"
  assert_equal "$name: the control point still gets the probe page after the restart" "$token-2" \
    "$(fetch_probe "$machine")"
  after="$(web_snapshot "$machine")"
  if [[ -n "$before" && "$before" == "$after" ]]; then
    pass "$name: the restart changed no owner, group, mode or ACL in the web root"
  else
    fail "$name: the restart changed no owner, group, mode or ACL in the web root (differences: $(
      diff <(printf '%s\n' "$before") <(printf '%s\n' "$after") | grep '^[<>]' | head -4 | paste -sd ';' -))"
  fi

  check_exit "$name: deployer removes the probe folder" 0 \
    as_role deployer "$machine" "rm -r $WEB_ROOT/$PROBE"
  assert_equal "$name: the probe page is gone (404)" "404" \
    "$(curl -4 -s -o /dev/null -w '%{http_code}' --connect-timeout 3 --max-time 5 \
        "http://$machine.$DOMAIN/$PROBE/index.html")"
done

if ((failures > 0)); then
  printf '\nLab 2 acceptance: FAIL (%d failed check(s))\n' "$failures" >&2
  exit 1
fi

printf '\nLab 2 acceptance: PASS\n'
