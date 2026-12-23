## LEAD Q43-D-0021-01 | qubes-core-qrexec/libqrexec/exec.c:857 | Non-canonical IPv4/IPv6 host encodings in `/dev/tcp` qrexec service arguments bypass exact-argument qrexec policy deny rules

### Trust boundary and call chain
- **Trust boundary:** `cross-qube RPC` (compromised client AppVM/DispVM -> target AppVM/NetVM/ProxyVM hosting a `/dev/tcp` qrexec service) or `guest -> dom0` (if dom0 hosts a `/dev/tcp` symlink service).
- **Exact call chain:**
  1. Untrusted client qube sends `MSG_TRIGGER_SERVICE` / `MSG_TRIGGER_SERVICE3` / `MSG_TRIGGER_SERVICE4` with attacker-controlled `service_name` (e.g., `custom.ConnectTCP+0177.0.0.1+80` or `custom.ConnectTCP+127.1+80` or `custom.ConnectTCP+2130706433+80` or `custom.ConnectTCP+++ffff+127.0.0.1+80`) over the control vchan to `qrexec-daemon` in dom0 (`qubes-core-qrexec/daemon/qrexec-daemon.c:1466-1586`).
  2. `qrexec-daemon` sanitizes `service_name` with `sanitize_name(untrusted_service_name, "+")` (`daemon/qrexec-daemon.c:861-881,1446`), allowing all of `[A-Za-z0-9_.-+]`, and passes it to `qrexec-policy-daemon` / `qrexec-policy-exec` (`daemon/qrexec-daemon.c:1003-1025,1203-1206`).
  3. Policy engine (`qrexec/policy/parser.py:136-195,964-1015`) matches the argument literally as a string against policy rules (e.g., exact `deny` rules such as `custom.ConnectTCP +127.0.0.1+8080 ... deny` or `custom.ConnectTCP +169.254.169.254+80 ... deny` followed by a broader `* ... allow` rule). Non-canonical encodings do not match the canonical `deny` rule string and fall through to `allow`.
  4. `qrexec-daemon` sends `MSG_EXEC_CMDLINE` (or `MSG_JUST_EXEC`) to the target VM (`daemon/qrexec-daemon.c:1264-1276`).
  5. Target VM's `qrexec-agent` receives the command in `handle_server_exec_request_init()` (`agent/qrexec-agent.c:596-649`), parses it with `parse_qubes_rpc_command()` (`libqrexec/exec.c:536-643`), and spawns `handle_new_process_common()` (`agent/qrexec-agent-data.c:201-258`) -> `execute_parsed_qubes_rpc_command()` (`libqrexec/exec.c:677-685`) -> `find_qrexec_service()` (`libqrexec/exec.c:776-929`) (or via `handle_just_exec()` at `agent/qrexec-agent-data.c:154`; for dom0 target, `daemon/qrexec-daemon-common.c:427,529`).
  6. `find_qrexec_service()` resolves the `/dev/tcp` symlink (`exec.c:792-798,831`), extracts `host` and `port` from `cmd->arg` (`exec.c:857-875`), and calls `qubes_tcp_connect(host, port)` (`exec.c:892`, defined at `exec.c:723-774`).

### Attacker-controlled input, vulnerable code, and defect
The attacker controls the entire qrexec service argument `cmd->arg` (composed of characters from `[A-Za-z0-9_.-+]`).

Vulnerable code in `qubes-core-qrexec/libqrexec/exec.c:857-895`:
```c
            if (host == NULL) {
                /* Get both host and port from service arguments */
                host = cmd->arg;
                port = strrchr(cmd->arg, '+');
                if (port == NULL) {
                    LOG(ERROR, "No port provided, cannot connect to %s", cmd->arg);
                    return -2;
                }
                *port = '\0';
                for (char *p = host; p < port; ++p) {
                    if (*p == '_') {
                        LOG(ERROR, "Underscore not allowed in hostname %s", host);
                        return -2;
                    }
                    if (*p == '+')
                        *p = ':';
                }
                port++;
            } else {
                /* Get just port from service arguments */
                port = cmd->arg;
            }
        } else {
            if (cmd->arg != NULL && *cmd->arg != '\0') {
                LOG(ERROR, "Unexpected argument %s to service %s", cmd->arg,
                    path_buffer->data);
                return -2;
            }
        }

        if (cmd->send_service_descriptor) {
            /* send part after "QUBESRPC ", including trailing NUL */
            const char *desc = cmd->command;
            buffer_append(stdin_buffer, desc, strlen(desc) + 1);
        }

        int res = qubes_tcp_connect(host, port);
```
And in its direct callee `qubes_tcp_connect()` (`qubes-core-qrexec/libqrexec/exec.c:723-744`):
```c
static int qubes_tcp_connect(const char *host, const char *port)
{
    // Work around a glibc bug: overly-large port numbers not rejected
    if (!validate_port(port)) {
        LOG(ERROR, "Invalid port number %s", port);
        return -1;
    }
    /* If there is ':' or '%' in the host, then this must be an IPv6 address, not IPv4. */
    bool const must_be_ipv6_addr = strchr(host, ':') != NULL || strchr(host, '%') != NULL;
    ...
    struct addrinfo hints = {
        .ai_flags = AI_NUMERICSERV | AI_NUMERICHOST,
        .ai_family = must_be_ipv6_addr ? AF_INET6 : AF_UNSPEC,
        .ai_socktype = SOCK_STREAM,
        .ai_protocol = IPPROTO_TCP,
    }, *addrs;
    int rc = getaddrinfo(host, port, &hints, &addrs);
```

