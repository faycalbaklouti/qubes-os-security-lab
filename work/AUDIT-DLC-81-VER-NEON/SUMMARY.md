# Summary — `AUDIT-DLC-81-VER-NEON`

Independent cross-family verification (Gemini 4 Neon verifying GPT 6.3 Astra) of the five Astra-only findings (`B2`, `N3`, `N10`, `N11`, `N12`) on `QubesOS/qubes-desktop-linux-common#81` head `496945d1ce` (base `992d022cd3`) from `R/AUDIT-DLC-81-VER-ASTRA/VERDICT.md`.

## Result

**5 confirmed, 0 refuted, 0 narrowed.**

| Item | Tag | Verdict | Key Verification Evidence |
|---|---|---|---|
| `B2` | `[bug:mid]` | CONFIRMED | Real `qubes.app.Qubes` (`qubes-core-admin` `f4313e56`) has zero `local_name` occurrences. Both `templates_dirs(tpl)` and `template_icons_dirs(tpl)` pass on `992d022cd3` and raise `AttributeError: 'Qubes' object has no attribute 'local_name'` on `496945d1ce`; breaks `qubesappmenus/tests_integ.py:166-198`. |
| `N3` | `[bug:mid]` | CONFIRMED | Fault-injected `OSError` in `shutil.copyfile` during `on_domain_load` leaves empty (or partial) `apps.templates` (mode `0o755` until retry) or empty `apps.tempicons`; subsequent `on_domain_load` skips `migrate_templates`, while `source_dir(vm)` prefers the empty store and hides intact old files. |
| `N10` | `[bug:low]` | CONFIRMED | Fresh verbatim-scriptlet RPM upgrade (`992d022cd3` -> `496945d1ce`, `RPM 4.18.2`, `xdg-icon-resource 1.1.3`, system mode) leaves only `qubes.png` in `/usr/share/qubes/icons/` but all 20 PNGs (including all 19 dropped icons) in `/usr/share/icons/hicolor/48x48/apps/`; `rpm -e` leaves all 19 orphaned; a second upgrade removes them. |
| `N11` | `[bug:low]` | CONFIRMED | `--export-templates work home` and `--export-templates --all` each emit 20,480 bytes (two concatenated tar archives); both `extract_templates` and `tar -tf -` read only `apps.templates/work.desktop` (while `tar -itf -` sees both). Also confirmed `--export-templates --get-available` appends text after tar and `--export-templates dom0` emits 0 bytes (exit 0). Service wrapper passes only `"$1"`. |
| `N12` | `[bug:low]` | CONFIRMED | Both `receive.create_template` without `Icon` and default `qubes-start.desktop` (`qubes-start.desktop.template:5`) return literal `%XDGICON%` from `--get-available --file-field Icon`, contradicting `doc/tools/qvm-appmenus.rst:56`. Checked `qubes-manager/qubesmanager/appmenu_select.py:135-153`: falls back on `not path.exists(icon_path)`, so no `qubes-manager` regression. |

## Environment & Method

* **Host:** `qubes-lab-aws2` (`boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636`, `KSM=1`, `Python 3.12.3`, `RPM 4.18.2`, `xdg-icon-resource 1.1.3`).
* **Repository note:** `/srv/qubes-lab/repos/qubes-desktop-linux-common` did not exist on `aws`. Used read-only checkouts under `/srv/lanes/AUDIT-DLC-81-NEON/work/` (`qubes-desktop-linux-common` at `992d022cd39bc4523d67d62d52f2f4374b6ff0e1` / `496945d1cec977c2660b83a8d3ca480451595a98`, verified against `R/AUDIT-DLC-81-INPUTS/pr81.diff`: 35 files, 734 insertions, 45 deletions; `qubes-core-admin` at `f4313e56`; `qubes-core-admin-client` at `eef200f`; `qubes-artwork` at `d916574`; `qubes-manager` and `qubes-desktop-linux-manager` read-only).
* **Clean scratch execution:** Exported clean trees via `git archive` to `/tmp/ver-neon-work/{base,head}`, ran all Python and RPM checks there, verified the reference checkout remained untouched, and deleted `/tmp/ver-neon-work`.
* **Limitations:** Offline unit/CLI and icon-only RPM chroot tests only; no live Qubes dom0 boot, GUI desktop run, or full Fedora package upgrade. No GitHub/Matrix posts, pushes, subagents, or queue items created.

## Cross-Family Provenance & Model Record

Transcript checks confirmed genuine cross-family independence:

* `AUDIT-DLC-81-ASTRA`: 270 assistant messages, 100% `openai/gpt-6.3-astra`.
* `AUDIT-DLC-81-VER-ASTRA`: 204 assistant messages, 100% `openai/gpt-6.3-astra`.
* `AUDIT-DLC-81-VER-NEON` (this lane, session `2026-12-22T18-46-39-251Z_01a29f13-b792-726c-b5c2-d37033ca6276.jsonl`):
  * Evidence collection & source inspection: `ai-gateway/gemini/gemini-4-neon`
  * Scratch verification tests (`B2`, `N3`, `N10`, `N11`, `N12`) & cleanup: `ai-gateway/gemini/gemini-4-neon`
  * Internal verdict & summary (`VERDICT.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (no refusal fallback triggered; no submitted code or public prose written).

Written with AI assistance: `ai-gateway/gemini/gemini-4-neon` performed all code checks, scratch reproductions, and internal reporting without human verification.
