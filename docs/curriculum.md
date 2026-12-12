# Lab Curriculum

## Provenance

This plan was written on 26 July 2026 and kept in the owner's private records
repository until 4 October 2026, when it moved here so that the project's plan,
progress and evidence live together. The records repository now keeps only a
short project card: status, evidence boundary and the wording allowed in a CV.

The text below is unchanged apart from one facilitator instruction that referred
to the old location. Progress is tracked in the
[completion matrix](completion-matrix.md), not here. The fault lists name
categories only; exact fault-injection steps stay outside the repository.

## Purpose

Develop demonstrable, production-style Linux administration and troubleshooting
ability that complements the existing Windows, networking, PowerShell,
infrastructure-as-code, and automation evidence.

The project should support these target role families:

- Junior Systems Administrator / Infrastructure Support
- Data Center Technician / Infrastructure Operations
- Network Technician roles with Linux responsibilities
- Junior Cloud / Infrastructure roles

The portfolio should prove operational judgment rather than only the ability to
follow installation instructions. The strongest evidence will come from
diagnosing faults, explaining root causes, validating recovery, automating a
known-good state, and documenting safe operating procedures.

## Guiding Principles

1. **Operations first:** Focus on services, processes, logs, users, storage,
   networking, security, patching, recovery, and automation. Application
   development is out of scope except for a minimal workload to operate.
2. **Two Linux families:** Use Ubuntu Server LTS and a current RHEL-compatible
   distribution such as Rocky Linux 9. Learn both shared concepts and meaningful
   differences.
3. **Troubleshoot before automating:** Perform and explain each important task
   manually before encoding it in Ansible.
4. **Evidence over screenshots:** Prefer reproducible tests, sanitized command
   output, runbooks, incident reports, and automation checks. Screenshots may
   supplement but must not be the only proof.
5. **Guided learning by default:** The agent should teach concepts, demonstrate
   unfamiliar techniques, answer questions, and troubleshoot collaboratively.
   Athanasios should then apply the technique, explain the result in his own
   words, and participate in validation so the lab builds usable understanding
   rather than only generated artifacts.
6. **Safe by default:** Use disposable lab resources, least privilege, scoped
   firewall rules, no real credentials, and explicit teardown procedures.
7. **Truthful claims:** Planned, attempted, completed, and independently reviewed
   work must remain distinguishable.
8. **Current priorities remain primary:** Complete the MVP before optional extensions.
   Do not let the project displace starting work and settling into housing. Applications remain paused until explicitly restarted.

## Recommended Technology Baseline

### Core

- Ubuntu Server 24.04 LTS or the current supported Ubuntu LTS selected at build
  time
- Rocky Linux 9 or another current RHEL-compatible release selected at build
  time
- Bash
- OpenSSH
- systemd and journald
- nginx
- Git
- Ansible

### Administration Domains

- Users, groups, sudo, ownership, Unix permissions, and ACLs
- Processes, signals, resource inspection, and service lifecycle
- Package repositories, updates, and patch validation
- TCP/IP, routing, DNS, listening sockets, and host firewalls
- Filesystems, mounts, LVM, capacity management, and recovery
- SSH keys and service hardening
- Ubuntu `apt`/`ufw`/AppArmor awareness
- RHEL-family `dnf`/`firewalld`/SELinux
- Scheduled operations with systemd timers
- Backups, integrity checks, restore testing, and recovery documentation
- Metrics, logs, alerting, and incident response

### Automation and Quality

- Ansible inventory, roles, handlers, templates, variables, conditionals, and
  idempotence
- YAML linting and `ansible-lint`
- ShellCheck for Bash
- Markdown linting
- Terraform formatting and validation if the AWS extension is implemented
- No secrets or generated state in Git

### Optional Production-Like Extension

- AWS EC2
- Terraform
- AWS Systems Manager Session Manager where practical
- EBS for the storage exercise
- CloudWatch or Prometheus, Alertmanager, and Grafana