What goes wrong:
1. **No canonical IP address validation before `getaddrinfo(..., AI_NUMERICHOST)`:** While `validate_port()` (`exec.c:704-721`) strictly requires canonical base-10 ports without leading zeros (specifically preventing port aliases like `080` or `00080`), `find_qrexec_service()` performs no equivalent validation on `host` — it only rejects `'_'` and rewrites `'+'` to `':'`. On glibc Linux, `getaddrinfo()` with `AI_NUMERICHOST` accepts full `inet_aton`-compatible non-canonical IPv4 syntax (octal octets such as `0177.0.0.1`, hex `0x7f000001` / `0x7f.0.0.1`, 2-/3-part shorthand `127.1`, single 32-bit decimal integer `2130706433`, `0` -> `0.0.0.0`) as well as non-canonical IPv6 spellings (uncompressed `0:0:0:0:0:0:0:1`, leading zeros `::01`, uppercase hex, and IPv4-mapped IPv6 `::ffff:127.0.0.1` / `::ffff:7f00:1`, which on dual-stack Linux sockets reaches IPv4 listeners).
2. Because qrexec policy matches the service argument as an opaque string (`qrexec/policy/parser.py`), any policy protecting a `/dev/tcp` symlink service by denying specific IP+port arguments (e.g., denying loopback `+127.0.0.1+<port>`, `+++1+<port>`, or an internal/metadata IP) while allowing a wildcard `*` rule is bypassed by supplying any non-canonical representation of the same address. All required characters (`0-9`, `a-f`, `A-F`, `x`, `.`, `+`) pass `qrexec-daemon.c:sanitize_name()` unmodified.
3. **Secondary in-place mutation defect (`exec.c:864,871`):** `find_qrexec_service()` modifies `cmd->arg` (which points into `cmd->service_descriptor`, `exec.c:623`) in place by overwriting the port separator `'+'` with `'\0'` and converting `'+'` to `':'` in the host portion, without updating `cmd->service_descriptor_len`. Later consumers of `cmd->service_descriptor` (e.g., `open_logger()` at `libqrexec/open_logger.c:20`, which formats `"%.*s-%s"` using `service_descriptor_len` and `service_descriptor`) see a truncated string (stopping at the embedded NUL where `+<port>` started) with `:` instead of `+` in the syslog tag.

### Preconditions under Qubes OS defaults and unverified assumptions
- **Important caveat under Qubes OS defaults:** Neither of the two `/dev/tcp` symlinks shipped by default in `qubes-core-agent-linux` (`qubes-rpc/Makefile:100-101`) uses the bare `/dev/tcp` target:
  - `/etc/qubes-rpc/qubes.ConnectTCP` -> `/dev/tcp/127.0.0.1` (host is fixed in symlink; only port is taken from `cmd->arg`, which `validate_port()` strictly canonicalizes; also denied by default in `90-default.policy:22`).
  - `/etc/qubes-rpc/qubes.UpdatesProxy` -> `/dev/tcp/127.0.0.1/8082` (both host and port are fixed; any non-empty `cmd->arg` is rejected at `exec.c:879-883`).
- Exploitation therefore requires an **opt-in / user- or addon-configured** `/dev/tcp` symlink service (a documented first-class feature in `qubes-core-qrexec/doc/execution.rst:229-248` and tested in `qrexec/tests/socket/agent.py:1100-1132`) combined with a policy that uses exact-argument `deny` rules before a wildcard `allow` rule (or relies on exact string matching for logging/auditing of allowed hosts).
- Unverified assumption: whether any third-party/community Qubes addon outside the `r43` core tree ships a bare `/dev/tcp` symlink service.

