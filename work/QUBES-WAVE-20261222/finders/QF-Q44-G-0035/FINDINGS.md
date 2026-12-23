# Security Audit Findings — Q44-G-0035

Chunk: `Q44-G-0035` | Tree: `r44` | Target: `qubes-core-qrexec/libqrexec/exec.c:1-774`

## LEAD Q44-G-0035-01 | qubes-core-qrexec/libqrexec/exec.c:723 | Non-canonical IPv4/IPv6 host parsing in qubes_tcp_connect bypasses qrexec policy deny rules on bare /dev/tcp services

- **Trust boundary & call chain:**
  `cross-qube RPC` (compromised source qube -> target AppVM/ProxyVM/NetVM) or `guest -> dom0` (if a dom0 service uses a bare `/dev/tcp` symlink):
  1. Source qube triggers RPC `my.TcpService+<host>+<port>` via vchan (`MSG_TRIGGER_SERVICE3`/`4`).
  2. `qubes-core-qrexec/daemon/qrexec-daemon.c:1494-1577` validates length/NULs and runs `sanitize_name(untrusted_service_name, "+")` (`daemon/qrexec-daemon.c:861-879`), which permits `[A-Za-z0-9_.-+]`.
  3. `qubes-core-qrexec/qrexec/policy/parser.py:1608-1626` evaluates qrexec policy rules by exact string comparison on `request.argument` (e.g., `self.argument == request.argument`, or wildcard `*`).
  4. On `allow`, `daemon/qrexec-daemon.c:1235-1275` forwards `"QUBESRPC my.TcpService+<host>+<port> ..."` to either dom0 (`daemon/qrexec-daemon-common.c:run_qrexec_to_dom0:529` -> `prepare_local_fds:427`) or the target VM (`agent/qrexec-agent.c:handle_server_exec_request_init:613` -> `agent/qrexec-agent-data.c:handle_new_process_common:254`).
  5. `libqrexec/exec.c:execute_parsed_qubes_rpc_command:684` -> `libqrexec/exec.c:find_qrexec_service:792-797, 831-896` detects the `/dev/tcp` symlink (`exec.c:409-424`), splits `cmd->arg` on the last `+` into `host` and `port`, rewrites remaining `+` in `host` to `:`, rejects `_`, and calls `qubes_tcp_connect(host, port)` (`exec.c:892`).
  6. `libqrexec/exec.c:qubes_tcp_connect:723-774` validates `port` strictly via `validate_port(port)` (`exec.c:726`), then passes `host` directly to `getaddrinfo(host, port, &hints, &addrs)` (`exec.c:743`).

