# Incident 01: Nginx Service Failure Due to TCP Port 80 Ownership Conflict

## Status
Resolved

## Concepts Practiced and Learning Notes
- **systemd Unit State vs Socket State**: Learned that a process can be actively listening on a network port even when the expected service unit is in a `failed` state.
- **Process Supervision**: Demonstrated that PIDs should be traced back to their parent systemd service unit using `systemctl status <PID>` rather than being abruptly killed (`kill -9`), preventing automatic process restarts by supervisor daemons.
- **Socket Inspection**: Used `ss -tulpn` to map local listening ports (`:80`) to specific PIDs and process binaries (`python3`).
- **HTTP Header Verification**: Used `curl -i` to inspect the `Server` response header and verify whether the expected web server daemon or a fallback daemon handled the request.

## Reported Symptoms
Following a scheduled maintenance window, users reported that accessing the web server returned an unexpected response page titled `Legacy Maintenance Web Server v1.0`. Meanwhile, monitoring reported `nginx.service` in a `failed` state.

## Expected State
`nginx.service` should be `active (running)` and `enabled`, listening on TCP port 80 and returning `Server: nginx/1.24.0 (Ubuntu)` with standard production content.

## Scope and Impact
- **Affected Node**: `linux-ops-lab` (Ubuntu 24.04 LTS).
- **Service Impact**: Production web server content was unavailable; requests were handled by an unauthorized legacy Python maintenance daemon.

## Evidence Collected
1. `systemctl status nginx`:
   ```text
   Active: failed (Result: exit-code)
   Process: 251 ExecStart=/usr/sbin/nginx -g daemon on; master_process on; (code=exited, status=1/FAILURE)
   nginx[251]: nginx: [emerg] bind() to 0.0.0.0:80 failed (98: Address already in use)
   ```
2. `ss -tulpn | grep :80`:
   ```text
   tcp LISTEN 0 5 0.0.0.0:80 0.0.0.0:* users:(("python3",pid=213,fd=3))
   ```
3. `curl -i http://localhost`:
   ```text
   HTTP/1.0 200 OK
   Server: SimpleHTTP/0.6 Python/3.12.3
   <html><body><h1>Legacy Maintenance Web Server v1.0</h1></body></html>
   ```
4. `systemctl status 213`:
   ```text
   ● legacy-httpd.service - Legacy Maintenance HTTP Daemon
     Main PID: 213 (python3)
     CGroup: /system.slice/legacy-httpd.service
             └─213 /usr/bin/python3 /usr/local/bin/legacy-httpd.py
   ```

## Hypotheses
1. *Hypothesis 1*: Nginx configuration contained a syntax error. (Invalidated: `ExecStartPre=/usr/sbin/nginx -t` passed with code `0/SUCCESS`).
2. *Hypothesis 2*: Another service (`legacy-httpd.service` running a Python script) was holding TCP port 80 open, preventing `nginx` from binding to `0.0.0.0:80`. (Confirmed by `ss -tulpn` and `systemctl status 213`).

## Root Cause
A legacy maintenance HTTP daemon (`legacy-httpd.service`) running a Python HTTP server was enabled and active on TCP port 80. When `nginx.service` attempted to start, its `bind()` call failed with `Errno 98 (Address already in use)`.

## Corrective Action
1. Stopped the conflicting legacy service:
   ```bash
   sudo systemctl stop legacy-httpd.service
   ```
2. Disabled the legacy service to prevent autostart on reboot:
   ```bash
   sudo systemctl disable legacy-httpd.service
   ```
3. Started `nginx`:
   ```bash
   sudo systemctl start nginx
   ```
4. Verified `nginx` unit state and enablement.

## Validation
1. **Service Status**: `systemctl status nginx` confirms `active (running)`.
2. **Port Ownership**: `sudo ss -tulpn | grep :80` confirms `nginx` master and worker processes hold TCP port 80.
3. **HTTP Response**: `curl -i http://localhost` confirms `HTTP/1.1 200 OK` with `Server: nginx/1.24.0 (Ubuntu)`.

## Prevention and Earlier Detection
- **Systemd Conflict Declarations**: Add `Conflicts=legacy-httpd.service` or mask `legacy-httpd.service` so systemd prevents both services from attempting to run simultaneously.
- **Port Monitoring Alerts**: Alert when `nginx.service` enters a failed state or when the HTTP `Server` header deviates from `nginx/*`.

## Commands Used
```bash
sudo systemctl status nginx
sudo journalctl -u nginx --no-pager -n 15
sudo ss -tulpn | grep :80
curl -i http://localhost
systemctl status 213
sudo systemctl stop legacy-httpd.service
sudo systemctl disable legacy-httpd.service
sudo systemctl start nginx
```

## Sanitization Notes
Local loopback and private test IP addresses used; no production credentials or confidential data involved.
