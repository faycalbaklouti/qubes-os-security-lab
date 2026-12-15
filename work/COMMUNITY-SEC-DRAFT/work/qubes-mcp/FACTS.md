# Fact list for the three qubes-mcp reports

Target: alex-schose/qubes-mcp v1.2.0, commit `9bf3b7df5118df678fe6c02333120580f17542f5`, still `main` on 14 Dec 2026 (re-checked 14:17 UTC with `git ls-remote`).

Test behind every quoted line: bare-metal Qubes OS 4.3.2, KSM off, `qubes-core-dom0` 4.3.53-1, `qubes-core-qrexec-dom0` 4.3.15-1, `qubes-desktop-linux-common` 4.3.1-1, `qubes-notification-daemon` 1.1.2-1. Arms: before (1.2.0 as released), after (a prototype change), reverted (1.2.0 again). Traces: `02-before-v1.2.0.txt`, `03-after-initial-patch.txt`, `04-after-complete-oracle-fix.txt`, `05-reverted-v1.2.0.txt` in the proof folder. The cross-family review (VERDICTS.md) set kind and priority and listed the corrections applied here.

Placement: V visible, F fold, P proof page only, X dropped. Reason codes after V: S symptom, C cause, W why this fix, T verification, L limitation, R reference.

## Report 1: the hub's clone of a lead (finding 01a, sec:low; 01b is a related gap, not security)

- V[S] The hub clones a lead. The clone comes up on the lead's gateway as an ordinary managed qube without `qmcp-lead`, and the hub's `admin.vm.firewall.Set` on it succeeds; on the lead itself the same call is refused (rc=126).
- V[S] Attacker: a compromised or prompt-injected hub agent. It controls `qmcp.CloneAIManagedQube` and the firewall of every managed qube (rulebook E2, `policy/30-mcp-control.policy:582-588`).
- V[S] Boundary, in the project's words: "A lead's own firewall is the operator's too: dom0 writes it from the lead's model endpoint, and neither the hub nor the lead can write it" (`CLAUDE.md:105-107`); rulebook A8 (`policy:141-147`).
- V[S] Precondition: the hub gains reach only when it has no other qube with a writable firewall on that gateway: no birth egress there and no networked managed qube on it, or a gateway kept for leads. In the README walkthrough the hub's birth egress and the example lead share `sys-ai-net` (`README.md:583`, `:621`), so there the hub gains nothing. The test ran without birth egress (`01-install-base.txt`: "birth egress: not set").
- V[T] Shown (trace 02, F1a): `firewall.Set` on the lead rc=126; clone rc=0 with `netvm='gw-api'` and tags without `qmcp-lead`; `firewall.Set` on the clone rc=0; `qvm-firewall` lists `0 accept`.
- V[L] Not shown: no connection was made through the gateway.
- V[C] Cause: `_clone_slot()` puts a lead's clone in no slot (`services.py:151-166`), so the stamp drops the lead badges and A8 no longer matches. `svc_clone` gives the clone its source's netvm (`_birth_netvm(..., authoritative=True)`, `services.py:1224`). `_clone_network()` only judges a clone that lands in a project (`services.py:1169-1175`). `fill_copy` copies the lead's firewall (`birth.py:270`), which the hub may then replace.
- V[W] Fix direction: treat a lead's clone the way `qmcp project lead --keep-old` treats the old lead ("on its network if the project lists it, otherwise with none", `CLAUDE.md:1361`), or refuse the clone, or let it carry the lead's firewall lock. The choice is the maintainer's.
- V[T] Tested variant: a hub clone of a lead is born with no network, and a clone of an anonymous project's lead is refused (trace 03: `netvm=''`; rc=1 "an anonymous project's lead cannot be cloned"; `qmcp check: GREEN`; nine normal-use checks pass). Reverted, it reproduces (trace 05).
- V[S] Related gap, one sentence, not a security claim: in normal mode a clone of a visible anonymous project's lead loses `qmcp-anon`, so `qmcp gate` does not judge it (trace 02, F1b: after the router's upstream became clearnet the gate stopped the lead and left the clone running). The same fix closes it.
- P Why low: the design already accepts that "A compromised hub controls every managed qube, lead and worker" and can read a lead's model key (`CLAUDE.md`, Residual risks).
- X The earlier sec:mid label, the second host's run, the offline harness, the upstream suite count (1,313 passed with all five prototypes applied).

## Report 2: `menu-items` with a path (finding 02, sec:low)

