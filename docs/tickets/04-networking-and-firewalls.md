# Ticket 04: Network Access and Host Firewalls for the Lab Nodes

## Status

Completed on 8 November 2026, a week before its target. Written on
20 October 2026, when the learner paused [Ticket 02](02-identity-and-access.md)
to work on a different topic. Session 1
(21 October) mapped both nodes and drafted the
[network-flow table](../network-flows.md). Session 2 part 1 (22 October)
enabled `ufw` on Ubuntu with the four allow rules. Part 2 (25 October)
tested SSH, HTTP and a refused flow on Ubuntu over IPv4 and IPv6; the earlier
IPv6 SSH failure did not reproduce. Session 3 part 1 (26 October) enabled
`firewalld` on Rocky with a source-based `lab` zone and tested the allowed
and refused flows over IPv4 and IPv6. Part 2 (29 October) matched runtime
against permanent configuration, logged in as every Lab 2 role over IPv4 and
IPv6, confirmed DHCPv4 renewal and compared the two tools. An intermittent
IPv6 SSH hang on the control point stays open. Session 4 (30 October) checked
both firewalls across a reboot, then collected evidence for the reported
incident below; both causes were located and nothing was changed. Session 5
part 1 (1 November) corrected both faults and validated every HTTP flow over
IPv4 and IPv6 from both sources, with no firewall change; part 2 (2 November)
wrote the [incident report](../incidents/04-multi-layer-connectivity-failure.md).
Session 6 (7 November) added `tests/test-lab4.sh`, 47 checks written by the
facilitator. The learner ran it, removed an HTTP allow rule on each node and
saw the expected checks fail, then restored it and saw them pass, with no
other firewall change; `make test-all` passes. Session 7 (8 November)
restarted both nodes, the first reboot since the fixes, and `make test-all`
passed again (Lab 4 47/47); the two runbooks,
[connectivity troubleshooting](../runbooks/connectivity-troubleshooting.md)
and [host firewall change](../runbooks/host-firewall-change.md), were
written from the learner's answers. Every acceptance criterion below is met
and every deliverable exists. The target, set on 1 November 2026, was the lab
complete by Sunday 15 November; next, [Ticket 02](02-identity-and-access.md)
resumes ([plan](../../README.md#plan--decided-1-november-2026)).

## Reported Incident (30 October)

After both nodes were rebooted:

- From the control point, Rocky's web page does not load. SSH to Rocky still
  works.
- From Ubuntu, Rocky's page loads but shows the wrong content.
- Ubuntu's page loads from the control point.

Resolved on 1 November: see
[Incident 04](../incidents/04-multi-layer-connectivity-failure.md).

## Priority

Normal within the disposable lab. There is no production or external-user impact.

## Request

Both nodes serve the lab's web page with nginx, and every Lab 2 role reaches
both nodes over SSH. Neither node has a host firewall, so each accepts any
traffic that reaches it.

- Write down which traffic each node needs to accept, from where, and why.
- Enforce that with each distribution's own firewall tool: `ufw` on Ubuntu,
  `firewalld` on Rocky. Both nodes should expose the same intended services.
- Be able to diagnose a connectivity failure layer by layer, from name
  resolution to the HTTP response. Later in the lab a failure will be reported
  that needs exactly that.

## Constraints

- Keep the OrbStack console path working before enabling or changing a
  firewall. It does not use the network, so it is the recovery route if a rule
  locks out SSH.
- SSH by key for the three Lab 2 roles, and HTTP from the approved sources,
  must keep working.
- Do not change OrbStack's own network settings, the Mac's network settings,
  or files that OrbStack manages inside the nodes.
- Change firewall rules only through `ufw` or `firewalld`, not by editing the
  kernel's rule tables directly.
- Test what should be allowed and what should be refused, over IPv4 and IPv6.
- Record each check's source, destination, protocol and port.

## Diagnostic Method

For every connectivity question, work through these in order and note what
each step establishes:

1. Define the source, destination, protocol, port and expected result.
2. Check local configuration.
3. Check name resolution.
4. Check the route and reachability.
5. Check the listening socket.
6. Check the host firewall.
7. Check the application-layer response.

## Acceptance Criteria

- Only the required traffic is allowed on each node.
- Both distributions expose the same intended services despite their different
  firewall tooling.
- DNS and HTTP checks pass from the approved sources.
- Removing an allow rule makes the expected test fail, and restoring it makes
  the test pass again without unrelated firewall changes.
- SSH by key still works for every Lab 2 role on both nodes.
- `make test-lab4` passes, and `make test-all` still passes.

## Deliverables

- A compact network-flow diagram with the allowed flows
- `docs/runbooks/connectivity-troubleshooting.md`
- `docs/runbooks/host-firewall-change.md`
- `docs/incidents/04-multi-layer-connectivity-failure.md`
- `tests/test-lab4.sh` and a `test-lab4` Makefile target

## Session Plan

Each session is about 45 minutes and may be split into parts.

1. **Map the network:** read each node's addresses, routes, resolver
   configuration and listening sockets; resolve the nodes' names from the Mac
   and from each node, and see where requests actually come from. List each
   flow with its source, destination, protocol and port, decide the approved
   sources, and draft the flow diagram.
2. **Ubuntu firewall:** install `ufw`, set the default policy and the allow
   rules for the approved flows, and enable it with the console open. Test the
   allowed and refused flows.
3. **Rocky firewall:** install `firewalld` and apply the same policy with its
   zones and services. Compare it with `ufw`, and confirm that Lab 2's SSH
   access still works.
4. **Incident, part 1:** a connectivity failure is reported. Collect evidence
   layer by layer.
5. **Incident, part 2:** correct it, validate, and write the incident report.
6. **Acceptance tests:** write `tests/test-lab4.sh`; see it fail when an allow
   rule is removed, then pass when it is restored.
7. **Runbooks and close out:** write the two runbooks, run all tests and update
   the completion matrix and README.

## Guided Learning Workflow

The same method as [Ticket 01](01-nginx-service-failure.md#guided-learning-workflow):
the facilitator explains unfamiliar concepts and commands, the learner runs the
meaningful checks and changes, and both interpret the evidence. The learner then
explains the result in their own words. Guidance is expected and is not scored.