AWS is an extension, not a prerequisite for learning Linux. Avoid expensive
architecture added only for appearance. Do not create a NAT Gateway or other
material recurring-cost resource without an explicit reason and budget review.

## Environment Design

### Phase A: Disposable Local Multi-Distribution Environment

Use lightweight Linux machines or full VMs that support `systemd`. The
implementation platform may be OrbStack, Multipass, UTM, VMware, Proxmox,
libvirt, or another suitable runtime. The guest operating systems and
administration workflow matter more than the laptop hypervisor.

Minimum topology:

| Host | Distribution | Role |
| --- | --- | --- |
| `ops-control` | Ubuntu LTS | Ansible control, documentation, monitoring |
| `web-ubuntu-01` | Ubuntu LTS | Managed application/web node |
| `web-rhel-01` | Rocky Linux 9 | Managed application/web node |

Minimum resources per managed node:

- 2 vCPU
- 2 GB RAM
- 15-20 GB disposable storage
- Private lab connectivity
- No inbound exposure to the public internet

The control host may be replaced by the macOS host for the MVP if Ansible and SSH
behavior remain reproducible and documented.

### Phase B: Optional AWS Capstone

Reproduce the managed-node design using short-lived EC2 instances. Keep the
architecture intentionally small:

- One VPC
- Only the subnets and routes actually required
- One Ubuntu instance
- One RHEL-family instance if licensing and image availability are appropriate
- Security groups restricted to necessary sources and ports
- SSM access preferred; if SSH is used, restrict it to the operator's current IP
- One additional EBS volume for storage and recovery work
- Required tags, including project and owner
- Explicit cost notes and teardown instructions

The environment must be reproducible and destroyable. Public IP addresses,
account identifiers, credentials, state files, and private keys must never be
committed.

## Repository Goal

Create a public repository with a descriptive name such as:

`linux-operations-engineering-lab`

The repository should feel like an operations portfolio, not a collection of
copied notes.

Recommended structure:

```text
linux-operations-engineering-lab/
├── README.md
├── LICENSE
├── .gitignore
├── Makefile
├── ansible/
│   ├── ansible.cfg
│   ├── inventories/
│   │   └── lab/
│   ├── group_vars/
│   ├── playbooks/
│   └── roles/
│       ├── baseline/
│       ├── users/
│       ├── nginx/
│       ├── firewall/
│       ├── backup/
│       └── monitoring/
├── terraform/
│   └── aws/
├── scripts/
├── tests/
├── docs/
│   ├── architecture.md
│   ├── build-and-teardown.md
│   ├── command-journal.md
│   ├── completion-matrix.md
│   ├── distro-differences.md
│   ├── runbooks/
│   ├── incidents/
│   └── decisions/
└── .github/
    └── workflows/
```

The final structure may be simplified. Do not add empty folders or placeholder
complexity that the project never uses.

## Definition of the MVP

The MVP is complete only when all of the following are true:

- Ubuntu and Rocky Linux managed nodes can be created from documented steps.
- Access uses SSH keys; no reusable plaintext password is committed.
- Baseline inspection is recorded for both distributions.
- User, permission, service, log, network, firewall, storage, and backup exercises
  have been completed.
- At least four faults have been diagnosed and recovered by Athanasios.
- Each incident has symptoms, evidence, root cause, corrective action, and
  post-recovery validation.
- Ansible can configure both nodes from a clean or documented starting state.
- A second Ansible run reports no unintended changes.
- Automated tests verify the expected services, ports, files, permissions, and
  endpoints.
- Public documentation contains no secret, private infrastructure identifier, or
  unsupported claim.
- Teardown and rebuild have been tested at least once.

## Lab 0: Repository, Safety, and Baseline

### Objective

Create a reproducible and safe working foundation before changing services.

### Tasks

1. Create the public repository locally; do not publish it until the initial
   secret and quality review passes.
2. Add a `../.gitignore` covering:
   - private keys
   - `.env` files
   - Ansible retry files
   - Terraform state and variable files
   - generated logs and command captures
   - editor and operating-system artifacts
