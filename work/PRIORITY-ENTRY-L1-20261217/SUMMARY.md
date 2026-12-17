# PRIORITY-ENTRY-L1-20261217: Independent Priority and Routing Judgment for `ENTRY-ADMINAPI-20261217` L1

**Verdict:** `kind=sec:low`, `route=a` (new `QubesOS/qubes-issues` issue naming `#11416`, `#102`, and `#11323`, asking maintainers which local permission set the limited mode should grant; no PR yet), `template=bug` (`"Bug report (Markdown template)"`).

**Scope compliance:** No code was edited, no upstream issue, PR, comment, or mail was submitted, and no tracker or `JUDGE-QUEUE` file was modified.

---

## 1. Security Grounds (Qubes OS Threat Model & Rule 7b)

Directly verified against `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` (`qvm/template-gui.jinja:55-61` on `main` `e0836d5424d9`, `:53-59` on `release4.3` `823040c351e1`, and `pillar/qvm/sys-gui{,-gpu,-vnc}.sls`), `QubesOS/qubes-core-admin` (`qubes/api/admin.py`, `qubes-rpc-policy/90-admin-default.policy.header`, `qubes-rpc-policy/generate-admin-policy`), `QubesOS/qubes-doc` (`user/advanced-topics/gui-domain.rst:9`), `QubesOS/qubes-issues#11323`, `QubesOS/qubes-issues#11416`, `QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102`, and both independent bare-metal runs (`ENTRY-ADMINAPI-20261217` on Claude Opus 5.5 and `ENTRY-ADMINAPI-20261217-ver` on Gemini 4 Neon, `logs/l1-perf3bm.log`).

1. **Attacker and what they control:** Code running inside a compromised opt-in GUI domain (`sys-gui`, `sys-gui-gpu`, or `sys-gui-vnc`), for example via a GUI daemon, Xorg, GPU driver, or VNC server flaw reachable from displayed qubes (or remote VNC clients in `sys-gui-vnc`). The attacker controls qrexec Admin API calls sent from the GUI domain to `dom0`.
2. **Boundary crossed:** Limited GUI domain -> **`dom0`'s own PCI hardware** (and arbitrary device assignment/attachment from `dom0` or non-displayed backend qubes onto displayed qubes or onto the GUI domain itself), plus persistent configuration, storage-import, console, tag, feature, and firewall modification of displayed qubes and the GUI domain itself.
   - `qvm/template-gui.jinja:55-61` unconditionally appends `<vmname> @tag:guivm-<vmname> allow target=dom0` and `<vmname> <vmname> allow target=dom0` to `/etc/qubes/policy.d/include/admin-local-rwx` in every pillar configuration.
   - `generate-admin-policy` and `90-admin-default.policy.header` route all 32 local write/execute methods in `QubesAdminAPI` (plus `admin.vm.Console`, `admin.vm.volume.Import`, `admin.vm.volume.ImportWithSize`, and `admin.vm.device.{mic,usb}.{Assign,Attach,Detach,Set.assignment,Unassign}`) to `include/admin-local-rwx`.
   - Because `admin.vm.device.<class>.{Assign,Attach}` enforces qrexec policy only on the frontend (`dest`), never on `backend_domain` (intended behavior per `#11323`), `admin-local-rwx` lets a limited GUI domain assign `dom0`-owned PCI devices to displayed qubes or directly to itself, and `50-gui-{{ vmname }}.policy` (`qvm/template-gui.jinja:48`) unconditionally grants `admin.vm.device.pci.Available * {{ vmname }} dom0 allow` to enumerate them.
   - **Is the boundary real under the Qubes threat model for this opt-in setup? Yes.** On `QubesOS/qubes-issues#11323` (`2026-12-02`), `@marmarek` explicitly stated the limited-mode boundary: *"Assigning devices is inherently privileged operation. When setting up limited Interface qube, such operations should not be granted (at least not without extra filtering - for example by allowing just specific devices). ... But, if you want limited sys-gui, then you can disable `admin-global-permissions` and then sys-gui should get only permissions necessary to use the system (but not modify its configuration, including devices). Something in between requires manual configuration not covered by salt formula we provide."* The *"Something in between"* caveat refers to intermediate policies such as allowing specific devices, not to the `admin-global-permissions`-disabled mode itself. Git history reinforces that this over-grant is unintended: in commit `10c82f59893a` (`2020-06-12`), `@marmarek` added `admin.vm.feature.Set +keyboard-layout {{ vmname }} {{ vmname }} allow target=dom0` to `50-gui-{{ vmname }}.policy` (`qvm/template-gui.jinja:45`), which is completely redundant while `{{ vmname }} {{ vmname }}` sits unconditionally in `include/admin-local-rwx`.
   - **Accurate nuance on `'ro'` vs unset:** `qubes-doc/user/advanced-topics/gui-domain.rst:9` describes changing `admin-global-permissions` from `'rwx'` to `'ro'` as adjusting *global* admin permissions; it does not explicitly promise to remove local write rights over displayed qubes. Disabling/removing `admin-global-permissions` (`#11323`) directly contradicts `@marmarek`'s stated boundary, and in **both** modes (`unset` and `'ro'`), `admin-local-rwx` still crosses into `dom0`'s PCI hardware because `backend_domain` is unchecked. The issue should state this distinction accurately without overclaiming what `gui-domain.rst` promises.
