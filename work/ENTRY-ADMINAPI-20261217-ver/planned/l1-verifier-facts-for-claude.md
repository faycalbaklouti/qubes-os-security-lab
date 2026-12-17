# Internal Verifier Handoff for Claude Writer: L1 (`limited-gui-admin-local-rwx`)

**INTERNAL ONLY — DO NOT POST VERBATIM.** Written by `ai-gateway/gemini/gemini-4-neon` (`ENTRY-ADMINAPI-20261217-ver`). Per the 14 Dec rule ("Gemini never writes what we submit"), a Claude writer (`anthropic/claude-fable-5-1` or `anthropic/claude-opus-5-5`) must author the final `QubesOS/qubes-issues` Bug report body (using the official 6-heading Bug report template via GraphQL `createIssue`), the user-facing proof `README.md`, and run `qubes-submission-council` and `style-check`.

## Recommended upstream action

- **Target:** `QubesOS/qubes-issues` (`new-issue`, official `Bug report (Markdown template)`, `P: default`, type `Bug`).
- **Tag:** `[sec:low]`.
- **Suggested title (for Claude writer to polish and style-check):** `Limited GUI domain keeps admin-local-rwx and can assign dom0 PCI devices [sec:low]` (no `component:` prefix on `QubesOS/qubes-issues` per 14 Dec rule).
- **Do NOT open a PR yet:**
  1. Moving the GUI domain from `include/admin-local-rwx` to `include/admin-local-ro` blocks PCI assignment and `property.Set`, but also blocks `admin.vm.Shutdown`/`Start`/`Pause`/`Unpause`/`Kill` (demonstrated in Part 3 of `logs/l1-perf3bm.log`). Whether a limited GUI domain should get `admin-local-ro` alone, `admin-local-ro` plus specific lifecycle calls, or a new `admin-local-permissions` pillar key is a maintainer design decision (rule 7e: raise design questions rather than guessing).
  2. Our PR `QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102` (`Remove stale global permissions of interface qubes [sec:low]`, fixing `#11416`) is already open on the exact same macro (`qvm/template-gui.jinja:63-83`) awaiting maintainer review.

## Verified facts (all checked against live code and bare metal)

### 1. Security grounds (must appear in the opening lines of `### Brief summary`)
- **Attacker:** code running in a compromised opt-in GUI domain (`sys-gui`, `sys-gui-gpu`, or `sys-gui-vnc`) that the user set up in a limited mode by removing `admin-global-permissions` (the limited setup `@marmarek` described on `#11323`) or setting `admin-global-permissions: 'ro'` (offered in `gui-domain.rst`). Attacker controls qrexec calls from the GUI domain to `dom0`.
- **Boundary:** `dom0`'s own PCI hardware and the configuration/volumes of displayed qubes and the GUI domain itself. On `QubesOS/qubes-issues#11323` (`2026-12-02`), `@marmarek` wrote: *"Assigning devices is inherently privileged operation. When setting up limited Interface qube, such operations should not be granted ... if you want limited sys-gui, then you can disable `admin-global-permissions` and then sys-gui should get only permissions necessary to use the system (but not modify its configuration, including devices)."*
- **Precondition:** opt-in GUI domain configured with the shipped Salt formula `qubes-mgmt-salt-dom0-virtual-machines` (`4.3.19-1.fc41`, `release4.3` `823040c351e1`; same on `main` `e0836d5424d9`) with `admin-global-permissions` removed/disabled or set to `'ro'`. Systems without a GUI domain and default `rwx` GUI domains (full control by design) are unaffected. Distinct from `#11416` / `PR #102`: reproduces on a fresh setup that never had `'rwx'`, and remains unfixed with `PR #102` applied.
- **What was demonstrated:** on bare-metal Qubes OS 4.3.2 (KSM off, stock packages), a GUI qube holding the exact policy written by `gui_common()` with `admin-global-permissions` unset (and separately with `'ro'`):
  - listed `dom0`'s PCI device `00_14.2` (`admin.vm.device.pci.Available+00_14.2` -> `dom0`, `rc=0`),
  - assigned `dom0`'s PCI device `00_14.2` with `mode='required'` and options `permissive=True`, `no-strict-reset=True` to a displayed qube (`rc=0`, written to `qubes.xml`),
  - assigned `dom0`'s PCI device `00_14.2` directly to **itself** (`rc=0`, written to `qubes.xml`, needing no displayed qube),
  - changed a displayed qube's `virt_mode` to `hvm`, `maxmem` to `0`, and `label` to `green` (`rc=0` each),
  - while global calls (`admin.vm.Create.AppVM`, and in unset mode `admin.property.Get`) and out-of-scope targets (`default-dvm`) were refused (`rc=126`).