3. Write a brief architecture document defining hosts, roles, network boundaries,
   and teardown.
4. Create the Ubuntu and Rocky nodes.
5. Record a sanitized baseline for each:
   - distribution and release
   - kernel
   - architecture
   - init system
   - CPU and memory
   - block devices and mounted filesystems
   - interfaces, routes, and resolvers
   - enabled services
   - package manager
   - time synchronization state
6. Create a `completion-matrix.md` with every lab initially marked `planned`.
7. Document how evidence moves from `attempted` to `completed` and `reviewed`.

### Required Understanding

- Difference between distribution, kernel, shell, and init system
- Difference between a process, daemon, service unit, socket, and listening port
- Why environment baselines matter during incident response

### Acceptance Tests

- Both machines boot and report a healthy init state.
- Each host has a unique hostname.
- Nodes can resolve names, reach approved package repositories, and communicate
  over the intended private path.
- Teardown commands identify only the dedicated lab resources.

### Deliverables

- `docs/architecture.md`
- `docs/build-and-teardown.md`
- `docs/completion-matrix.md`
- Sanitized baseline section in `docs/command-journal.md`

## Lab 1: Service Failure and Port Ownership

### Scenario

The expected nginx service is failed after maintenance, but the HTTP address may
still return a response. Determine whether the correct service owns the endpoint,
identify the conflict, restore nginx, and validate the result without rebooting.

An isolated Ubuntu incident has already been seeded locally for the first attempt.
Its existence is setup context, not evidence that the exercise has been completed.

### Skills

- `systemctl` state and dependency inspection
- Unit logs with `journalctl`
- Process inspection
- TCP socket ownership
- HTTP header and content validation
- Safe service stop/start/restart decisions

### Rules

- Do not reboot.
- Do not uninstall nginx.
- Preserve diagnostic evidence before applying the fix.
- Do not kill a process until its owning service or launch mechanism is known.

### Acceptance Tests

- nginx is active and enabled as intended.
- nginx owns the intended TCP port.
- The HTTP response is generated by nginx rather than an unintended process.
- The conflicting service is safely stopped or corrected.
- Relevant logs show the original failure and subsequent successful start.
- The root cause can be explained in plain language.

### Deliverables

- `docs/incidents/01-nginx-port-conflict.md`
- `docs/runbooks/service-will-not-start.md`

## Lab 2: Identity, Permissions, Sudo, and SSH

### Scenario

Create separate operator, deployer, and auditor roles. A deployment must update
application content without giving the deployer unrestricted root access. The
auditor must read logs but must not change services.

### Tasks

1. Create users and role-based groups.
2. Configure home directories and SSH keys.
3. Disable unsafe or unnecessary password-based remote access after validating
   key access.
4. Configure least-privilege sudo rules using a dedicated include file.
5. Use ownership, group membership, setgid directories, and ACLs where justified.
6. Test both allowed and denied actions.
7. Validate sudoers syntax before activating a change.
8. Compare Ubuntu and Rocky defaults.

### Faults to Inject

- A deployment fails because of incorrect directory ownership.
- An authorized operator cannot read a required log because group membership is
  wrong or the session has stale group state.
- A sudo rule is syntactically valid but grants broader access than intended.

### Acceptance Tests

- The deployer can perform only the documented deployment operation.
- The auditor can read the intended logs but cannot restart the service.
- Unauthorized SSH and sudo actions fail.
- Root login and password authentication match the documented security decision.
- Permissions persist after content updates and service restarts.

### Deliverables

- `docs/runbooks/user-access-and-offboarding.md`
- `docs/runbooks/ssh-access-recovery.md`
- `docs/incidents/02-deployment-permission-failure.md`
- A permission matrix showing intended access by role

## Lab 3: Packages, Processes, Services, and Scheduled Work

### Scenario

Operate a small application service behind nginx. The service must start on boot,
run as a dedicated non-login user, restart after a controlled failure, and execute
a maintenance task on a schedule.

### Tasks

