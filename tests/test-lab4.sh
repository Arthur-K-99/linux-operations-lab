#!/usr/bin/env bash
#
# Lab 4 acceptance tests: networking, name resolution and host firewalls.
#
# Run from the control point (the Mac). Checks on a node run as root through
# OrbStack's console path; flows are tested from the control point and between
# the nodes, over IPv4 and IPv6.
#
# No addresses are written here. The lab networks are read from a node's
# routing table, and the nodes' IPv6 forwarding addresses are looked up on the
# nodes, because the control point's own IPv6 lookups are intermittent.
# PASS lines print no addresses, so a passing run's output can be shared;
# FAIL lines show what was observed and may include lab addresses.

set -uo pipefail

ORB_BIN="${ORB_BIN:-orb}"
UBUNTU="linux-ops-lab"
ROCKY="linux-ops-rhel-01"
DOMAIN="orb.local"
ROLES="deployer auditor sysadmin"
PROBE_PORT=8080
PROBE_UNIT="lab4-probe"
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

# refuse DESCRIPTION CURL-ARGS...: passes only when curl could not connect
# (exit 7: rejected) or timed out (exit 28: dropped). Any other failure, such
# as a name that does not resolve (exit 6), proves nothing about the firewall.
refuse() {
  local description="$1"
  shift
  curl -s -o /dev/null --connect-timeout 3 --max-time 5 "$@" >/dev/null 2>&1
  local status=$?
  case "$status" in
    7) pass "$description (curl exit 7: rejected)" ;;
    28) pass "$description (curl exit 28: timed out)" ;;
    0) fail "$description (the connection succeeded)" ;;
    *) fail "$description (curl exit $status: not a connection failure)" ;;
  esac
}

# on MACHINE COMMAND...: runs a command on a node as root.
on() {
  local machine="$1"
  shift
  "$ORB_BIN" -m "$machine" -u root "$@"
}

label() {
  case "$1" in
    "$UBUNTU") echo "Ubuntu" ;;
    "$ROCKY") echo "Rocky" ;;
  esac
}

other() {
  case "$1" in
    "$UBUNTU") echo "$ROCKY" ;;
    "$ROCKY") echo "$UBUNTU" ;;
  esac
}

# resolve MACHINE NAME v4|v6: the first address MACHINE's resolver returns.
resolve() {
  on "$1" getent "ahosts$3" "$2" 2>/dev/null | awk '{ print $1; exit }'
}

# lab_networks MACHINE: eth0's IPv4 network, then its IPv6 ULA network.
lab_networks() {
  on "$1" ip -4 route show dev eth0 proto kernel scope link 2>/dev/null |
    awk '{ print $1; exit }'
  on "$1" ip -6 route show dev eth0 proto ra 2>/dev/null |
    awk '$1 != "default" { print $1; exit }'
}

# fetch SOURCE CURL-ARGS...: fetches a page from "mac" (the control point)
# or from a node.
fetch() {
  local source="$1"
  shift
  if [[ "$source" == "mac" ]]; then
    curl -fsS --connect-timeout 3 --max-time 5 "$@"
  else
    on "$source" curl -fsS --connect-timeout 3 --max-time 5 "$@"
  fi
}

# check_page DESCRIPTION HEADING SOURCE CURL-ARGS...: passes when the page
# fetched has the expected node's heading, not only a 200 status.
check_page() {
  local description="$1"
  local heading="$2"
  shift 2
  local page
  page="$(fetch "$@" 2>&1)"
  if [[ "$page" == *"<h1>$heading:"* ]]; then
    pass "$description"
  else
    fail "$description (observed '$(printf '%s' "$page" | head -c 80)')"
  fi
}

# ssh_as ROLE MACHINE SSH-OPTIONS...: logs in by key, without prompting, and
# prints the remote user name.
ssh_as() {
  local role="$1"
  local machine="$2"
  shift 2
  timeout 15 ssh -n -o BatchMode=yes -o ConnectTimeout=5 "$@" \
    "$role@$machine.$DOMAIN" id -un 2>/dev/null
}

# rocky_policy [--permanent]: Rocky's two zones as one line per setting,
# from the running configuration or, with --permanent, the saved one.
rocky_policy() {
  on "$ROCKY" sh -c '
    for zone in lab public; do
      for item in sources services ports; do
        echo "$zone $item=$(firewall-cmd $1 --zone=$zone --list-$item | xargs -n1 | LC_ALL=C sort | xargs)"
      done
      echo "$zone rich rules=$(firewall-cmd $1 --zone=$zone --list-rich-rules)"
    done' sh "${1:-}" 2>/dev/null
}

