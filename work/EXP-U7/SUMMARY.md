# EXP-U7: cross-component chains, the shipped policy and RPC matrix, and R4.3 features

Two low-severity bugs were confirmed live on bare-metal Qubes OS 4.3.2, both in `qubes-core-admin`, both with a fix tested before and after. No chain that crosses a qube boundary for confidentiality or integrity was found in the shipped policy, the dom0 and template service handlers, the preloaded-disposable life cycle, or the Salt management path. Nothing was posted.

## Findings

| # | Severity | Component | What breaks | Boundary | Default or opt-in | Evidence | PoC result | Fix |
|---|---|---|---|---|---|---|---|---|
| 01 | LOW (availability) | `qubes-core-admin` 4.3.53, `qubes.FeaturesRequest` | Any qube can stall `qubesd` for as long as it likes by sending many `/features-request/` entries; the entries are also stored as features of that qube | qube to dom0 `qubesd`, availability only | default | live bare metal, before and after | 20,000 entries: `qubesd` blocked 7.4 s. 60,000: 24.6 s, and another qube's qrexec call took 24,150 ms instead of 22 ms. With the fix: refused in 0.34 s, other qube unaffected | cap of 1024 entries, 1 line plus a constant; unit tests fail before, pass after on `main` and `release4.3` |
| 02 | LOW (reliability, leftover of #11372) | `qubes-core-admin` 4.3.53, preloaded disposables | A waiting preloaded disposable keeps the template's old features and old `default_dispvm` after they are changed | none an attacker can cross; a dom0 setting takes effect one disposable late | preloading is on by default on larger machines; needs a later settings change | live bare metal, before and after, plus regression | disposable handed out 47 s after the change still had `default_dispvm=e2e-u7-dvm2` and the removed service. With the fix: fresh disposable with the new settings; unchanged template still uses the preload | compare features and `default_dispvm` in `is_preload_outdated()`, refresh on feature change; unit test fails before, passes after |

Details: `finding-01/report.md`, `finding-02/report.md`. Machine-readable: `findings.json`.

Suggested handling. 01: one small PR on `QubesOS/qubes-core-admin`, `[bug:low]`. 02: no new issue or PR; offer it as a follow-up in the existing #11372 / `qubes-core-admin#1015` thread, and let the maintainer choose between the strict feature comparison in the patch and a narrower one (the report explains the risk).

## What was audited and held up

Full list with file and line references: `covered-clean.md`.

- The whole shipped policy was evaluated with the real policy engine on the lab dom0 (Whonix 18, `sys-net`, `sys-firewall`, `sys-usb` present): 176 services, 41 sources, 47 targets, 331,936 combinations. 2003 are allowed and every one of them was traced to its handler. No non-dom0 source is allowed any `admin.*` or `policy.*` call. No allow result ends in a hidden (internal) qube. Whonix workstations can only reach Whonix disposables. Data: `policy-matrix/matrix-lab.json`.
- dom0 handlers for everything a qube may call without a prompt (`qubes.FeaturesRequest`, `NotifyTools`, `NotifyUpdates`, `ReceiveUpdates`, `SyncAppMenus`, `GetRandomizedTime`) were read line by line. Apart from finding 01 they validate their input and only let a qube change its own records.
- All 50 template-side services of `qubes-core-agent-4.3.48` (Fedora 44 template) and their `rpc-config` files were read; the ones that `eval` input are reachable only from dom0, or from the restore disposable that dom0 tags for a paranoid-mode restore.
- Preloaded disposables: creation, hiding, pause, hand-over, deferred network change, suspend and restart clean-up. No way was found for one qube to influence or reach the disposable another qube will get.
- Salt management (`qubesctl`, `disp-mgmt-*`): pillars are rendered in dom0 and only the target's own rendered pillar is sent; output coming back is reduced to printable ASCII; the temporary policy lines are removed in a `finally` block.
- GUI and audio domains: the shipped pillars give all three GUI domains global `rwx`, which maintainers have said is full control by design (#11323), so no claim is made there. No policy-editing service is granted to them. `sys-audio` gets read-only calls on its own qubes.

## Limits

- `debian-13-xfce` and `whonix-18` template file systems were not opened; the Fedora template and the lab's Whonix policy and tags were used.
- Handlers that earlier lanes already covered (`qubes.GetDate`, `WindowIconUpdater`, `Notifications`, file copy and converters, the policy parser itself) were not re-audited, only placed in the matrix.
- The fixes were tested by swapping three Python files of the installed 4.3.53 package on perf3bm inside the host lock and restoring them (sha256 back to stock). No RPM was built. `main` was unit-tested only.
- Neither fix was reviewed by a second model. Both findings still need the adversarial review and the maintainer-view review before anything is sent.

## Host state after the run

perf3bm: all `e2e-u7-*` qubes removed, `qubes.xml` back to 25 KB, the three swapped files and their `.pyc` identical to stock, `qubesd` active, no suspended device-mapper devices. `SWAP.log` has the start, end and a note. `rpm -V qubes-core-dom0` still lists `qubesvm` and `net` `.pyc` files; those lines were there before this lane's swap (another lane's work). Lab dom0: read-only, one script and its output under `/root/completion-20261212/EXP-U7/`.

## Files

```
SUMMARY.md  findings.json  covered-clean.md
finding-01/report.md  finding-01/poc/  finding-01/poc/traces/  finding-01/patch/
finding-02/report.md  finding-02/poc/  finding-02/poc/traces/  finding-02/patch/
policy-matrix/policy_matrix.py  policy-matrix/matrix-lab.json
shipped/perf3bm-dom0/  shipped/fedora-44-xfce/      copies of the installed files that were read
work/                                               build and test scripts, unit-test logs (the git worktrees were removed)
```