1. Install packages through the native package manager.
2. Inspect package provenance and installed versions.
3. Create or review a custom systemd unit for the application.
4. Define dependencies, environment handling, restart behavior, and resource
   controls.
5. Create a systemd timer for a safe maintenance or health-report task.
6. Inspect processes, parent/child relationships, open files, memory, CPU, and
   signals.
7. Compare `apt` and `dnf` operations.

### Faults to Inject

- Incorrect executable or working-directory path.
- Missing runtime environment value.
- Service restart loop caused by a bad dependency or permissions.
- Timer does not execute because the unit name or schedule is incorrect.

### Acceptance Tests

- The application runs under its dedicated user.
- It starts after boot and recovers according to the documented policy.
- Logs are available in journald.
- The timer executes and produces a verifiable, bounded result.
- No application secret is stored directly in the public unit file.

### Deliverables

- `docs/runbooks/systemd-service-deployment.md`
- `docs/runbooks/systemd-timer-validation.md`
- `docs/incidents/03-service-start-loop.md`

## Lab 4: Networking, DNS, and Host Firewalls

### Scenario

One managed node cannot reach the application by name, while another can reach
the host but not the intended service. Diagnose the failures layer by layer.

### Skills

- Interface and address inspection
- Routing-table interpretation
- Name-resolution path
- TCP connectivity and listening sockets
- HTTP/TLS request inspection
- Ubuntu `ufw`
- Rocky `firewalld`
- Difference between bind address, route, DNS, and firewall failures

### Faults to Inject

- Incorrect resolver or host mapping.
- Service bound only to loopback.
- Required host firewall rule missing.
- A misleading application symptom caused by DNS rather than the application.

### Diagnostic Method

Require a documented progression:

1. Define source, destination, protocol, port, and expected result.
2. Check local configuration.
3. Check resolution.
4. Check route and reachability.
5. Check listening socket.
6. Check host firewall.
7. Check application-layer response.

### Acceptance Tests

- Only required traffic is allowed.
- Both distributions expose the same intended service despite different firewall
  tooling.
- DNS and HTTP checks pass from the approved sources.
- Removing an allow rule causes the expected test to fail.
- Restoring the rule causes it to pass without unrelated firewall changes.

### Deliverables

- `docs/runbooks/connectivity-troubleshooting.md`
- `docs/runbooks/host-firewall-change.md`
- `docs/incidents/04-multi-layer-connectivity-failure.md`
- A compact network-flow diagram

## Lab 5: Storage, LVM, Capacity, and Persistent Mounts

### Scenario

Application data must move to managed storage. Later, the service fails because
storage is full or a persistent mount is unavailable.

### Tasks

1. Inventory block devices and filesystems.
2. Partition or prepare the dedicated lab device.
3. Create an LVM physical volume, volume group, and logical volume.
4. Create and label a filesystem.
5. Mount by UUID or another stable identifier.
6. Configure and validate `/etc/fstab` safely.
7. Extend the logical volume and filesystem.
8. Identify large consumers and distinguish inode exhaustion from block
   exhaustion.
9. Define safe capacity thresholds.

Use a real disposable block device when the platform supports it. If a loopback
device is used for the local exercise, repeat the critical workflow with an EBS
volume in the AWS extension before making a strong storage claim.

### Faults to Inject

- Incorrect or missing persistent mount.
- Filesystem reaches a controlled capacity threshold.
- Application writes to the underlying mount point while the intended volume is
  absent.
- File deletion does not release space because a process still holds the file
  open.

### Safety Rules

- Never format a device that has not been identified by exact lab-specific
  evidence.
- Back up configuration before changing persistent mounts.
- Validate mount configuration before reboot.
- Use only disposable lab data.

### Acceptance Tests

- Storage survives a controlled reboot.
- The application writes to the intended filesystem.
- Logical volume and filesystem expansion are both verified.
- Capacity alert or threshold check detects the injected issue.
- Recovery preserves the expected sample data.

### Deliverables