start_probe() {
  on "$1" sh -c "
    systemctl stop $PROBE_UNIT 2>/dev/null
    systemd-run --quiet --collect --unit=$PROBE_UNIT -p RuntimeMaxSec=60 \
      python3 -m http.server $PROBE_PORT --bind :: --directory /var/www/html ||
      exit 1
    for attempt in 1 2 3 4 5 6 7 8 9 10; do
      curl -fs -o /dev/null http://localhost:$PROBE_PORT/ && exit 0
      sleep 0.5
    done
    exit 1" >/dev/null 2>&1
}

stop_probe() {
  on "$1" systemctl stop "$PROBE_UNIT" >/dev/null 2>&1 || true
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

trap 'stop_probe "$UBUNTU"; stop_probe "$ROCKY"' EXIT

section "Lab networks"

ubuntu_networks="$(lab_networks "$UBUNTU")"
rocky_networks="$(lab_networks "$ROCKY")"
lab_net4="$(printf '%s\n' "$ubuntu_networks" | sed -n 1p)"
lab_net6="$(printf '%s\n' "$ubuntu_networks" | sed -n 2p)"

if [[ -z "$lab_net4" || -z "$lab_net6" ]]; then
  printf 'ERROR: could not read the lab networks from Ubuntu.\n' >&2
  exit 2
fi

assert_equal "both nodes are on the same lab IPv4 and IPv6 networks" \
  "$ubuntu_networks" "$rocky_networks"

section "Host firewall policy"

ufw_status="$(on "$UBUNTU" ufw status verbose 2>&1)"
if grep -qx 'Status: active' <<<"$ufw_status"; then
  pass "Ubuntu: ufw is active"
else
  fail "Ubuntu: ufw is active"
fi
if grep -q '^Default: deny (incoming)' <<<"$ufw_status"; then
  pass "Ubuntu: ufw denies incoming traffic by default"
else
  fail "Ubuntu: ufw denies incoming traffic by default"
fi

expected_ufw_rules="$(
  printf '%s\n' \
    "ufw allow from $lab_net4 to any port 22 proto tcp" \
    "ufw allow from $lab_net4 to any port 80 proto tcp" \
    "ufw allow from $lab_net6 to any port 22 proto tcp" \
    "ufw allow from $lab_net6 to any port 80 proto tcp" | LC_ALL=C sort
)"
actual_ufw_rules="$(on "$UBUNTU" ufw show added 2>/dev/null | grep '^ufw ' | LC_ALL=C sort)"
assert_equal "Ubuntu: ufw allows only SSH and HTTP, only from the lab networks" \
  "$expected_ufw_rules" "$actual_ufw_rules"

if on "$UBUNTU" sh -c 'grep -qx ENABLED=yes /etc/ufw/ufw.conf &&
                       systemctl is-enabled --quiet ufw' 2>/dev/null; then
  pass "Ubuntu: ufw is enabled at boot"
else
  fail "Ubuntu: ufw is enabled at boot"
fi

assert_equal "Rocky: firewalld is running" "running" \
  "$(on "$ROCKY" firewall-cmd --state 2>&1)"
assert_equal "Rocky: firewalld is enabled at boot" "enabled" \
  "$(on "$ROCKY" systemctl is-enabled firewalld 2>&1)"
assert_equal "Rocky: the default zone is public" "public" \
  "$(on "$ROCKY" firewall-cmd --get-default-zone 2>&1)"
assert_equal "Rocky: only the lab and public zones are active" "lab public" \
  "$(on "$ROCKY" firewall-cmd --get-active-zones 2>/dev/null | grep -v '^ ' | LC_ALL=C sort | xargs)"

expected_rocky_policy="$(
  printf '%s\n' \
    "lab sources=$(printf '%s\n' "$lab_net4" "$lab_net6" | LC_ALL=C sort | xargs)" \
    "lab services=http ssh" \
    "lab ports=" \
    "lab rich rules=" \
    "public sources=" \
    "public services=dhcpv6-client" \
    "public ports=" \
    "public rich rules="
)"
assert_equal "Rocky: running zones allow only SSH and HTTP, only from the lab networks" \
  "$expected_rocky_policy" "$(rocky_policy)"
assert_equal "Rocky: saved zones match the intended policy" \
  "$expected_rocky_policy" "$(rocky_policy --permanent)"

