# Runbook: Service Startup Failure and Port Ownership Troubleshooting

## Purpose and Applicability
Standard operating procedure for diagnosing systemd services that fail to start, with emphasis on resolving network port binding conflicts (`Errno 98: Address already in use`). Applies to both Debian/Ubuntu (`apt`/`systemd`) and RHEL/Rocky (`dnf`/`systemd`) Linux distributions.

## Preconditions and Safety Warnings
- Perform non-destructive diagnostics first before taking corrective action.
- Do NOT reboot the system to resolve port conflicts unless all options have been exhausted.
- Do NOT execute broad process termination (`killall` or `kill -9`) without identifying the parent service; doing so may trigger supervisor auto-restart loops or terminate critical workloads.

## Expected Healthy State
1. Target service unit status is `active (running)`.
2. Target service is `enabled` for automatic startup at boot.
3. Socket inspection confirms the target service PID owns the intended TCP/UDP listening port(s).
4. Application response checks (`curl`, health endpoint) return expected headers and content.

## Diagnostic Sequence

### 1. Check Service Unit Status
```bash
sudo systemctl status <service-name>
```
Look for:
- `Active:` status (e.g., `failed`, `inactive`).
- Exit code (e.g., `code=exited, status=1/FAILURE`).
- Recent log output attached to the unit summary.

### 2. Inspect Detailed Unit Logs
```bash
sudo journalctl -u <service-name> --no-pager -n 50
```
Search for specific error messages such as:
- `bind() to 0.0.0.0:<port> failed (98: Address already in use)`
- `Permission denied` (Unix permissions or SELinux/AppArmor denials)
- `No such file or directory` (Executable path or configuration path mismatch)

### 3. Inspect Port Ownership
If logs indicate a port binding error, identify the process currently holding the port:
```bash
sudo ss -tulpn | grep :<port-number>
```
Note the **Process Name** and **PID** from the `users:(("name",pid=123,fd=3))` column.

### 4. Trace PID to Parent Systemd Service
Determine which systemd unit manages the conflicting process:
```bash
systemctl status <PID>
```
Identify the `.service` name from the header or `CGroup:` hierarchy.

---

## Corrective Options (Least to Most Disruptive)

### Option A: Standard Service Deactivation (Recommended)
If the conflicting process is an obsolete, rogue, or legacy service:
```bash
# Stop the conflicting service cleanly
sudo systemctl stop <conflicting-service-name>

# Disable it to prevent automatic restart on boot
sudo systemctl disable <conflicting-service-name>

# Start the intended service
sudo systemctl start <target-service-name>
```

### Option B: Masking the Conflicting Service
If another automated process attempts to restart the conflicting unit:
```bash
sudo systemctl mask <conflicting-service-name>
```

### Option C: Port Reconfiguration
If both services must coexist, reconfigure the secondary service to listen on a non-conflicting port (e.g., change `80` to `8080` in its configuration file) and restart it.

---

## Validation
Verify service recovery and endpoint health:
```bash
# 1. Verify service state
sudo systemctl status <target-service-name>

# 2. Verify port ownership
sudo ss -tulpn | grep :<port-number>

# 3. Test application endpoint
curl -i http://localhost:<port-number>
```

## Rollback or Recovery
If stopping the conflicting service breaks an unexpected dependency:
```bash
sudo systemctl stop <target-service-name>
sudo systemctl start <conflicting-service-name>
```

## Distribution-Specific Differences
- **Ubuntu/Debian**: Default web service is `nginx` or `apache2`. AppArmor profiles may occasionally restrict binding to non-standard ports.
- **RHEL/Rocky Linux**: Default HTTP service context is governed by SELinux. If port binding fails with `Permission denied` (rather than `Address already in use`), check SELinux port contexts (`semanage port -l | grep http_port_t`).

## References
- `systemctl(1)` man page
- `journalctl(1)` man page
- `ss(8)` man page