- `docs/runbooks/lvm-provision-and-expand.md`
- `docs/runbooks/disk-capacity-response.md`
- `docs/incidents/05-storage-capacity-outage.md`

## Lab 6: Backup, Integrity, and Restore

### Scenario

Recover application content and configuration after accidental deletion or
corruption. A backup is not considered valid until restoration is tested.

### Tasks

1. Define what must be backed up and what can be rebuilt.
2. Create a versioned backup with timestamps and retention.
3. Capture permissions and ownership correctly.
4. Generate and validate checksums.
5. Log backup success and failure.
6. Schedule the job with a systemd timer.
7. Restore to an alternate location first.
8. Perform a controlled in-place recovery.

### Faults to Inject

- Backup destination unavailable.
- Backup appears present but fails integrity validation.
- Restored content has incorrect ownership or permissions.
- Retention logic risks deleting the wrong target.

### Acceptance Tests

- A deleted known file is restored with correct content, mode, owner, and group.
- A corrupted archive or checksum mismatch is detected.
- Backup failure produces a non-zero result and visible log evidence.
- Retention affects only the exact lab backup target.
- Recovery time and recovery point are measured for the exercise without being
  generalized into unsupported production claims.

### Deliverables

- `scripts/backup.sh`
- `scripts/restore.sh`
- `docs/runbooks/backup-and-restore.md`
- `docs/incidents/06-failed-backup-or-restore.md`

## Lab 7: Patching, Reboots, and Change Validation

### Scenario

Apply operating-system updates while maintaining a documented change plan,
checking whether a reboot is required, and proving service health afterward.

### Tasks

1. Record pre-change health and versions.
2. Inspect pending updates and security advisories.
3. Apply updates using the distribution's native tooling.
4. Determine whether a reboot is required.
5. Validate service enablement and persistence after reboot.
6. Record exceptions and rollback or recovery considerations.
7. Compare Ubuntu and Rocky patching workflows.

### Acceptance Tests

- Pre- and post-change checks are saved in sanitized form.
- Required services return healthy after reboot.
- Listening ports and firewall state remain as intended.
- Application content and mounted storage persist.
- The change record distinguishes successful validation from assumptions.

### Deliverables

- `docs/runbooks/patch-and-reboot.md`
- `docs/decisions/patching-strategy.md`
- A reusable preflight/postflight validation script

## Lab 8: RHEL-Family Security with SELinux

### Scenario

The application works when SELinux enforcement is disabled but fails in enforcing
mode. Correct the labeling or policy-related cause without leaving SELinux
disabled.

### Tasks

1. Inspect SELinux mode, contexts, booleans, and audit events.
2. Identify the specific denied operation.
3. Correct file contexts or enable a justified standard boolean.
4. Persist the correction.
5. Verify the application in enforcing mode.
6. Explain why broad or generated allow rules are not the first response.

### Acceptance Tests

- SELinux remains enforcing.
- The application works with the narrow correction.
- Expected contexts survive relabeling or reboot as applicable.
- No broad permissive workaround is committed.
- The incident report distinguishes Unix permissions from SELinux controls.

### Deliverables

- `docs/runbooks/selinux-denial-troubleshooting.md`
- `docs/incidents/07-selinux-service-denial.md`
- A short Ubuntu-to-Rocky security-control comparison

## Lab 9: Bash Operations and Defensive Scripting

### Objective

Build small operational tools that fail safely and are easy to review.

### Scripts

- Health check for services, ports, filesystem capacity, and HTTP response
- Backup and restore wrapper
- Preflight/postflight validation
- Sanitized evidence collector

### Required Practices

- Strict or otherwise explicitly managed error handling
- Quoted variables
- Exact target validation before mutation
- Useful exit codes
- Timestamped logs
- Clear separation of stdout and errors
- No secrets in arguments or output
- ShellCheck
- Tests for success and expected failure paths

### Acceptance Tests

