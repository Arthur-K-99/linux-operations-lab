#!/usr/bin/env bash

set -uo pipefail

ORB_BIN="${ORB_BIN:-orb}"
failures=0

pass() {
  printf 'PASS: %s\n' "$1"
}

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  failures=$((failures + 1))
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

if ! command -v "$ORB_BIN" >/dev/null 2>&1; then
  if [[ -x "$HOME/.orbstack/bin/orb" ]]; then
    ORB_BIN="$HOME/.orbstack/bin/orb"
  else
    printf 'ERROR: orb was not found on the command path.\n' >&2
    exit 2
  fi
fi

lab_machines=(
  "linux-ops-lab"
  "linux-ops-rhel-01"
)

observed_hostnames=()

for machine in "${lab_machines[@]}"; do
  machine_state="$(
    "$ORB_BIN" list |
      awk -v target="$machine" '$1 == target { print $2 }'
  )"
  assert_equal "$machine is running in OrbStack" "running" "$machine_state"

  observed_hostname="$(
    "$ORB_BIN" -m "$machine" -u root hostname 2>/dev/null || true
  )"
  assert_equal "$machine reports its unique hostname" \
    "$machine" "$observed_hostname"
  observed_hostnames+=("$observed_hostname")

  system_state="$(
    "$ORB_BIN" -m "$machine" -u root \
      systemctl is-system-running 2>/dev/null || true
  )"
  assert_equal "$machine reports a healthy systemd state" \
    "running" "$system_state"
done

if [[ "${#observed_hostnames[@]}" -eq 2 &&
      -n "${observed_hostnames[0]}" &&
      -n "${observed_hostnames[1]}" &&
      "${observed_hostnames[0]}" != "${observed_hostnames[1]}" ]]
then
  pass "lab hostnames are unique"
else
  fail "lab hostnames are unique"
fi

for machine in "${lab_machines[@]}"; do
  info_json="$("$ORB_BIN" info "$machine" -f json 2>/dev/null || true)"
  cpu_limit="$(printf '%s' "$info_json" | python3 -c "import json, sys; d=json.load(sys.stdin); print(d.get('record',{}).get('config',{}).get('cpu_limit',''))" 2>/dev/null || true)"
  memory_limit="$(printf '%s' "$info_json" | python3 -c "import json, sys; d=json.load(sys.stdin); print(d.get('record',{}).get('config',{}).get('memory_limit_mib',''))" 2>/dev/null || true)"
  disk_limit="$(printf '%s' "$info_json" | python3 -c "import json, sys; d=json.load(sys.stdin); print(d.get('record',{}).get('config',{}).get('disk_limit_bytes',''))" 2>/dev/null || true)"

  assert_equal "$machine has a two-CPU limit" "2" "$cpu_limit"
  assert_equal "$machine has a 2 GiB memory limit" "2048" "$memory_limit"
  assert_equal "$machine has a 20 GiB storage allocation" \
    "21474836480" "$disk_limit"
done

if "$ORB_BIN" -m linux-ops-lab -u root bash -lc \
  'getent ahosts ports.ubuntu.com >/dev/null &&
   curl -fsSI --max-time 8 https://ports.ubuntu.com/ubuntu-ports/ >/dev/null'
then
  pass "Ubuntu resolves and reaches its approved package repository"
else
  fail "Ubuntu resolves and reaches its approved package repository"
fi

if "$ORB_BIN" -m linux-ops-rhel-01 -u root bash -lc \
  'getent ahosts dl.rockylinux.org >/dev/null &&
   curl -fsSI --max-time 8 https://dl.rockylinux.org/pub/rocky/ >/dev/null'
then
  pass "Rocky resolves and reaches its approved package repository"
else
  fail "Rocky resolves and reaches its approved package repository"
fi

if "$ORB_BIN" -m linux-ops-lab -u root bash -lc \
  'getent hosts linux-ops-rhel-01.orb.local >/dev/null &&
   ping -c 1 -W 2 linux-ops-rhel-01.orb.local >/dev/null 2>&1'
then
  pass "Ubuntu reaches Rocky over the intended private path"
else
  fail "Ubuntu reaches Rocky over the intended private path"
fi

if "$ORB_BIN" -m linux-ops-rhel-01 -u root bash -lc \
  'getent hosts linux-ops-lab.orb.local >/dev/null &&
   ping -c 1 -W 2 linux-ops-lab.orb.local >/dev/null 2>&1'
then
  pass "Rocky reaches Ubuntu over the intended private path"
else
  fail "Rocky reaches Ubuntu over the intended private path"
fi

if ((failures > 0)); then
  printf '\nLab 0 acceptance: FAIL (%d failed check(s))\n' "$failures" >&2
  exit 1
fi

printf '\nLab 0 acceptance: PASS\n'