section "Web service and name resolution"

for machine in "$UBUNTU" "$ROCKY"; do
  name="$(label "$machine")"
  assert_equal "$name: nginx is active" "active" \
    "$(on "$machine" systemctl is-active nginx 2>&1)"
  assert_equal "$name: TCP 80 listens on every IPv4 and IPv6 address" \
    "0.0.0.0:80 [::]:80" \
    "$(on "$machine" ss -Htln 'sport = :80' 2>/dev/null | awk '{ print $4 }' | LC_ALL=C sort | xargs)"
done

for machine in "$UBUNTU" "$ROCKY"; do
  peer="$(other "$machine")"
  address4="$(resolve "$peer" "$machine.$DOMAIN" v4)"
  address6="$(resolve "$peer" "$machine.$DOMAIN" v6)"

  if [[ -n "$address4" && "$address4" != 127.* ]]; then
    pass "$(label "$peer") resolves $(label "$machine")'s name to an IPv4 address that is not loopback"
  else
    fail "$(label "$peer") resolves $(label "$machine")'s name to an IPv4 address that is not loopback (observed '$address4')"
  fi
  if [[ -n "$address6" && "$address6" != "::1" && "$address6" != ::ffff:* ]]; then
    pass "$(label "$peer") resolves $(label "$machine")'s name to an IPv6 address that is not loopback"
  else
    fail "$(label "$peer") resolves $(label "$machine")'s name to an IPv6 address that is not loopback (observed '$address6')"
  fi

  case "$machine" in
    "$UBUNTU") ubuntu_v6="$address6" ;;
    "$ROCKY") rocky_v6="$address6" ;;
  esac
done

section "Allowed flows: HTTP"

for machine in "$UBUNTU" "$ROCKY"; do
  name="$(label "$machine")"
  peer="$(other "$machine")"
  case "$machine" in
    "$UBUNTU") address6="$ubuntu_v6" ;;
    "$ROCKY") address6="$rocky_v6" ;;
  esac

  check_page "control point gets $name's page over IPv4, by name" \
    "$name" mac -4 "http://$machine.$DOMAIN/"
  check_page "control point gets $name's page over IPv6, by forwarding address" \
    "$name" mac -g "http://[$address6]/"
  check_page "$(label "$peer") gets $name's page over IPv4, by name" \
    "$name" "$peer" -4 "http://$machine.$DOMAIN/"
  check_page "$(label "$peer") gets $name's page over IPv6, by name" \
    "$name" "$peer" -6 "http://$machine.$DOMAIN/"
done

section "Allowed flows: SSH by key for every Lab 2 role"

for machine in "$UBUNTU" "$ROCKY"; do
  name="$(label "$machine")"
  case "$machine" in
    "$UBUNTU") address6="$ubuntu_v6" ;;
    "$ROCKY") address6="$rocky_v6" ;;
  esac

  for role in $ROLES; do
    assert_equal "$role logs in to $name by key over IPv4, by name" "$role" \
      "$(ssh_as "$role" "$machine" -4)"
    assert_equal "$role logs in to $name by key over IPv6, by forwarding address" "$role" \
      "$(ssh_as "$role" "$machine" -6 -o HostName="$address6" \
          -o HostKeyAlias="$machine.$DOMAIN")"
  done
done

section "Refused flow: TCP $PROBE_PORT with a temporary listener"

for machine in "$UBUNTU" "$ROCKY"; do
  name="$(label "$machine")"
  case "$machine" in
    "$UBUNTU") address6="$ubuntu_v6" ;;
    "$ROCKY") address6="$rocky_v6" ;;
  esac

  if ! start_probe "$machine"; then
    fail "$name: a temporary listener answers on TCP $PROBE_PORT on the node itself (refusal not tested)"
    continue
  fi
  pass "$name: a temporary listener answers on TCP $PROBE_PORT on the node itself"

  refuse "$name: TCP $PROBE_PORT is refused from the control point over IPv4" \
    -4 "http://$machine.$DOMAIN:$PROBE_PORT/"
  refuse "$name: TCP $PROBE_PORT is refused from the control point over IPv6" \
    -g "http://[$address6]:$PROBE_PORT/"

  stop_probe "$machine"
done

if ((failures > 0)); then
  printf '\nLab 4 acceptance: FAIL (%d failed check(s))\n' "$failures" >&2
  exit 1
fi

printf '\nLab 4 acceptance: PASS\n'