- V[S] The hub or a lead sets `menu-items` (or `default-menu-items`) on a qube it operates to a value that contains a path. dom0's `qvm-appmenus --update --force` then re-tints an existing PNG outside that qube's directory, in place, in the qube's label colour.
- V[S] Attacker: a compromised hub or project-lead agent. It controls `qmcp.SetFeatureAIManaged` on the qubes it operates.
- V[S] Boundary: an AI principal changes files of the dom0 user, including the menu icons of a qube outside AI space. The code's own premise for the two allowed keys: "Each changes nothing outside the qube itself" (`services.py:45-47`).
- V[S] Precondition: every qubes-mcp 1.2.0 install on Qubes OS 4.3.2. `qubes-desktop-linux-common` 4.3.1 builds the icon path from each entry without rejecting `/` or `..` (`qubesappmenus/__init__.py:537-554` at v4.3.1).
- V[T] Shown (trace 02, F2a and F2b): the hub's `/home/user/victim.desktop` changed `/home/user/victim.png` (sha256 changed, pixel (0,255,0) to (255,0,0)); a lead's `../../vault-test/apps.icons/vault-icon.desktop` changed an outside qube's icon the same way.
- V[L] Bound: source and destination are always the same existing PNG, so the effect is a re-tint in place. No new file, no `.desktop` file, no code execution (`template_for_file` returns only an existing file, `__init__.py:105-111`; `tint(src, dst)` at `:554`).
- V[C] Cause: `svc_set_feature` accepts any string up to 4096 characters for these two keys (`services.py:596-610`, `MAX_FEATURE_VALUE` at `:51`).
- V[R] Stock Qubes lets only dom0 set `menu-items`, so the Qubes-side gap is unreachable there (QubesOS/qubes-issues#11324, closed as not planned; a check is proposed in QubesOS/qubes-desktop-linux-common#84, not in any release).
- V[W] Fix direction: in `svc_set_feature`, accept for these two keys only an empty value or space-separated `.desktop` file names without `/`.
- V[T] Tested: with that check both calls are refused (rc=1, files unchanged) and `org.xfce.terminal.desktop` is still accepted (trace 03); reverted, both overwrites return (trace 05).
- X The regular expression of the prototype, the whitespace-only case, the second host's run.

## Report 3: `qubes.GetDate` and `qubes.Notifications` as name probes (finding 04, sec:low)

- V[S] From AI space or the hub, a `qubes.GetDate` or `qubes.Notifications` call with a guessed qube name as target answers rc=0 when no such qube exists and rc=126 when one does, with no dialog either way.
- V[S] Attacker: any compromised agent in AI space (lead or worker) or the hub. It controls the target name of its own qrexec calls.
- V[S] Boundary: "a qube outside AI space answers exactly like one that does not exist" (`README.md:97-98`); a hidden project's names are answered "as about names that do not exist" (`README.md:40`). The design lists the name channels it accepts (`CLAUDE.md:48-54`); each costs a dialog or an operator's accept, or stays inside the reserved prefix. CHANGELOG 0.9.9 calls a free existence probe "a security boundary, not tidiness" (`CHANGELOG.md:3190`).
- V[S] Precondition: default install. Only names the agent can guess; a hidden project's label is eight random characters (`CLAUDE.md:2241-2242`).
- V[L] A hit lands on a deny without `notify=no`, so Qubes shows its "Denied" notice by default; this follows from the rulebook and was not captured in the logs. dom0's journal logs every call. A miss is silent.
- V[C] Cause: qrexec turns a missing target into `@default`. The hub's `qubes.GetDate` is allowed only for `@default` and `@adminvm` (G, `policy:621-623`), so every existing qube falls to the catch-all (H, `policy:648-649`). `qubes.Notifications` is allowed only for `@default` (D2 `policy:387-388`, G `:622`), which copies Qubes 4.3's own rule (`qubes-core-admin` `qubes-rpc-policy/90-default.policy:68`). A lead's or worker's `qubes.GetDate` reaches Qubes' allow for any target (`90-default.policy:35`) unless a qubes-mcp deny for the hub, a lead, a guarded, hidden, held or stopped qube matches first.
- V[T] Shown (trace 02, F4a-c), as a table: lead `GetDate`: missing 0, outside 0, hub/guarded/hidden 126. Hub `GetDate`: missing 0, every existing qube 126. `Notifications` from hub, lead and a Whonix worker: missing 0, every existing qube 126.
- V[W] Fix direction: answer alike for every target. One shape: allow both services from `@tag:ai-managed` and from `mcp-control` to `@anyvm` with `target=dom0` (the form Qubes' own `qubes.GetDate` rule has), after A0's source denies and A1 and before the target denies, with the `@tag:anon-vm` deny for `qubes.GetDate` first.
- V[T] Tested: with that shape every target returns rc=0 for both services from the hub, a lead and a Whonix worker, Whonix `GetDate` stays refused, `qmcp check: GREEN` (trace 04); reverted, the probes return (trace 05).
- V[L] Not ready as a PR: four assertions in `tests/test_policy.py` (around line 474) expect a deny for `qubes.Notifications` to a named qube and would change with it.
- X "zero audit log entries" (wrong: dom0's journal logs each call), the finder's partial prototype (trace 03 shows it left the hub's `GetDate` and all `Notifications` probes open), the 4-byte handshake detail (fold only).
