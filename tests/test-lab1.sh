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

# 1. Nginx active status
nginx_state="$("$ORB_BIN" -m linux-ops-lab -u root systemctl is-active nginx 2>/dev/null || true)"
assert_equal "nginx.service is active on linux-ops-lab" "active" "$nginx_state"

# 2. Nginx enabled status
nginx_enabled="$("$ORB_BIN" -m linux-ops-lab -u root systemctl is-enabled nginx 2>/dev/null || true)"
assert_equal "nginx.service is enabled on linux-ops-lab" "enabled" "$nginx_enabled"

# 3. Legacy httpd service inactive
legacy_state="$("$ORB_BIN" -m linux-ops-lab -u root systemctl is-active legacy-httpd.service 2>/dev/null || true)"
assert_equal "legacy-httpd.service is inactive on linux-ops-lab" "inactive" "$legacy_state"

# 4. Port 80 ownership by nginx
port_owner="$("$ORB_BIN" -m linux-ops-lab -u root bash -c 'ss -tulpn | grep ":80 " | grep -o "nginx"' | head -n 1 2>/dev/null || true)"
assert_equal "TCP port 80 is owned by nginx" "nginx" "$port_owner"

# 5. HTTP response header
server_header="$("$ORB_BIN" -m linux-ops-lab -u root bash -c 'curl -fsSI http://localhost | grep -i "^Server:" | awk "{print \$2}" | tr -d "\r\n"' 2>/dev/null || true)"
if [[ "$server_header" =~ ^nginx ]]; then
  pass "HTTP response is served by nginx ($server_header)"
else
  fail "HTTP response is served by nginx (observed '$server_header')"
fi

if ((failures > 0)); then
  printf '\nLab 1 acceptance: FAIL (%d failed check(s))\n' "$failures" >&2
  exit 1
fi

printf '\nLab 1 acceptance: PASS\n'
