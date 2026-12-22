Hold desktop #81. A second refresh can remove Start and locally synced applications. The integration tests also pass server objects that the new directory lookup cannot handle.

This internal review counts two blockers and twelve non-blocking findings. It does not clear the security review. I did not assess Neon F1, F2 or the privileged filesystem part of F6.

## Scope and evidence

Desktop #81 is `496945d1ce` against `992d022cd3`. Client #534 is `02e525b17b`. `checks.log` records the revisions, controls and selected output. A and N refer to `../AUDIT-DLC-81-ASTRA/logs/` and `../AUDIT-DLC-81-NEON/logs/`. Bracketed names refer to sections of `checks.log`.

“Both” means both original reviews identified the same problem. “Neon + check” means Neon identified it and this Astra run checked it. “Astra only” includes this same-family rerun. I found no separate Neon confirmation for the Astra-only rows. Tags rank the functional impact here, not the priority of a public ticket.

| Key | Source |
|---|---|
| M | `qubesappmenus/__init__.py` |
| E | `qubesappmenusext/__init__.py` |
| R | `qubesappmenus/receive.py` |
| Client | Relative to `qubesadmin/` |
| Manager | Relative to `qubes_config/` |

## Findings

| ID and priority | Evidence and attribution | What breaks | Recommended change |
|---|---|---|---|
| B1 `[bug:high]` | Both: F3 / A1. E:169-177, M:96-138,678-693,787-793, R:297-317,356-357,440-443. Salt `qvm/template-gui.jinja:27`. A `base-start.log`, `ordinary.log:12-16`; N `verify_pr81_findings.log:11`; [refresh], [sync]. | An empty but successful refresh replaces both local directories. The cache root remains, so the next update skips initialization. Start disappears on the second standalone refresh. A locally synced editor disappears for both standalone and AppVM fixtures. The base keeps it. | Keep locally authored entries separate from fetched entries, or populate one authoritative source before refreshing. Preserve intentional removals from that source. |
| B2 `[bug:mid]` | Astra only: A2. M:96-107,147,159; `qubesappmenus/tests_integ.py:41-59,166-183`; core `qubes/tests/extra.py:180-187`, `qubes/tests/__init__.py:943` at `f4313e56`. A `core-base.log`, `core-head.log:15-21`; [server]. | The tests pass a server TemplateVM. Its `qubes.app.Qubes` has no `local_name`. The base returns one directory. The PR raises `AttributeError` on both core revisions. The unit fixture supplies that attribute at `qubesappmenus/tests.py:75`. | Keep server objects on the local lookup path. Test both directory helpers with a server VM as well as a client VM. |
| N1 `[bug:mid]` | Neon + check: F4. M:140-164; client `base.py:247-276`, `exc.py:243,257`. N `verify_pr81_findings.log:12`; [neon]. | When the intermediate template property is unreadable, `hasattr` treats `QubesPropertyAccessError` as absence. The fixture fetched only the child and its parent. The base template's entries were missing. | Resolve inherited entries where the full chain is available. Distinguish an unreadable parent from the end of the chain. |
| N2 `[bug:mid]` | Both, different failure modes: F5 / A4. M:126-138,240-253,425,448-483. N `verify_pr81_findings.log:13`; A `ordinary.log:7`; [neon], [refresh]. | The old directory moves away before the replacement arrives. A second writer saw a gap and one rename failed. In a separate single-writer test, an injected install failure left no old template after cleanup. | Publish templates and icons as one generation. Preserve the previous pair until installation succeeds, and coordinate readers as well as writers. |
| N3 `[bug:mid]` | Astra only: A3. E:81-113; M:100-104. A `ordinary.log:10-11`; [refresh]. | After a copy error, the empty destination survives. The next load skips copying, and lookup hides the intact old file. | Stage migration and mark it complete only on success. Keep successful migrations one-shot. |
| N4 `[bug:low]` | Neon + check: F6a. E:71-89,111-113,168-191; M:724-736. N `verify_pr81_findings.log:14`; [neon]. | Creating a qube under a reused name imports a pre-existing home-directory entry. Cloning calls the same preparation code, but the test exercised creation only. | Separate fresh store creation from migration of existing qubes on load. |
| N5 `[bug:low]` | Neon + check: F7. Manager `new_qube/application_selector.py:69-86,146-167`, `new_qube/template_handler.py:328-345`, `widgets/gtk_utils.py:76-99`; M:284-290. [manager], A `ordinary.log:9`. | The selected-app button still builds the old home path. The query asks for Comment only. With icons only in the new store, the loader can return a blank image. Both files match on #353 and main. | Request the Icon field, parse the additional column and handle non-file fallbacks. |
| N6 `[perf:low]` | Both: F8.2 / A5. R:392-403,441-443; client `vm/__init__.py:435-485`; M:373-376,602-612. A `queue.log`; [queue]. | Each `appvms` lookup scans every domain. With 32 local children, the uncached fixture counted 1,122 template reads instead of 34. The queue also includes transient disposables whose menu creation later returns early. | Visit the original VM and its `derived_vms` once. Exclude disposable work that will be skipped. |
| N7 `[bug:low]` | Neon + check: F8.1. M:100-106,1003; R:442-443; client `app.py:350-366,913-919`. [role]. | With no QubesDB name and a different hostname, a local client attempted a remote fetch. The export and queue branches also depend on that literal name. | Use the application's local role rather than the hostname. Account for server objects separately. |
| N8 `[bug:low]` | Neon + check: F8.3. `qubesappmenus/qubes.GetAppMenuTemplates:8-15`. [wrapper]; A `wrapper.log`. | With an empty group member list, the root branch reports success without producing an archive. A missing argument is a different case and returns 2. | Return an error when there is no user to run the command. |
| N9 `[bug:low]` | Neon + check: F8.4. R:161-172,321-325; M:49,914-919. [names]. | The local parser and writer accepted `.editor.desktop` and `editor.desktop`. Only the second survived export. | Define one filename contract. If hidden entries are unsupported, reject or document them at ingestion. |
| N10 `[bug:low]` | Astra only: A6. `rpm_spec/desktop-linux-common.spec.in:73-87,91-99`. A `icons.spec`, `icons-build.log:122-146`, `icons-system.log:139-209`; [rpm]. | The new `%post` uninstalls 19 names, then the wildcard installs the old PNGs again. All 19 remained in the theme after the upgrade. Only `qubes.png` remained in the package directory. | Install only the retained PNG in the upgrade scriptlet. |
| N11 `[bug:low]` | Astra only: A7. M:875-900,971-979,1001-1009. A `ordinary.log:17`; [refresh]. | The CLI accepts two names and concatenates two archives. The receiver reads only the first. The service requests one name. | Require one name and one output action for export. |
| N12 `[bug:low]` | Astra only: A8. `doc/tools/qvm-appmenus.rst:56`, R:236-241, M:284-295. A `ordinary.log:5,9`; [refresh]. | The manual promises an icon path. Without a custom icon, the CLI returned `%XDGICON%`. File-backed icons worked. | Document the non-file result, or define a fallback the consumers can use. |