### Decisive observation for verification
- Configure a target service symlink pointing to `/dev/tcp` (with `skip-service-descriptor=true`) and a qrexec policy denying `+127.0.0.1+8080` (and `+++1+8080`) while allowing `*` from a client qube to the target qube with a TCP listener on `127.0.0.1:8080`.
- **Pre-fix decisive observation:** Calling the service with `+127.0.0.1+8080` is denied by policy, whereas calling it with `+0177.0.0.1+8080`, `+127.1+8080`, `+2130706433+8080`, `+0x7f000001+8080`, or `+++ffff+127.0.0.1+8080` is allowed by policy and `find_qrexec_service()` -> `qubes_tcp_connect()` connects directly to the denied `127.0.0.1:8080` listener.
- **Post-fix decisive observation:** Rejecting any `host` that does not round-trip identically through `inet_pton()` + `inet_ntop()` (strict canonical IPv4 dotted-quad or RFC 5952 canonical IPv6, rejecting IPv4-mapped IPv6 or requiring explicit canonical validation) causes all non-canonical forms to fail with `QREXEC_EXIT_PROBLEM` (125) and zero connection to `127.0.0.1:8080`.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **New** (not previously reported or fixed).
- Related prior item `ADV:11-LOW-dom0-qubesd-startup-and-save-failures` (`tracker/advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md:68`) covered bash octal port parsing in dom0's shell script `qubes-core-admin/qubes-rpc/qubes.ConnectTCP`, not non-canonical IPv4/IPv6 host parsing in C `libqrexec/exec.c:find_qrexec_service()` / `qubes_tcp_connect()`.
- Upstream issue `#11187` (seen in tracker metadata) is about `exec.c:878-884` rejecting `service+arg` symlinks to `/dev/tcp/host/port`, unrelated to this policy-bypass / canonicalization bug.

### Presence in `r44`
- **Yes — identical in `r44`.** `diff -u` of `trees/r43/qubes-core-qrexec/libqrexec/exec.c` vs `trees/r44/qubes-core-qrexec/libqrexec/exec.c` shows lines 704-950 (`validate_port`, `qubes_tcp_connect`, `find_qrexec_service`, `exec_wait_for_session`) are completely identical in `r44`.

### Cross-repo variant check (`qubesidx.py`)
- Ran `qubesidx.py similar r43:qubes-core-qrexec/libqrexec/exec.c:find_qrexec_service` and `qubesidx.py query 'dev/tcp getaddrinfo AI_NUMERICHOST non-canonical IP address policy bypass'`, `qubesidx.py query 'qubes_tcp_connect validate_port AI_NUMERICHOST /dev/tcp symlink'`, and `qubesidx.py query 'non-canonical IPv4 octal hex inet_aton getaddrinfo allowlist denylist bypass'`, plus tree-wide grep for `AI_NUMERICHOST` and `getaddrinfo`:
  - `qubes-core-qrexec/libqrexec/exec.c:qubes_tcp_connect` (`r43` and `r44`, lines 723-774): direct callee implementing the `getaddrinfo(..., AI_NUMERICHOST | AI_NUMERICSERV)` call — same root cause (in chunk `Q43-D-0020` / `Q44-G-0035`).
  - `qubes-core-admin/qubes-rpc/qubes.ConnectTCP` (`r43`/`r44`, lines 2-10): bash script targeting only `localhost:$PORT` (fixed host); already covered in `ADV:11-LOW` for bash octal port evaluation.
  - `qubes-core-agent-linux/network/qvm-connect-tcp` (`r43`/`r44`, lines 2-44): client-side helper invoking `qrexec-client-vm "$DOMAIN" qubes.ConnectTCP+$PORT`, validates port with regex; does not parse host.
  - `qubes-core-agent-linux/qubesagent/firewall.py:FirewallWorker.resolve_dns` (`r43`/`r44`, lines 137-154): calls `socket.getaddrinfo(fqdn, None, ...)` for DNS-based firewall rules (from trusted QubesDB firewall rules set by dom0, not untrusted guest input).
  - `qubes-core-admin/qubes/firewall.py:DstHost.__init__` (`r43`/`r44`, lines 101-168): uses Python's `ipaddress.ip_network`, which strictly rejects octal/hex/shorthand IPv4 (no variant).
  - `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:connect_socket` (`r43`/`r44`, lines 151-185): AF_UNIX only, no `getaddrinfo`/TCP.
  - No other `AI_NUMERICHOST` call exists anywhere in the `r43` tree.

### Confidence
- **Medium** (mechanism is 100% confirmed directly in code and verified against glibc `getaddrinfo(AI_NUMERICHOST)` behavior: `0177.0.0.1`, `127.1`, `0x7f000001`, `2130706433`, `0:0:0:0:0:0:0:1`, `::ffff:127.0.0.1` all resolve to loopback; rated `medium` rather than `high` strictly because exploitation depends on an opt-in bare `/dev/tcp` symlink service with denylist-before-allow policy, since default shipped `/dev/tcp` symlinks hardcode the host `127.0.0.1`).