- **What was NOT demonstrated (state honestly):** starting the target qube with the assigned PCI device (actual PCI passthrough), hot-attaching via `admin.vm.device.pci.Attach` (policy evaluation confirmed `AllowResolution target=dom0` without running hot-attach), and logging into a full `sys-gui` desktop session.

### 2. Root cause & owning layer
- **Owner:** `QubesOS/qubes-mgmt-salt-dom0-virtual-machines`, `qvm/template-gui.jinja:55-61` on `main` (`e0836d5424d9`; lines `53-59` on `release4.3` `823040c351e1`):
  ```jinja
  {{ vmname }}-admin-local-rwx:
    file.append:
      - name: /etc/qubes/policy.d/include/admin-local-rwx
      - text: |
          {{ vmname }} @tag:guivm-{{ vmname }} allow target=dom0
          {{ vmname }} {{ vmname }} allow target=dom0
  ```
- Shipped `/etc/qubes/policy.d/90-admin-default.policy` routes `admin.vm.device.{pci,block,usb,mic}.{Assign,Attach,Set.assignment,Unassign,Detach}`, `admin.vm.property.Set`/`Reset`, `admin.vm.volume.Import*`, `admin.vm.Console`, `admin.vm.firewall.Set`, `admin.vm.feature.Set`, `admin.vm.tag.Set`, and lifecycle calls (`Start`/`Shutdown`/`Kill`/etc.) to `include/admin-local-rwx`.
- `admin.vm.device.<class>.{Assign,Attach}` (`qubes-core-admin`, `qubes/api/admin.py:2050,2146` on `main`, `:1562,1653` on `release4.3`) checks qrexec policy only on `dest` (frontend), not `backend_domain` (intended per `#11323`).
- `50-gui-{{ vmname }}.policy` (`template-gui.jinja:48`) unconditionally grants `admin.vm.device.pci.Available * {{ vmname }} dom0 allow`, and line 45 explicitly grants `admin.vm.feature.Set +keyboard-layout {{ vmname }} {{ vmname }} allow target=dom0` (added in commit `10c82f59` by `@marmarek`, redundant while `admin-local-rwx` includes `{{ vmname }} {{ vmname }}`).
- **Control test (Part 3):** moving the two lines from `admin-local-rwx` to `admin-local-ro` blocked `Assign` (`rc=126`), `property.Set` (`rc=126`), and `admin.vm.Shutdown` (`rc=126`), while keeping `property.Get` and `CurrentState` (`rc=0`).
- **Nuance on `'ro'` vs unset:** `qubes-doc/user/advanced-topics/gui-domain.rst:9` describes `'ro'` as adjusting *global* admin permissions (`admin-global-permissions`), so the clearest direct contradiction with maintainer intent is disabling `admin-global-permissions` (`#11323`), while `'ro'` also still lets the GUI domain assign `dom0`'s own PCI hardware via `admin-local-rwx`. Mention both accurately without overclaiming what `gui-domain.rst` promises.

### 3. Environments & exact versions tested
- **Finder run (`ENTRY-ADMINAPI-20261217/logs/l1-perf2bm/l1-check.log`):** bare-metal Qubes OS 4.3.2, Xen 4.19.6, KSM off, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`.
- **Independent verifier run (`ENTRY-ADMINAPI-20261217-ver/logs/l1-perf3bm.log`):** second bare-metal Qubes OS 4.3.2 host, Xen 4.19.6, KSM off, same stock package versions (`template-gui.jinja` sha256 `67dcc75207e9a3e7d6a8e5124f603c48493205752b104dc98fbc5bf109da6080`).

### 4. Scrubbing checklist before publishing proof & issue text
- Replace throwaway lab qube names (`e2e-admver-gui`, `e2e-admver-work`, `e2e-entryadm-gui`, `e2e-entryadm-work`) with plain role names (e.g. `gui-limited`, `work`) in published excerpts, and note the name mapping in the proof `README.md` (per `PROOF-RULES.md` §3).
- Do not include lab hostnames (`perf2bm`, `perf3bm`, `aws`, `aws2`), IPs, or internal lane/finding IDs (`L1`, `ENTRY-ADMINAPI-20261217`) in the public issue body or proof `README.md`.
- Include the one-sentence AI disclosure with models on the issue, and the per-step model table on the proof page:
  - Finding & first live run: Claude Opus 5.5 (`anthropic/claude-opus-5-5`).
  - Independent verification & second bare-metal run: Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`).
  - Public issue text & proof README: Claude writer model (to be filled in).
  - Council review: reviewing model of another family (to be filled in).