3. **Precondition:** The user must (a) opt into the experimental GUI domain Salt formula (`qvm.sys-gui`, `qvm.sys-gui-gpu`, or `qvm.sys-gui-vnc`) shipped in `qubes-mgmt-salt-dom0-virtual-machines` (`4.3.19-1.fc41`, `release4.3` `823040c351e1`; identical on `main` `e0836d5424d9`), (b) customize pillar data to remove `admin-global-permissions` (per `#11323`) or set it to `'ro'` (per `gui-domain.rst`), and (c) suffer a compromise inside the networkless GUI domain. Default Qubes OS installs (`dom0` GUI) and default `sys-gui*` installs (`admin-global-permissions: 'rwx'`, dom0-equivalent by design) are unaffected. Unlike `#11416`/`PR #102` (which require an `rwx` -> `ro`/unset transition), L1 triggers on a **fresh** limited setup that never had `'rwx'` and remains unfixed with `PR #102` applied.
4. **What was demonstrated live (and honest limits):**
   - Independently reproduced on two bare-metal Qubes OS 4.3.2 hosts (`perf2bm` in `ENTRY-ADMINAPI-20261217`; `perf3bm`, `boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd`, Xen 4.19.6, `KSM_run=0`, stock packages `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41`, `template-gui.jinja` sha256 `67dcc75207...` in `ENTRY-ADMINAPI-20261217-ver`, `logs/l1-perf3bm.log`):
     - **Fresh unset mode (Part 1):** `gui_common()` wrote 0 lines to `admin-global-{rwx,ro}` and 2 lines to `include/admin-local-rwx`. Controls refused (`admin.vm.Create.AppVM`, `admin.property.Get+default_kernel`, and `default-dvm` `admin.vm.device.pci.Assigned`, all `rc=126`). From the GUI qube: `admin.vm.device.pci.Available+00_14.2` listed `dom0`'s PCI device (`rc=0`); `admin.vm.device.pci.Assign+dom0+00_14.2` with `mode='required'`, `permissive=True`, `no-strict-reset=True` targeting a displayed qube succeeded (`0\0`, `rc=0`, persisted in `/var/lib/qubes/qubes.xml`); `admin.vm.device.pci.Assign+dom0+00_14.2` targeting **the GUI qube itself** also succeeded (`0\0`, `rc=0`, persisted in `/var/lib/qubes/qubes.xml`, needing no displayed qube); `admin.vm.property.Set` set `virt_mode=hvm`, `maxmem=0`, and `label=green` on the displayed qube (`rc=0`). Live policy evaluation (`qrexec.policy.parser`) returned `AllowResolution target=dom0` for `admin.vm.device.pci.Attach+dom0+00_14.2`, `admin.vm.Console+`, and `admin.vm.volume.Import+private` against both the displayed qube and the GUI qube itself (and `DENY` for `default-dvm`).
     - **Fresh `'ro'` mode, never `'rwx'` (Part 2, matching post-PR-#102 state):** global write `Create.AppVM` refused (`rc=126`), global read `property.Get+default_kernel` succeeded (`rc=0`), and `admin.vm.device.pci.Assign+dom0+00_14.2` still succeeded (`rc=0`).
     - **Control moving lines to `admin-local-ro` (Part 3):** `Assign`, `property.Set+label`, and `admin.vm.Shutdown` were refused (`rc=126`), while `property.Get+label` and `CurrentState` kept succeeding (`rc=0`).
   - **Not demonstrated (on purpose):** starting the target qube with the assigned PCI device (actual PCI passthrough/DMA), live PCI hot-attach via `admin.vm.device.pci.Attach`, and logging into a full graphical `sys-gui` desktop session.

---

## 2. Kind and Priority: `[sec:low]`

- **Why `sec` (not `bug:low`):** Under `~/.omo/agent/AGENTS.md` rule 7b (*"Kind follows demonstrated impact, not support status"*), `sec` vs `bug` is decided strictly from the four grounds under Qubes's threat model; rarity and opt-in status lower priority, never kind. All four grounds are verified live on bare metal, the crossed boundary (`dom0` PCI hardware and configuration of a limited GUI domain) matches `@marmarek`'s explicit limited-mode statement on `#11323`, and sibling findings on the exact same limited-GUI-domain boundary (`QubesOS/qubes-issues#11416`, `QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102`, and `QubesOS/qubes-core-admin#1032`) are all classified `sec`.
- **Why `low` (not `sec:mid`):**
  1. **Rare, double opt-in precondition:** GUI domains (`sys-gui*`) are experimental and explicitly marked for advanced users (`gui-domain.rst`), absent from all default installs. Even among GUI-domain users, the shipped pillars default to `admin-global-permissions: 'rwx'` (full control by design); only administrators who additionally edit pillar data to unset `admin-global-permissions` or set it to `'ro'` are affected.
  2. **Requires prior GUI-domain compromise:** The attacker must first compromise a networkless GUI domain (`netvm=""`).
  3. **Partial live chain & audit consistency:** Actual PCI passthrough / dom0 escape was intentionally not executed (only persistent assignment + `virt_mode=hvm`/`maxmem=0` + policy `AllowResolution` for `Attach`). Rating this `[sec:low]` matches skeptical triage under rule 7 and aligns with `#11416`, `#102`, and `#1032` (which was explicitly downgraded from `sec:mid` to `sec:low` on the same limited-GUI-domain rarity rationale).

---

## 3. Routing Decision: Route `(a)`

**Recommendation:** **Route `(a)`** — open a **new `QubesOS/qubes-issues` issue** that explicitly names `#11416`, `QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102`, and `#11323`, presents the live-verified `admin-local-rwx` behavior and Part 3 trade-off (`admin-local-ro` also blocks `Shutdown`/`Start`), provides a safe manual workaround, and asks the maintainers which permission set the limited mode should grant (offering to follow up with a PR once they choose). Do **not** open a PR yet, do **not** widen `#11416`, and do **not** revise `#102`.

### Comparison of the four routes

| Route | Assessment | Why chosen / rejected |
|---|---|---|
| **(a) New issue naming `#11416` and `#102`, asking maintainers for the intended limited-mode permission set** | **Recommended** | Honors one-problem-per-issue, preserves merge-ready `PR #102`, obeys rule 7e (*"raise design questions with the maintainer instead of guessing"*), and avoids piling a speculative third unreviewed PR onto `qubes-mgmt-salt-dom0-virtual-machines`. |
| **(b) Comment on open `#11416` widening it** | Reject | Breaks one-problem-per-issue AND creates a GitHub auto-close hazard: `PR #102` carries `Fixes QubesOS/qubes-issues#11416`, so merging `#102` would silently close `#11416` while L1 remains unfixed on fresh limited setups. |
| **(c) Revision of open `PR #102`** | Reject | `PR #102` is a clean, uncontroversial 15-line stale-line cleanup (`qvm/template-gui.jinja:63-83`, 15/15 passing checks, 0 comments). Folding a policy redesign of `lines 55-61` into `#102` forces guessing the permission set, stalls an easy backportable fix, and mixes two distinct bugs (stale-line cleanup on transition vs unconditional local `rwx` on fresh setup). |
| **(d) New issue + fix PR with a proposed permission set** | Reject | Violates rule 7e (*"raise design questions with the maintainer instead of guessing"* and *"Less PRs, but more quality"*) and would put a **third** unreviewed PR from us on `qubes-mgmt-salt-dom0-virtual-machines` (`#101`, `#102`, plus a new PR touching lines immediately adjacent to `#102` in the same 85-line file). |

### Why the design question genuinely blocks writing a non-speculative PR (weighing rules 7d, 7e, 7g)

Rule 7g notes that an issue we open *normally* comes with its PR (`ben` on `qubes-devel`), and rule 7d notes a PR can sometimes explain an issue better than prose. Here, however, rule 7e (*"raise design questions with the maintainer instead of guessing"*) outweighs opening a speculative PR because Part 3 of `l1-perf3bm.log` and `qubes/api/admin.py` prove there is no single obvious minimal fix:

1. **Lifecycle vs configuration split inside `admin-local-rwx`:** Moving the GUI domain from `include/admin-local-rwx` to `include/admin-local-ro` blocks `admin.vm.device.pci.Assign` and `admin.vm.property.Set`, **but also blocks `admin.vm.Shutdown`, `admin.vm.Start`, `admin.vm.Kill`, `admin.vm.Pause`, `admin.vm.Unpause`, `admin.vm.Suspend`, and `admin.vm.Resume`**, all of which sit in `admin-local-rwx` and are used by desktop tools (e.g., the Qubes Domains tray widget).
2. **Multiple plausible maintainer designs:** Maintainers could prefer any of:
   - granting `admin-local-ro` plus a curated list of lifecycle services (`Start`/`Shutdown`/`Kill`/`Pause`/`Unpause`) in `50-gui-{{ vmname }}.policy` when `admin-global-permissions` is unset (or not `'rwx'`), while keeping `admin-local-rwx` only for `'rwx'`;
   - relying solely on `50-gui-{{ vmname }}.policy` (plus `qubes.StartApp`) with no `admin-local-*` include at all in limited mode (and removing `admin.vm.device.pci.Available` on `dom0` from line 48);
   - introducing an explicit `admin-local-permissions` pillar key (and deciding what `'ro'` vs unset `admin-global-permissions` implies for local writes);
   - splitting device/config admin services from VM lifecycle services in `qubes-core-admin`'s policy includes.
3. **Overlap with open `PR #102`:** `PR #102` already edits `qvm/template-gui.jinja:60-83` (adjacent to lines `55-61`) and awaits review. Opening a second PR on the same macro with a guessed permission set risks merge conflicts and churn. An issue-first report (matching our `EXP-U25` `#11413` and `EXP-U70-F01` routing) lets maintainers pick the exact policy contract in one reply, after which we can submit a clean PR (either after `#102` lands or combined as they request).

---

## 4. Template Decision: `"Bug report (Markdown template)"` (`template=bug`)

**Recommendation:** Use **`"Bug report (Markdown template)"`** (`issueTypeId: "IT_kwDOAJvXVc4AEsbi"`, GraphQL `createIssue`), keeping the `[sec:low]` title suffix.

- Follows the orchestrator decision on `EXP-U70-F01` (`EXP-U70-F01-ISSUE-WRITER-20261217/ORCHESTRATOR-DECISIONS.md`, `2026-12-17T18:16Z`): use `"Bug report (Markdown template)"` for `[sec:low]` because both the title-suffix rule (`AGENTS.md` rule 7b, `docs/title-suffix.md`) and `/srv/qubes-lab/tracker/ops/tools/post_apply.py:48-53` (`qubes_issues_template()`) select `"Minor bug report (Markdown template)"` strictly for `(tag_kind, priority) == ("bug", "low")`, and `post_apply.py` rejects a mismatched template.
- Matches our sibling issue `QubesOS/qubes-issues#11416` (`[sec:low]`, created with `"Bug report (Markdown template)"`, labeled `P: default`).
- There is no reason to diverge from the U70 decision here.

---

## 5. Handoff Notes for the Downstream Claude Writer Lane

1. **Writer & council gates:** Per the 14–16 Dec rules, a Claude writer (`anthropic/claude-fable-5-1` or `anthropic/claude-opus-5-5`, never Gemini) must write the `QubesOS/qubes-issues` issue body and the user-facing proof `README.md` (staging logs already sit in `ENTRY-ADMINAPI-20261217-ver/proof-for-publish/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__limited-gui-admin-local-rwx/`), run `qubes-submission-council` (with a non-Claude critic), and pass `style-check --kind issue --repo QubesOS/qubes-issues --sec`.
2. **Framing guardrails:**
   - Lead `### Brief summary` with the four security grounds in plain prose, citing `#11323` for `@marmarek`'s limited-mode statement and accurately distinguishing `admin-global-permissions` unset (`#11323`) from `'ro'` (`gui-domain.rst:9`, which speaks of global permissions, though `admin-local-rwx` still crosses into `dom0` PCI hardware in both modes).
   - Explicitly note `#11416` and `QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102` (explaining this reproduces on a fresh limited setup and remains unfixed with `#102` applied, so `#102` can stay focused on stale global lines) and ask which local permission set limited mode should grant given the Part 3 `Shutdown`/`Start` trade-off.
   - Do **not** mention `@ben-grande` (rule 7d check on `git log -n 20 --format=%an -- qvm/template-gui.jinja`: 8 Marek Marczykowski-Górecki, 2 Frédéric Pierret, 1 Demi Marie Obenour, 1 Artur Puzio, 0 `ben-grande`; topic is not disposables or deferred templates).
   - Scrub throwaway qube names (`e2e-admver-gui`/`work`, `e2e-entryadm-gui`/`work`), lab hostnames (`perf2bm`/`perf3bm`), and internal lane/finding IDs (`L1`, `ENTRY-ADMINAPI-20261217`) from the public issue and proof `README.md`, and state the untested scope honestly (no target-qube start/actual PCI passthrough, no live `Attach`, no full graphical `sys-gui` login).

---

## Models Used and Hosts

| Step | Model |
|---|---|
| Evidence review (`ENTRY-ADMINAPI-20261217` `FINDINGS.md`, `ENTRY-ADMINAPI-20261217-ver` `SUMMARY.md`, `l1-verifier-facts-for-claude.md`, `l1-perf3bm.log`, `duplicate-check.log`, `qvm/template-gui.jinja` & git log, `qubes-core-admin` policy/API classifiers, `gui-domain.rst`, `#11323`, `#11416`, `#102`, `RETRACTED-19`, `EXP-U23-ver-04`, `EXP-U51-01-FABLE/PLAN.md`, `PRIORITY-EXP-U70-F01-20261217`, `EXP-U70-F01-ISSUE-WRITER-20261217/ORCHESTRATOR-DECISIONS.md`, `post_apply.py`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`, non-Claude family, 0 refusals/fallbacks) |
| Priority, kind, routing, and template judgment (`SUMMARY.md`, `STATUS`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`, non-Claude family, 0 refusals/fallbacks) |

| Host | Role | `boot_id` |
|---|---|---|
| `aws2` (`qubes-lab-aws2`) | lane host | `e8ad5338-df7d-4ce8-b79d-67546ebeb636` |
| `aws` (`<cloud-host>`) | read-only evidence & git inspection; canonical output dir `/srv/qubes-lab/runs/completion-20261212/PRIORITY-ENTRY-L1-20261217/` | `01ef7bf1-d7c3-428f-b267-d98f2b13ad88` |