- **Attacker-controlled input, vulnerable code, and root cause:**
  For a service implemented as a symlink to bare `/dev/tcp` (documented in `qubes-core-qrexec/doc/execution.rst:229-248`), the calling qube controls the full service argument `<host>+<port>` using characters in `[A-Za-z0-9.-+]` (with `+` mapped to `:` by `find_qrexec_service:870-871`).

  Vulnerable code (`qubes-core-qrexec/libqrexec/exec.c:723-750`):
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
      LOG(DEBUG, "Connecting to %s%s%s:%s",
                 must_be_ipv6_addr ? "[" : "",
                 host,
                 must_be_ipv6_addr ? "]" : "",
                 port);
      struct addrinfo hints = {
          .ai_flags = AI_NUMERICSERV | AI_NUMERICHOST,
          .ai_family = must_be_ipv6_addr ? AF_INET6 : AF_UNSPEC,
          .ai_socktype = SOCK_STREAM,
          .ai_protocol = IPPROTO_TCP,
      }, *addrs;
      int rc = getaddrinfo(host, port, &hints, &addrs);
  ```

  While `validate_port` (`exec.c:704-721`) enforces a single canonical decimal representation for TCP ports (`1..65535`, no leading zeros or overflow), `qubes_tcp_connect` relies solely on glibc `getaddrinfo(..., AI_NUMERICHOST)` to validate `host`. On Linux glibc, `AI_NUMERICHOST` accepts legacy `inet_aton` IPv4 syntaxes (octal `0177.0.0.1`, shorthand `127.1` / `0177.1`, 32-bit decimal `2130706433`, hexadecimal `0x7f000001`), IPv4-mapped IPv6 addresses (`::ffff:127.0.0.1` encoded in the qrexec argument as `++ffff+127.0.0.1`, or `++ffff+7f00+1`, which connect to IPv4-only `127.0.0.1` listeners over an `AF_INET6` socket), and non-RFC-5952 IPv6 spellings (`0+0+0+0+0+0+0+1`, `0000++1`). Every one of those strings is permitted by `sanitize_name(..., "+")` and `find_qrexec_service`, so an attacker can connect to a denied IP address (e.g., `127.0.0.1` or `::1`) whenever the qrexec policy uses an exact-argument `deny` rule followed by a broader `*` `allow` rule (for example, denying `+127.0.0.1+8080` while allowing `*`).

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - **Not triggered under Qubes OS defaults:** Neither shipped `/dev/tcp` symlink in `qubes-core-agent-linux/qubes-rpc/Makefile:103-104` uses the bare `/dev/tcp` form — `qubes.UpdatesProxy` links to `/dev/tcp/127.0.0.1/8082` (fixed host and port) and `qubes.ConnectTCP` links to `/dev/tcp/127.0.0.1` (fixed host; also `deny` by default).
  - Requires an administrator to configure a custom bare `/dev/tcp` symlink service (as documented in `doc/execution.rst:234`) **and** protect specific target hosts with a denylist-style qrexec policy (deny specific `+IP+PORT`, allow `*`) rather than an allowlist of exact permitted `+IP+PORT` arguments.
  - Behavior of `getaddrinfo(AI_NUMERICHOST)` and `AF_INET6` connect to `::ffff:127.0.0.1` reaching an IPv4-only listener was verified against Linux glibc on this workstation; target Qubes OS RPM build flags were inspected in `libqrexec/Makefile`, not run inside a live Qubes OS VM.

- **Decisive verification observation (description only):**
  Configure a test `/dev/tcp` symlink service in a target qube with a policy rule denying `+127.0.0.1+<port>` and allowing `*`, and run an IPv4-only TCP listener on `127.0.0.1:<port>`. Calling the service with `+127.0.0.1+<port>` should be refused by policy, whereas calling it with non-canonical spellings (`+0177.0.0.1+<port>`, `+127.1+<port>`, `+2130706433+<port>`, `+0x7f000001+<port>`, or `++ffff+127.0.0.1+<port>`) passes policy and establishes a TCP connection to the `127.0.0.1:<port>` listener. After fixing `qubes_tcp_connect` to require canonical `inet_pton` + `inet_ntop` equality (and rejecting IPv4-mapped IPv6 or enforcing RFC 5952 form), all non-canonical forms should fail with `QREXEC_EXIT_PROBLEM` (125) and zero connections to the listener.

- **Duplicate check:**
  New. Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QubesOS/qubes-doc#1787` addressed overly broad `qubes.ConnectTCP` documentation examples.
  - `ref/tracker/audit/phase1/core-admin.md` (L4) addressed shell arithmetic port validation in `qubes-core-admin/qubes-rpc/qubes.ConnectTCP`.
  - `ref/tracker/advisories/02-outside-threat-model-worth-fixing/16-LOW-qrexec-policy-and-daemon-robustness.md` and `audit/phase1/qrexec.md` covered `load_service_config()` invalid `free(user)` and daemon/policy issues, not `qubes_tcp_connect` host canonicalization.

- **Comparison with tree `r43`:**
  Present and identical in `r43` (`qubes-core-qrexec/libqrexec/exec.c:723-774` has zero diff versus `r44`).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar -k 10 r44:qubes-core-qrexec/libqrexec/exec.c:qubes_tcp_connect` top hits checked:
    1. `qubes-core-qrexec/libqrexec/exec.c:qubes_connect` (302-341): `AF_UNIX` socket paths only, no IP parsing.
    2. `qubes-core-agent-linux/network/qvm-connect-tcp` (2-44): client helper taking only port/VM name for `qubes.ConnectTCP` (note: uses bash `[[ "$1" -ge 1 ]]` arithmetic on local CLI arg, same-VM only).
    3. `qubes-core-admin/qubes-rpc/qubes.ConnectTCP` (2-10): dom0 bash script connecting strictly to hardcoded `localhost:"$PORT"` (no attacker host; port check previously audited as L4 in `phase1/core-admin.md`).
    4. `qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:connect_socket` (151-185): `AF_UNIX` path or inherited FD only, no IP parsing.
    5. `qubes-core-qrexec/agent/qrexec-client-vm.c:connect_unix_socket`, `daemon/qrexec-daemon-common.c:connect_unix_socket`, `qubes-core-qubesdb/client/qdb-client.c:connect_to_daemon`: `AF_UNIX` only.
  - `qubesidx.py query --tree r44 -k 10 "getaddrinfo AI_NUMERICHOST tcp connect IP address validation"` + `rg "AI_NUMERICHOST|getaddrinfo("` across `r44`:
    1. `qubes-core-admin/qubes/firewall.py:DstHost.__init__` (101-168): uses `socket.inet_pton` and explicitly checks `untrusted_value.count(".") == 3` for IPv4, so it already rejects `inet_aton` shorthand/octal/hex/integer forms (not affected).
    2. `qubes-core-agent-linux/qubesagent/firewall.py:FirewallWorker.resolve_dns` (137-154): resolves trusted admin-configured firewall FQDN rules, not guest arguments (not affected).
    3. No other caller of `AI_NUMERICHOST` exists in `r44`.

- **Confidence:** `low`
  The glibc `getaddrinfo(AI_NUMERICHOST)` canonicalization gap and IPv4-mapped IPv6 bypass are verified and deterministic, but security impact requires a non-default bare `/dev/tcp` symlink service paired with a denylist-style qrexec policy (`deny` specific IP, `allow *`). Under Qubes OS defaults, no shipped service exposes attacker-controlled hosts to `qubes_tcp_connect`.