## Limits and corrections

I found no functional report to dismiss in full. Several claims need narrower wording.

* F3: Neon wrote its example files directly. The additional check used the real menu writer with a simulated empty response, not a live sync. Salt line 27, not 26, contains the redirection in `e0836d54`.
* F4: The parent lookup predates #81. The mock supplies a refusal and uses a real client object, but it does not establish a named disposable's live configuration. It tests filenames, not a rendered menu or icons. This is a conditional limitation of the new fetch path.
* F5: The directory filter is M:243, not :251. The test accepts either “Directory not empty” or “File exists”. It neither identifies a unique errno nor observes an uninstall. Settings is added separately at M:452-462.
* F6a: Old files must still exist. The test does not show that ordinary deletion always leaves them behind. A failed migration hides an existing file (N3). Stale import copies one to a new qube (N4).
* F7: Neither main nor #353 fixes the lookup. See [manager] for both revisions. This is a source comparison, not a screenshot or proof that every icon disappears.
* F8.1: The supplied host headers identify the machine, not the client's `local_name`. The offline fallback test supplies a different hostname. It does not establish support for renaming dom0.
* F8.2: R:406-408 reads and replaces a list in separate calls. Concurrent updates could overwrite each other. No lost update was observed, so this is not a separate confirmed failure. Serialize merges at the queue owner. The read counts are not timings.
* F8.5: No direct artwork requirement appears in `debian/control:17-24` or the RPM spec at lines 22-28. That does not prove a broken minimal install. Artwork `d916574d`, `qubes-artwork.spec.in:110,390`, lists the red SVG and device PNG in different paths. This does not contradict N10. The RPM evidence is an icon-only transaction, not an installed Fedora upgrade.
* F1 and F2 remain unassessed, not refuted. The report and test script reverse their numbering. No security count or conclusion follows from these functional checks. M:903-925 builds a complete archive before returning it. The source alone does not establish two simultaneous full-size copies. No memory measurement was made.

## Checks that passed

The 40 menu tests and 89 companion tests passed with the pinned client. The file-backed PNG and desktop file round trip preserved both files. The base retained Start, and server lookup worked on the base. See [suites], [refresh], [server] and A `ordinary.py:88-101`.

Both package checks report mode 0755 for the service and 0644 for the policy. See A `manifest.log` and N `packaging_check.log`. A `minimum-client.log` records 40 passes with release 4.4.3. The #534 head still reports 4.4.2, but release 4.4.3 contains it. These checks do not establish live deployment, GUI behavior or security.

Written with AI assistance: GPT-6.3 Astra checked the functional claims from Gemini 4 Neon and GPT-6.3 Astra and wrote this internal verdict without human verification.
