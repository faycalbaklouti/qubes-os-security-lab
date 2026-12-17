# COVERAGE-A1-UNLISTED-20261217: the three repositories without a PLAN.md line

Finder lane for GOAL-AUDIT-20261217 item A1.1 and A1.2. Source and ledger checks only (no live run was needed, because none of the three has unreviewed code that crosses a qube boundary). Checked 17 Dec 2026, 22:19 to 22:26 UTC, on the lab host clones in `/srv/qubes-lab/repos` (fetched by the 6-hourly refresh) and with anonymous `git ls-remote` (no API quota used). No clone was added to `/srv/qubes-lab/repos`: all three already exist there under the Whonix or Kicksecure remote. Scratch bare clone of the QubesOS mirror for the verifier: `scratch/tw.git` in this lane dir.

skills loaded: none of the writing skills; this lane writes only this internal note and queues nothing (no code, no submitted or user-facing text).

## Result: all three are covered

| Repository | Role in Qubes OS | Rating | Evidence | Findings and leads |
|---|---|---|---|---|
| `QubesOS/qubes-template-whonix` | Stale QubesOS copy of the Whonix template-build overlay (shell hook scripts that run at build time in the builder's chroot). No build uses it: builderv2 R4.3, `main` and R4.2 configs fetch `Whonix/qubes-template-whonix` (branches `trixie`, `bookworm`) verified against Patrick Schleizer's key (`qubes-builderv2` `a2cc57b`, `example-configs/qubes-os-r4.3.yml:55-60`), and Builder v1 uses the Whonix URL too (`qubes-builder/example-configs/templates.conf:332`); marmarek said so in QubesOS/qubes-template-whonix#9. Nothing of it runs in dom0 or in a qube at run time. | covered | Its `master` and `main` (`d2d20ca6afae`, 2023-07-09) and `trixie` (`c081c279397d`) are ancestors of the audited `Whonix/qubes-template-whonix` head `8f1826200a56`, which ledger e2 row 38 read (21 files, one build-time defect, no security impact demonstrated) and the LHF shell sweep covered; the coverage ledger already has a record for this mirror (AUDITED, `compare_status: identical`). | None. Three branches are not in the lab clone (`cmp.sh`, `miss.sh` output in this note): `devel-r40` (`c0c8485`, 2017: 2 lines in `.travis.yml`), `fixes+speedup` (`a83f3b8`, 2015: `eatmydata` in `02_install_groups_pre.sh`), `in-vm-kernel` (`a8ec26d`, 2024-11-19: adds `whonix-gateway/template.conf` with `kernel=`; its other 7 commits are in Whonix `master`). No builder config builds any of them; none needs a review. |
| `QubesOS/qubes-template-kicksecure` | GitHub fork of the Kicksecure template-build overlay, same shape as above. Kicksecure is a community template; `qubes-builderv2` `example-configs/kicksecure.yml:33-36` fetches `Kicksecure/qubes-template-kicksecure` (`trixie`), not this fork. | covered | Its only branch, `master` `eb78da5864a3` (2025-09-27), is an ancestor of the audited `Kicksecure/qubes-template-kicksecure` head `fe18de50024a` (34 commits later), which ledger e2 row 35 read (14 files, one build-time defect, no security impact demonstrated); the ledger has a record for the fork (AUDITED, `identical`). | None. |
| `Kicksecure/anon-connection-wizard` | Tor connection wizard for sys-whonix. On `master` (Whonix 18, the R4.3 templates) it is an empty transitional package since `444f55b` (2026-07-06): `Depends: tor-control-panel`, pulled in by `whonix-gateway-general-gui-all` (`anon-meta-packages` `debian/control:77-83`). The code moved to `tor-control-panel`. | covered | `git ls-remote` gives the same heads for `Kicksecure/` and `Whonix/anon-connection-wizard` (`master` `c0e4a55537f5`, `bookworm` `8444a0624d3b`), both present in the lab clone; EXP-U15 read `c0e4a55` (`covered-clean.md:13`, clean); `tor-control-panel` is AUDITED at its current head `1c65cc0` (advisory 51); the e1 review (`fable-5-2-e1-whonix-priv-browser-review.md:56-89`) read the older `acw-write-torrc` helper. | No finding. One branch left that no ledger record names: `bookworm` (Whonix 17, built only by the R4.2 config; R4.2 is unsupported since 21 Jun 2026). I read its privileged parts: `etc/privleap/conf.d/anon-connection-wizard.conf` allows only `user` and the `sudo`/`privleap` groups, and every action is a fixed command; `acw-tor-control` accepts only `reload`, `restart`, `stop`, `status` for `tor@default`; `acw-write-torrc` moves a file the local user names to `/usr/local/etc/torrc.d/40_tor_control_panel.conf` (by design, as the e1 review says). No qrexec, QubesDB or `/run/qubes` reference on the branch (`git grep`). Its input comes only from the user of sys-whonix, who already has passwordless root there, so no qube boundary is crossed. |

Lead for the verifier, not settled here: none needs a live run. If the verifier wants one more check, `in-vm-kernel`'s `09_cleanup_post.sh` change is the Whonix `master` code (all 7 commits are ancestors of `origin/master`), so it was read with e2 row 38.

## Lines proposed for the map update lane (PLAN.md 2.1 and 2.2)

Section 2.1 (QubesOS):

| Repository | Last push | Cloned 17 Dec | Rating | Reason |
|---|---|---|---|---|
| `qubes-template-whonix` | 2025-10-21 | yes, as the Whonix remote | covered | Stale copy; builds fetch `Whonix/qubes-template-whonix`. `master` `d2d20ca` and `trixie` `c081c27` are ancestors of the audited Whonix head `8f18262` (e2 row 38); 3 old branches (2015, 2017, 2024) are built by nothing. |
| `qubes-template-kicksecure` | 2025-10-23 | yes, as the Kicksecure remote | covered | Fork; builds fetch `Kicksecure/qubes-template-kicksecure`. `master` `eb78da5` is an ancestor of the audited Kicksecure head `fe18de5` (e2 row 35). |

Section 2.2 (Whonix and Kicksecure):

| Org | Repository | Last push | In the image build list | Rating | Reason |
|---|---|---|---|---|---|
| Kicksecure | `anon-connection-wizard` | 2026-07-07 | yes | covered | Same heads as `Whonix/anon-connection-wizard` (cloned); `master` is a transitional package for `tor-control-panel` (EXP-U15, clean); the R4.2-only `bookworm` branch has no cross-qube input (this lane). |

## Proposed mapping of the 2.1 and 2.2 labels onto the five ratings

The two tables rate whether a repository needs a review at all, so most labels collapse into `covered` with the old label kept as the reason. I'd write the five-value rating in the Rating column and move the old word into the Reason column, for example `covered (no code)`.

| Label in 2.1 / 2.2 | Five-value rating | Why |
|---|---|---|
| `no code` | `covered` | Nothing executable to review (logs, website, docs, packaging only); the file inventory is the evidence. |
| `no code for users` | `covered` | Tooling that never reaches a user system (`mediawiki-shell`). |
| `no boundary`, `no boundary in Qubes` | `covered` | Code exists but runs nowhere an attacker in another qube can reach it, or isn't built for a supported release; the reason names which. One exception to flag: `tests-hw-setup` says "not read, low", so it is out of the threat model rather than reviewed; keep it `covered` only with that reason stated (it isn't on user systems). |
| `covered elsewhere` | `covered` | Reviewed under a section 1 row, which the reason names. |
| `gap` | `uncovered` when written; now `covered` | `linux-next`, `xen`, `qubes-vhost-frontend` and `desktop-config-dist` were taken by EXP-U70, EXP-U71 and EXP-U73 with cross-family verifiers (rows 40, 97, 98, 51). |
| `gap (small)` | `partly` when written; now `covered` | `icon-pack-dist`, 57 of 57 files clean in EXP-U73 (row 51). |

`hardware-only` and `tracker-only` have no counterpart in 2.1 or 2.2: no repository there is blocked on hardware, and none holds only a tracker note.

## Model record

| Step | Model |
|---|---|
| Repository survey, heads comparison, coverage search, review of the `bookworm` privileged helpers, ratings, label mapping, this note | Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`; no refusal or fallback turn in this session) |

Nothing was queued, nothing was prepared for publication, and PLAN.md was not edited. No VM or lab was started.

STATUS: done