- Each script returns zero only when its defined operation succeeds.
- A missing dependency, invalid target, or failed check produces a useful error.
- Destructive or cleanup behavior refuses broad or empty targets.
- ShellCheck passes or documented exceptions are narrowly justified.

### Deliverables

- Reviewed scripts under `../scripts`
- `tests/test-health-check.sh` or equivalent
- `docs/runbooks/script-safety.md`

## Lab 10: Ansible Multi-Distribution Configuration

### Objective

Convert the manually understood configuration into reviewable, idempotent
automation for Ubuntu and Rocky Linux.

### Roles

- `baseline`: packages, time sync, common utilities, hostname conventions
- `users`: groups, SSH keys, sudo policy
- `nginx`: packages, configuration, content, service
- `firewall`: distribution-specific implementation with common intent
- `backup`: scripts, directories, timer units
- `monitoring`: exporter or selected agent

### Requirements

- Use inventory and group variables rather than embedded host-specific values.
- Use handlers for restarts.
- Use templates only when configuration actually varies.
- Use modules instead of shell commands when a suitable module exists.
- Protect secrets with an appropriate method; commit no real vault password.
- Check mode must be evaluated and limitations documented.
- A second normal run should report zero unintended changes.
- Supported differences between distributions must be explicit.

### Faults to Inject

- Template change fails validation and must not restart the service.
- Incorrect variable produces a safe failure.
- Manual configuration drift is detected and corrected.
- One host is unavailable during a multi-host run.

### Acceptance Tests

- Both managed nodes converge to the intended state.
- Required services and firewall rules pass automated tests.
- Second run is idempotent.
- A configuration validation failure prevents deployment or restart.
- Drift test documents exactly what Ansible corrected.

### Deliverables

- Ansible inventory, playbooks, and roles
- `docs/runbooks/ansible-deployment.md`
- `docs/incidents/08-configuration-drift.md`
- Saved, sanitized idempotence and validation results

## Lab 11: Monitoring, Alerting, and Log Investigation

### Objective

Detect faults before manually checking the server and connect an alert to a
repeatable troubleshooting workflow.

### Minimum Signals

- Host reachability
- CPU and memory
- Filesystem utilization
- Service state
- Expected listening port
- HTTP status and response identity
- Backup age or last successful backup

### Suggested Stack

Prometheus, Alertmanager, Grafana, and node exporters are preferred if they can be
implemented without overwhelming the Linux-operations focus. A smaller stack is
acceptable if the decisions and limitations are documented.

### Faults to Inject

- nginx stopped
- Incorrect process owns the service port
- Filesystem crosses a controlled threshold
- Application endpoint returns the wrong response
- Backup age exceeds the defined threshold

### Acceptance Tests

- Each selected fault creates the intended alert.
- Recovery clears the alert.
- Dashboard labels identify the correct host and distribution.
- Alert text points to an applicable runbook.
- No secret or public infrastructure identifier appears in exported evidence.

### Deliverables

- Monitoring configuration
- `docs/runbooks/alert-triage.md`
- One sanitized dashboard image
- Alert-to-recovery evidence for at least three conditions

## Lab 12: Incident Gauntlet

### Objective

Integrate troubleshooting across multiple layers under incomplete information
after the relevant topics have been learned through guided exercises.

The facilitating agent should initially present each fault as a realistic ticket
with symptoms, recent-change context if appropriate, and business priority. The
agent may then teach, demonstrate, or work through the problem collaboratively
as needed.

Recommended incidents:

1. Port owned by the wrong service
2. Deployment blocked by permissions
3. Service fails because of a missing dependency or environment value
4. DNS resolution failure
5. Firewall or bind-address mismatch
6. Full filesystem or deleted-open-file condition
7. Broken persistent mount
8. SELinux denial
9. Expired or invalid TLS certificate as an optional link to the existing PKI lab
10. Configuration drift after a manual edit

For each incident, Athanasios must:

1. Restate the symptom and expected state.
2. Establish scope and impact within the lab.
3. Preserve relevant evidence.
4. Form and test hypotheses.
5. Choose the least disruptive correction.
6. Validate service, dependencies, security state, and persistence.
7. Write a concise root-cause analysis.
8. Add a prevention or earlier-detection recommendation.

