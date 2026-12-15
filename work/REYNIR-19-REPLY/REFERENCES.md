# References for the reply on reynir/qubes-mirage-ssh-agent#19

reynir asked (14 Dec 08:20 UTC, https://github.com/reynir/qubes-mirage-ssh-agent/issues/19#issuecomment-7692157126)
for a documentation reference for point 1 of the issue: "Qubes 4.1+ passes `qubes.SshAgent+ <source>`, which fails the
hardcoded `"qubes.SshAgent "` prefix check and rejects all calls."

Result of the check: the format claim is right, "rejects all calls" was too broad (it rejects every call from a qube;
a raw `qrexec-client` call from dom0 can still send the old form), and no documentation page states the bare `+`, so
the reply cites code. Each sentence of `reply.md` is mapped to its evidence below. All upstream commits are on the
default branch of the upstream repository (fresh clones from GitHub on 14 Dec 2026, not the lab's local clones).

| Repository | Commit cited | Date |
|---|---|---|
| QubesOS/qubes-core-qrexec | `af105736920a03d5ad1baa4c0406c67578404d20` (main) | 2026-12-07 |
| QubesOS/qubes-doc | `43dfee9c459220c6460312505deecd9e7cc1e681` (main) | 2026-12-09 |
| QubesOS/qubes-core-admin-client | `9bd168a0688eb48ff711a45994b393adcb1d9945` (main) | 2026-12-07 |
| QubesOS/qubes-core-admin | `e4f81ba169bc5cd467c26ab9cf7f2970497a07af` (main) | 2026-12-14 |
| mirage/mirage-qubes | `9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15` (main = tag v2.1.0) | 2026-11-03 |
| reynir/ocaml-ssh-agent | `170545b669bd093df8bcb46d0e93ec9f70bd92ef` (main = v0.5.0) | 2026-11-04 |
| reynir/qubes-mirage-ssh-agent | `2ea4df8832ca93370d51ca3850411a7ce1d581e3` (master, after #18) | 2026-12-14 |

## 1. "There's no doc page that spells it out, so the reference is the qrexec code."

- https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/developer/services/qrexec.rst#L205-L213
  (published: https://doc.qubes-os.org/en/latest/developer/services/qrexec.html#service-policies-with-arguments).
  Documents only the explicit form: "just add the argument to the service name separated with `+`" and "The script
  will receive `ARGUMENT` as its argument". Nothing about a bare `+` when there is no argument.
- https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/developer/services/qrexec-internals.rst#L277-L287
  (published: https://doc.qubes-os.org/en/latest/developer/services/qrexec-internals.html, checked live: the page
  contains `QUBESRPC qubes.Service domX`). The VM-to-VM walkthrough still shows
  `qrexec-client -d domY -c domX,X,SOCKET11 user:cmd "DEFAULT:QUBESRPC qubes.Service domX"`, without `+`, which is the
  pre-4.1 form.
- https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/developer/services/qrexec-socket-services.rst#L16-L28
  says a socket service receives `<service_name> <source>\0`; the agent actually sends the raw descriptor after
  `QUBESRPC `, `+` included (https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/libqrexec/exec.c#L823-L827).
  Not cited in the reply; it only confirms that the docs don't describe the bare `+`.

## 2. "Since Qubes 4.1, a call without an argument is handled as a call with an empty one. qrexec appends `+` to the service name, so the target gets `user:QUBESRPC qubes.SshAgent+ <source>`. Today that's in qrexec-daemon.c"

- https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/daemon/qrexec-daemon.c#L1227-L1231
  (this is the link in the reply, as `#L1227-L1266`):

  ```c
      /*
       * If there was no service argument, pretend that an empty argument was
       * provided by appending "+" to the service name.
       */
      const char *const trailer = strchr(target_service_name, '+') ? "" : "+";
  ```
- Same file, https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/daemon/qrexec-daemon.c#L1262-L1266:
  for a VM target the command is `asprintf(&cmd, "%s:QUBESRPC %s%s %s", user, target_service_name, trailer, source_domain)`,
  sent to the target as `MSG_EXEC_CMDLINE` (dom0 targets get the same `%s%s` at lines 1244-1249). This is the path of
  every call a qube makes (qube -> qrexec-daemon -> policy -> this code).
- https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qrexec/policy/parser.py#L101-L121:
  `parse_service_and_argument(rpcname, *, no_arg="+")`: "If no argument is given, `no_arg` is returned instead. By default
  this returns `'+'`, as if argument is empty." This is the same convention on the policy side.
- The command line moved from the Python policy code into the C daemon in
  https://github.com/QubesOS/qubes-core-qrexec/commit/0ab2ac11cab6641fa6131dbc1f23e1f505aa07ce (2023, first in tag
  R4.2.0), keeping the `+`.

## 3. "...and it came in for 4.1 with QubesOS/qubes-core-qrexec@8462c4c"

- https://github.com/QubesOS/qubes-core-qrexec/commit/8462c4cb3cadd8bc39d601001f177758200b24e7 (Marek
  Marczykowski-Górecki, 2019-08-19, "policy: fix dropped call argument"): the policy's command changes from
  `'{user}:QUBESRPC {request.service} {request.source}'` to `'{user}:QUBESRPC {request.service}{request.argument} '
  '{request.source}'`, where `request.argument` is `+` when the caller gave none (parse_service_and_argument, above).
- Before it, parent `4894d7049d1c771c22864fec6bc08acc207abc5e`, qrexec/policy/parser.py lines 491-496, and tag v4.1.0
  (`ac8b046b69798abcd1c820ba7bf2b9588a7b0b96`, 2019-06-06, a development tag) still build the command without the
  argument: https://github.com/QubesOS/qubes-core-qrexec/blob/ac8b046b69798abcd1c820ba7bf2b9588a7b0b96/qrexec/policy/parser.py#L490-L496
- First tags containing 8462c4cb: `v4.1.2` (2019-10-09) and the release tags `R4.1.0-rc1`, `R4.1.0`
  (`git tag --contains 8462c4cb`). So every Qubes 4.1, 4.2 and 4.3 release sends the `+`. In Qubes 4.0 the policy was
  in qubes-core-admin and passed the service name as requested (not re-checked here; the agent was written for 4.0 and
  worked there with the `"qubes.SshAgent "` prefix).

## 4. "mirage-qubes hands the `QUBESRPC ...` part to the handler unchanged."

- https://github.com/mirage/mirage-qubes/blob/9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15/lib/rExec.ml#L278-L286:
  `parse_cmdline` drops the trailing NUL and splits at the first `:` into `(user, cmd)`, nothing else.
- Same file, https://github.com/mirage/mirage-qubes/blob/9196ab92f6d7cf9bf981d9afe6d32323eb0f8d15/lib/rExec.ml#L298-L299:
  `handler ~user cmd flow`. The same `parse_cmdline` is in v2.0.1 (lines 282-290), the minimum master's config.ml asks for.
- The Linux agent, by contrast, splits the descriptor at `+` and passes the argument to executable services as `$1` /
  `QREXEC_SERVICE_ARGUMENT` (https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/libqrexec/exec.c#L600-L623),
  which is why ordinary services never had to care. Not stated in the reply (socket services do get the raw `+`, see 1).

## 5. "One correction to the issue: it rejects every call from a qube, not every call. A raw `qrexec-client` call from dom0 can still use the old form, which is why the PR accepts both."

- Every call from a qube goes through the daemon path in 2 (the `trailer` code), so it always carries `+`.
- `qrexec-client` sends the command string it is given; qubesd's own service calls still build it without `+`:
  https://github.com/QubesOS/qubes-core-admin/blob/e4f81ba169bc5cd467c26ab9cf7f2970497a07af/qubes/vm/qubesvm.py#L2323
  (`"{}:QUBESRPC {} {}".format(user, service, source)`).
- `qvm-run --service` from dom0 adds the `+` only since R4.3.0:
  https://github.com/QubesOS/qubes-core-admin-client/blob/9bd168a0688eb48ff711a45994b393adcb1d9945/qubesadmin/app.py#L1097-L1099,
  from https://github.com/QubesOS/qubes-core-admin-client/commit/f3307e1a71d84090dc253b7b38d3552b46531e6d (2025-01-07,
  "Always pass a service argument. The argument is not really optional, and not passing one leads to bugs on the VM
  side."; first tags R4.3.0-rc4, R4.3.0).
- Live, both forms reach the agent on Qubes OS 4.3.2: see 7.
- "the PR accepts both": `String.starts_with ~prefix:"QUBESRPC qubes.SshAgent"` (PR #20 head `af8e68b`, and the
  rebased commit `0e084a3`).

## 6. "I'll send the length check to ocaml-ssh-agent's `ssh_agentc_message` instead, and rebase #20 on master without it, so #20 only carries the prefix fix."

- reynir, 14 Dec 08:33 UTC (https://github.com/reynir/qubes-mirage-ssh-agent/issues/19#issuecomment-7692450422):
  bounding the length "makes sense to do" and "As you mention in the PR that likely belongs to ocaml-ssh-agent."
- https://github.com/reynir/ocaml-ssh-agent/blob/170545b669bd093df8bcb46d0e93ec9f70bd92ef/src/parse.ml#L422-L426:
  `ssh_agentc_message` reads the 4-byte length (`BE.any_int32`) and takes that many bytes (`take32 msg_len`) with no
  upper bound, so the check fits there. No issue or PR of ours exists on reynir/ocaml-ssh-agent (GitHub search
  `repo:reynir/ocaml-ssh-agent author:faycalbaklouti`: 0 results, 14 Dec).
- #20 conflicts with master because #18 (palainp, "update to newer mirage", merged 2026-12-14T08:17:42Z) changed the
  neighbouring `Flow.write` line; the prefix-only commit `0e084a3` applies to master `2ea4df8` without conflict
  (see SUMMARY.md and `rebase/`).

## 7. Live observation (Qubes OS 4.3.2)

- This lane's bare-metal run (14 Dec 10:26 UTC, `qubes-core-qrexec-dom0-4.3.15-1`, master `2ea4df8` after #18,
  mirage-qubes 2.1.0 on qrexec protocol version 4): the unikernel console shows
  `Connection "user":"QUBESRPC qubes.SshAgent+ e2e-r19-sshcli"` for every call from the client qube (followed by
  `Wrong prefix` on master), `Connection "user":"QUBESRPC qubes.SshAgent+foo e2e-r19-sshcli"` for a call with the
  explicit argument `foo`, and `Connection "user":"QUBESRPC qubes.SshAgent dom0"` for a raw `qrexec-client` call from
  dom0, which master still serves. Record: `proof-for-publish/reynir__qubes-mirage-ssh-agent__20-rebase/` in this lane
  dir (`raw/out/base/ssh-unikernel-console.txt`, `raw/out/new/ssh-unikernel-console.txt`); tracker permalink once the
  judge publishes it.
- Earlier bare-metal record (12 Dec, `qubes-core-qrexec-dom0-4.3.15-1`), unikernel console on `master` d25eb2a:
  every call from the client qube logs `Connection "user":"QUBESRPC qubes.SshAgent+ e2e-mv2-sshcli"` and then
  `Wrong prefix`; the raw dom0 call logs `Connection "user":"QUBESRPC qubes.SshAgent dom0"` and is served:
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0dbef8665341b639fc1bbee240e1522edf7f7fbe/proofs/reynir__qubes-mirage-ssh-agent__20-mv2/raw/out/base/ssh-unikernel-console.txt
