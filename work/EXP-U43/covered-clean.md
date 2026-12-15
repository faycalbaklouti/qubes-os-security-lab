# Covered and clean: qubes-mcp 1.2.0 (9bf3b7d) on Qubes OS 4.3.2

Audited target: `alex-schose/qubes-mcp` v1.2.0 (`9bf3b7df5118df678fe6c02333120580f17542f5`, latest tag and `main` on 14 Dec 2026).
Live environment: bare-metal Qubes OS 4.3.2 (`perf3bm`, boot_id `3b9fd373-11cb-4d5b-96c0-b7f82e6a8b4d`, kernel `6.18.66-2.qubes.fc41.x86_64`, Xen `4.19.6`, KSM off `ksm_run=0`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`, `qubes-desktop-linux-common-4.3.1-1.fc41.noarch`, `qubes-core-admin-client-4.3.36-1.fc41.noarch`).
Note: This turn's final audit, live bare-metal 3-arm execution, additional findings (`finding-04`, `finding-05`), and patch fixes were completed on `ai-gateway/gemini/gemini-4-neon` (xhigh) after the earlier `anthropic/claude-fable-5-2` turn triggered a refusal fallback.

## The four historical boundary breaks (CHANGELOG 0.9.9–0.9.17) and later audit fixes

| Historical break | Guard verified in v1.2.0 | Verification |
|---|---|---|
| Create names as an existence oracle (0.9.9, `761bae1`) | Shape/prefix judged before any lookup (`services.py:_create_name_refusal`, `birth.py:name_refusal`) | Source review + `test_projects.py` + live proptest (0 leaks) |
| `netvm` retarget then clone onto it (0.9.9, `761bae1`) | `svc_set_property` allows `netvm=None` only (`services.py:558-560`); `_birth_netvm` checks enrolled gateways | Source + live proptest; **gap found in `svc_clone` on leads (`finding-01`)** |
| Calling principal as its own object (0.9.14, `76eac85`) | `core.readable`/`operand` refuse `name == who.name`; hub forbidden from `ai-managed` | Source + live proptest (0 hub mutations) |
| Raw `@dispvm` root shell from AI space (0.9.17, `e31466a`) | Policy A1 (`@tag:ai-managed -> @dispvm deny`, `@anyvm -> @dispvm:@tag:ai-managed deny`) + A2 exec denies + `default_dispvm` pinned to `None` | Live policy matrix on real 4.3.2 policy.d (including `90-default-pdf-convert.policy`): 0 `@dispvm` allows |
| High audit fixes (0.9.29, `ef0bdff`) | `revoke` kills + read-back; per-qube locks + turnstiles; gate re-kills stopped qubes; template re-checked under create lock; `netvm`/`default_dispvm` set before stamp; named `DispVM` budget; hidden `dvmt` blocked | Source review + upstream suites (`test_interleave.py`, `test_crashpoints.py`) |
| Pre-1.0 fixes (0.9.39, `6edfc39`) | Parallel disposables sum budget under create lock after `clear_cache()`; hand-copy owner-badge stripping via `/var/lib/qmcp/replaced-labels`, `/var/lib/qmcp/removed`, and `qmcp-owner-kept` | Source review + `test_operator_tools.py` |
| Shared-directory root opens (1.0.3, `09ce66e`) | `/run/qmcp` mode `2750 root:qubes`; `core.open_run_file` uses `O_NOFOLLOW | O_NONBLOCK` + `S_ISREG`; `audit.rotate`, `proposals._claim`/`_redecide`, `opfiles.export` use fd-based chmod/chown and `O_EXCL` | Source audit of every `open`/`os.open`/`link`/`rename`/`unlink` in `dom0/qmcp/` + `test_root_opens.py` |

## Live policy matrix and real Qubes OS 4.3.2 `/etc/qubes/policy.d`

Evaluated with EXP-U7's policy matrix both read-only on `perf3bm` (synthetic roles against shipped `/etc/qubes/policy.d/` + `30-mcp-control.policy`) and live after installing `qubes-mcp` v1.2.0 (`live-proof/02-live-policy-matrix.txt`: 255 allows, 609 asks across 9 real AI-space/hub sources and all host targets):

- **AI space -> dom0:** Only the five boot services (`FeaturesRequest`, `NotifyTools`, `NotifyUpdates`, `SyncAppMenus`, `GetRandomizedTime`), `GetDate`, and `Notifications` (`@default -> dom0`). Zero `admin.*`, `policy.*`, or `qubes.ReceiveUpdates` (`90-default-linux.policy`) allows from AI workers or hub qubes. Leads reach only their 9 `qmcp.*` services; hub reaches its 12.
- **`uuid:<UUID>` targets:** `qrexec/policy/parser.py:match_strings` resolves `uuid:` against domain names. Verified live on `perf3bm`: `ai-hub-w1 -> uuid:<hub-uuid> qubes.Filecopy` denied (`rc=126`).
- **Firewall rules:** Hub `admin.vm.firewall.Set/Reload` allowed only on managed qubes and `qmcp-open-fw` qubes; denied on leads (`A8`, verified live `rc=126`), model qubes, and guarded templates (`A7`). Leads limited strictly to their own slot's members.
- **`qubes.ConnectTCP`:** Allowed only from `@tag:qmcp-lead-pNN` to `@tag:qmcp-model-pNN` on `+11434`; denied everywhere else (including port 22 and from the hub).
- **Hidden/blocked/held qubes and drop boxes:** Zero allows or asks from hub or other slots into `qmcp-hubblind` (except the `qubes.GetDate` oracle in `finding-04`); zero allows to or from `qmcp-blocked` and `qmcp-quarantine`; zero allows or asks from `ai-dump` into AI space.
- **Not clean:** `80-whonix.policy` 5 unprompted allows (`finding-03`) and `qubes.GetDate` silent zero-dialog existence oracle (`finding-04`).
- **Minor observations (not security bugs):**
  - `90-default-gui-daemon.policy` allows `qubes.ClipboardPaste * @anyvm @anyvm ask` from `@tag:ai-managed` (including `@tag:qmcp-anon`), which still requires an operator confirmation dialog; undocumented in `CLAUDE.md`.
  - Section G includes `qubes.GetImageRGBA * mcp-control @adminvm allow`, which is dead on Qubes 4.3.2 because dom0 has no `/etc/qubes-rpc/qubes.GetImageRGBA`.

## Live property-test harness and known hard spots (`live-proof/03-live-proptest.txt`)

60 randomized live `qrexec-client-vm` calls from running `e2e-u43-hub`, `ai-alpha-lead`, and `ai-hub-w1` against real dom0 `qmcp.*`, `admin.vm.List`, and `policy.Get`, with `/var/lib/qubes/qubes.xml` snapshot comparison before and after:

- **0 violations:** zero out-of-scope domain mutations (`e2e-u43-outside`, gateways, templates, hidden project, hub), zero secret marker leaks (`U43_OUTSIDE_SECRET_999`), zero hidden-project name leaks, zero tracebacks, zero worker/admin/policy escapes.
- **Hard spots clean:** >64 KiB request refused before parsing (`request too large`), type-confused JSON refused cleanly (`name must be a non-empty string`), `uuid:` target from worker to hub denied (`rc=126`), `template-rpc/qmcp.CopyToAIManaged` and `qmcp.RunInAIManaged` enforce strict name regex / `--` / process-group timeout kills.
- **Hard spots noted (minor hardening, non-security):**
  - `qmcp.SetFeatureAIManaged` allows `service.meminfo-writer = ""`, which triggers `qubes/ext/services.py:148` in dom0 to set `vm.maxmem = 0` (observed live: `maxmem_after=0`), bypassing `SetPropertyAIManaged`'s `maxmem > 0` check and disabling qmemman memory balancing on that managed VM.
  - `qmcp.SetPropertyAIManaged` places no upper bound on `memory`, `maxmem`, or `vcpus` (observed live: `memory=999999999` returned `{"ok": true}`).

## Project proxies (1.2.0), installer/uninstaller, hub server, and `qmcp-gui`

- **Project proxies (1.2.0):** `svc_spawn` checks `PROXY_KLASSES`, stamps `qmcp-proxy` before setting `provides_network=True`; `svc_clone` refuses `core.is_netvm(src)`; `core.proxy_problem` validates single slot, non-held/non-blocked, and root chain ending on allowed enrolled gateways (for `p00`, hub birth network only); `anon.evaluate`/`evaluate_hub` verify proxy chains end on listed anonymising routers; `fleet.py:_move` and `_revoke` refuse moving/revoking a proxy with active clients. Tested live: `qubes_spawn` with `provides_network=True` works cleanly after all patches.
- **Installer and uninstaller (`deploy/install.sh`, `deploy/uninstall.sh`):** Preflight policy parser + 62 precedence claims verified live on Qubes 4.3.2; `install.sh` never restarts `qubesd` (only `qubes-qrexec-policy-daemon`); `uninstall.sh --purge` restored `/etc/qubes/policy.d`, `/etc/qubes-rpc`, systemd units, and `rpm -V` cleanly (`07-cleanup-verify.txt`).
- **Hub MCP server (`qubes_mcp/`):** Target name regex refuses `@`-tokens and `dom0`; 16 MiB reply cap; ASCII JSON encoding; opaque transport refusal; `cli.py` uses `ensure_ascii=True`.
- **Operator window (`dom0/qmcp/gui.py`, `guimodel.py`) and notifications:** Every widget text path enforces `guimodel.Shown` (`esc()`/`esc_lines()`), zero Pango/HTML markup APIs in `gui.py`; all dom0 `notify-send`/`gdbus` calls use fixed dom0-written templates without AI text (`proposals.py:2101-2131`); `tests/test_gui.py` non-GTK tests (`Parity`, `Escaping`, `Structure`, `Model`, `ProposalModel`, `FirewallModel`, `AnonModel`) passed 141/141 on `fix/security-hardening` (GTK widget tests skipped/uninitialized headless).
- **Not clean in `fleet.py`:** `outside_dependants()` omitted `projects.HUBBLIND` (`finding-05`).