These are learning exercises, not scored examinations. Guidance does not need a
formal assistance-level label. Record concise learning notes describing the
concepts practiced, important corrections, and what Athanasios can explain or
repeat after the exercise.

After the guided labs, one or two optional capstone incidents may be attempted
with minimal hints to measure retention. This is useful for confidence and
interview preparation but is not required to complete or publish the project.

## Lab 13: Optional AWS Reproduction

### Objective

Rebuild a minimal version of the Linux environment as short-lived cloud
infrastructure and prove that the operating practices transfer.

### Terraform Scope

- Provider and version constraints
- VPC and only necessary networking
- Security groups with narrow rules
- Ubuntu and RHEL-family instances
- IAM role and SSM profile if used
- Dedicated EBS data volume
- Required tags
- Outputs that exclude secrets
- Documented initialization boundary between Terraform and Ansible

### Operational Exercises

- Provision infrastructure.
- Configure hosts with Ansible.
- Attach, identify, format, mount, and validate EBS storage.
- Run the health and backup checks.
- Inject and recover one service incident and one storage incident.
- Reboot and validate persistence.
- Destroy all resources and check for leftovers.

### Cost and Security Gates

- Estimate likely cost before apply.
- Use the smallest practical resources.
- Define a maximum lab lifetime.
- Do not expose administrative ports broadly.
- Do not commit Terraform state, credentials, key pairs, account IDs, or public
  addresses.
- Confirm teardown from both Terraform and the AWS console or API.

### Acceptance Tests

- A clean provision/configure/verify/destroy cycle succeeds.
- Ansible remains idempotent in the cloud environment.
- Storage persists across instance reboot as designed.
- No unintended billable resource remains.

### Deliverables

- `terraform/aws/`
- `docs/decisions/aws-architecture.md`
- `docs/runbooks/aws-build-and-teardown.md`
- Sanitized final test and teardown evidence

## Verification Strategy

Create a single command such as `make verify` that runs the applicable local
quality and configuration checks.

Recommended checks:

- Markdown links or formatting
- ShellCheck
- YAML lint
- `ansible-lint`
- Ansible syntax check
- Terraform formatting and validation when present
- No obvious secrets
- Expected repository files

Create a separate operational test command such as:

```text
make test-lab
```

It should verify, as applicable:

- Hosts are reachable.
- Expected services are active and enabled.
- Expected ports are owned by the intended process.
- HTTP content and headers match the intended service.
- Firewall rules allow only intended test paths.
- Critical files have intended owner, group, and mode.
- Storage is mounted at the intended location.
- Backup freshness and restore fixture pass.
- SELinux is enforcing on the Rocky node.
- Ansible's second run is idempotent.

Tests must fail loudly when the expected state is not present.

## Incident Report Template

Every incident report should include:

```markdown
# Incident: Short Title

## Status

## Concepts Practiced and Learning Notes

## Reported Symptoms

## Expected State

## Scope and Impact

## Evidence Collected

## Hypotheses

## Root Cause

## Corrective Action

## Validation

## Prevention and Earlier Detection

## Commands Used

## Sanitization Notes
```

Do not paste enormous logs. Include only the lines needed to support the
reasoning, and remove credentials, tokens, public addresses, account identifiers,
and unrelated host details.

## Runbook Quality Standard

Each runbook should include:

- Purpose and applicability
- Preconditions and safety warnings
- Expected healthy state
- Diagnostic sequence
- Corrective options ordered from least to most disruptive
- Validation
- Rollback or recovery
- Escalation conditions
- Distribution-specific differences
- References to official documentation

A runbook is not a transcript of one successful attempt. It should remain useful
when the exact failure differs.

## Git and Public-Portfolio Standards

### Commit Strategy

Use small commits tied to meaningful milestones:

1. Repository safety and architecture
2. Reproducible environment
3. Manual administration labs
4. Incident records
5. Bash tools and tests
6. Ansible automation
7. Monitoring
8. Optional AWS extension
9. Final documentation and evidence review

Avoid one giant "completed lab" commit. Do not rewrite history merely to hide the
learning process unless a secret was committed and remediation requires it.

### README Structure

The final README should contain:

1. Problem and project purpose
2. Skills demonstrated
3. Architecture diagram
4. Supported distributions
5. Key operational scenarios
6. Build, verify, and teardown quick start
7. Selected incident summaries
8. Automation and idempotence evidence
9. Security and cost controls
10. Known limitations

Avoid badge clutter and long tool lists unsupported by meaningful use.

### Public Safety Review

Before the first push and before final review:

- Search the working tree and Git history for secrets.
- Confirm private keys and state files were never committed.
- Remove public IPs, account IDs, email addresses, usernames tied to real
  infrastructure, and machine-specific paths unless intentionally safe.
- Confirm sample credentials are clearly fake and limited to disposable examples.
- Review screenshots for browser tabs, account details, and unrelated private
  information.
- Confirm licenses permit any reused code or configuration.

## Suggested Work Sequence

### MVP: approximately 15-20 focused hours

1. Lab 0: baseline and safety
2. Lab 1: service failure
3. Lab 2: identity and permissions
4. Lab 4: networking and firewall
5. Lab 5: storage
6. Lab 6: backup and restore
7. Lab 8: SELinux
8. Lab 9: Bash tools
9. Lab 10: Ansible
10. Four-incident minimum gauntlet
11. Public documentation and review

### Full Extension: additional 10-20 hours

1. Deeper systemd and timers
2. Patching and reboot validation
3. Prometheus/Grafana monitoring
4. Expanded incident gauntlet
5. AWS/Terraform reproduction

These estimates are planning ranges, not recorded effort or outcome metrics.

**Owner's plan, 15 November 2026:** at about 2.5 hours a week, Lab 2 closes
by 6 December 2026 (Lab 4 closed on 8 November), then Lab 5 and a
four-incident gauntlet by 14 March 2027. Labs 6, 8, 9 and 10 are on hold until
a review on 3 January 2027, and the extension labs wait for the owner's
restart. The recorded pace is well above these ranges: Lab 4 took ten sittings
for its seven sessions, and Lab 2's first four sessions took two or three
sittings each. See the
[plan in the README](../README.md#plan--decided-15-november-2026).

## Facilitating-Agent Instructions

The agent implementing this plan with Athanasios should:

1. Read this entire plan and the [completion matrix](completion-matrix.md) before
   starting the next lab.
2. Inspect available local/cloud tools and propose the smallest environment that
   satisfies the next lab.
3. Preserve the existing unrelated machines and repositories.
4. Create exact, reversible, lab-scoped setup and teardown procedures.
5. Keep fault-injection details separate from the learner-facing ticket.
6. Ask Athanasios to reason from evidence, while actively teaching any concept or
   command that is unfamiliar.
7. Adjust the teaching depth to the exercise. Use questions and progressive hints
   when they help learning, and demonstrate a technique when explanation alone is
   insufficient.
8. Record concise learning notes rather than scoring independence.
9. Never convert a generated setup, agent-run test, or copied solution into a
   claim that Athanasios performed it.
10. Require acceptance tests before marking a lab complete.
11. Keep public documentation sanitized and free of real secrets.
12. Update this canonical record only after verified milestones.
13. Do not add a resume bullet until a final evidence review.

## Review Package to Bring Back

When the project is ready for review, provide:

- Public GitHub repository URL
- Exact commit or release to review
- Labs claimed as completed
- Completed incidents, concepts practiced, and learning notes
- Build and teardown instructions
- Output from static verification
- Output from operational tests
- Ansible second-run idempotence result
- Secret-scan result
- Any AWS cost and teardown evidence
- Known failures, shortcuts, or incomplete sections

The review should inspect repository content and, where practical, reproduce
important tests. It should not rely solely on the README's claims.
