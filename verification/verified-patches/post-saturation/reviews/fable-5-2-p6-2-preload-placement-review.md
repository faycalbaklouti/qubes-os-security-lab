> **Published copy.** Copied on 7 December 2026 from the lab run directory `verify-fable-p6-2-placement/review.md` (SHA-256 `f158e10fef625be89fdf3c463a05887527bc642bc7ca5cc7340a759233773ac4`). Only these changes were made: public lab IP addresses and cloud instance IDs were replaced by placeholders, and links to files outside this repository were turned into plain text or re-pointed to the same file in this repository. Paths under `/srv/qubes-lab/` name lab directories that are not published.

# Placement review of P6-2 after Trace 41 — keep it in folder `02`

Subject: preloaded disposables that keep an old firewall (`P6-2`, the same bug as `XSW-06`), the `expire=` case, and the wrong `audiovm-dom0` tag. Draft page reviewed: `08-MEDIUM-preloaded-disposable-stale-firewall-and-tags.md`.

| | |
|---|---|
| Reviewer | `Fable-Placement-P6-2` (`anthropic/claude-fable-5-2`), hostile placement reviewer. Done independently: I did not open `verify-carbon-p6-2-placement/`. |
| Date | 6 December 2026, 00:41–02:00 UTC |
| Questions | (1) Does P6-2 now meet the strict bar of `advisories/01-in-qubes-threat-model-qsb/`, given Trace 41 and QSB-047? (2) Is every claim in the draft page accurate? |
| Reviewed | The draft page (SHA-256 `174e96c2de0c12860bbf059f8d5b7d3e1718f92475d3a9e9bd4b826072c70ba4`, 263 lines, saved 00:30 UTC; "L" numbers below are its line numbers). Trace 41 `.txt` (`34ce07f1…249b1f`) and `.cast` (`decbcfe2…c22ec`), its runner and files in `live-qsb-traces/work-t41/`, and `_check/t41-patch/RESULT.txt`. The published pages `04-HIGH`, `05-MEDIUM`, `07-MEDIUM`, Advisory 49, `WORKAROUNDS.md` section 10, Trace 09, `verify-fable-p6`, `verify-carbon-p6`, the cross-signoff record and `k2-fable`. The 126 bulletin texts in `_evidence/` (`qubes-secpack` `bf6aee62c991`, still the upstream head today). Upstream sources and the upstream issue tracker. |
| What I wrote | This file only. Three unit runs (appendix C) each used a temporary directory in RAM (`/dev/shm/fable-p62-…`) that was removed when the run finished. Everything else ran through pipes or in memory. |
| Not changed | `/srv/qubes-lab/tracker` and `/srv/qubes-lab/repos` were only read. In `dom0` I ran nine read-only queries (section 8); nothing was set, started, stopped or written there. |

## 1. Verdict

**KEEP IN `02-outside-threat-model-worth-fixing`** — MEDIUM, "not a Qubes security bulletin". Do not publish the `08-MEDIUM` page. Do publish Trace 41 and cite it from the folder-`02` pages; cite its expiry part from `05-MEDIUM` as well.

The last box of the draft's publication gate therefore stays open on the Fable side.

In short:

1. **The bug is real and worth fixing.** After a disposable template's firewall is tightened, the disposable that was already waiting keeps the old rules. Preloading is on by default, and the effect is now shown live before and after a fix. None of this was in doubt when I kept it in `02`. Trace 41 proves that the fix works; it does not change what kind of bug this is.
2. **The closest official precedent points to `02`, and it is not QSB-047.** Upstream already had this exact failure in this exact feature, for the stronger setting (`netvm`): issue `QubesOS/qubes-issues#10525` of 1 January 2026 ("the first two disposables they use will have networking enabled"). Upstream handled it as a feature request with default priority, fixed it in an ordinary update (`qubes-core-dom0` 4.3.40) and published no bulletin. P6-2 is the part that fix left out: firewall rules and tags. Details in section 3.
3. **QSB-047 is a different kind of problem.** It was a standing gap in the default setup that any malicious qube could use whenever it wanted. P6-2 is a one-time lag of 1 or 2 disposables after a `dom0` change, and no qube can cause it. The qube-started path that would make it look like QSB-047 is still shown by reading code only.
4. **The `expire=` part is not a separate finding.** On the shipped code, the leak after a temporary rule ends comes from the missing timer on copied rules. That is the `Firewall.clone()` case of `#11319`, already item 4 of `05-MEDIUM`, which is in folder `01`. Trace 41 is the first live proof of that item and should be cited there.
5. **The tag part has no shown security impact.** The draft says so itself.
6. **The draft is careful and mostly accurate.** I found 3 statements that are wrong, 21 that are imprecise, incomplete or out of date, and 7 facts that are missing (section 7). One of the wrong statements comes from my own earlier review; I retract it.
7. **One of the missing facts is a patch problem.** Commit 1 must not be used without the `11319` fix. On the build that Trace 41 ran (commit 1 on stock files), every waiting disposable created after a temporary rule has ended is judged "outdated" at once, so preloading stops working for that template until its rules are saved again. I showed this in a unit run, not live (section 7.3, item 2).

## 2. What is new since `verify-fable-p6`, and what it changes

| New item | What it shows | Does it change the placement? |
|---|---|---|
| Trace 41, tightening, before the fix | Live: after the template was set to `drop`, the waiting disposable `disp8953` answered 1.3 s after the request and both echo requests left `sys-net`. | No. The same effect was already live in Trace 09 (30 November), on `default-dvm`. My reasons for `02` were about the kind of bug, not about missing proof. |
| Trace 41, tightening, after the fix | Live: with commit 1 on the stock files, the waiting disposable was gone when checked about 3 s later, and a newly started disposable was blocked (`0 packets captured`). | No. It verifies the fix. A working fix does not move a bug into the threat model. |
| Trace 41, `expire=` case | Live: on stock 4.3.53, a disposable preloaded during the temporary window still got out after the deadline. | No, and it belongs elsewhere: it is the `clone()` case of `#11319` (section 4). It also corrects a remark in my earlier review (section 5). |
| Trace 41, tag | Live: `audiovm-dom0` on a disposable whose template has `audiovm` set to none; absent after the fix. | No. No access gained through the tag was shown. |
| QSB-047 quotes | The bulletin treated ineffective network limits on disposables as a problem, and told users to adjust the disposable template's firewall themselves. | No. I had weighed QSB-047 in the second pass (`k2-fable`, point 9). The sentence about the template's firewall is a fair argument that this bug matters. It does not make a short lag equal to a standing default gap. |
| Found in this review: upstream `#10525` and its fix | Upstream's own handling of the same failure for `netvm`. | Yes — against promotion (section 3). |
| Found in this review: `qubes-dist-upgrade`, and the lab's first-boot journal | In-place upgrades also turn preloading on. The lab's own first boot shows the installer setting `preload-dispvm-max` to 1. | It makes "common installs" stronger than the draft says. It does not change the kind of bug. |

## 3. The decisive precedent: upstream `#10525`

Read on 6 December 2026 from the GitHub API and from `git` in `/srv/qubes-lab/repos/qubes-core-admin`.

- **The report.** `QubesOS/qubes-issues#10525`, "preloaded disposables should refresh after any change in disposable settings", filed 1 January 2026 by `mfc` for R4.3. Its text: "the user sets up the default disposables to be **non-networked** (by default installation they are **networked**). however, there are two disposables already loaded when this change happens. the user then uses disposables thinking their change has been implemented, when in fact the first two disposables they use will have networking enabled."
- **How upstream classified it.** Labels `C: core`, `P: default`, `pr submitted`; issue type "Feature". Its label history never had `security`, and nobody in the thread used the word. `marmarek` answered there and proposed the fix ("compare its settings with the template and if they differ, discard it"). The feature's author wrote: "I'd say it is rare to change these settings on a disposable template".
- **How it was fixed.** `QubesOS/qubes-core-admin` pull request 771, commit `f03fe7bc` (7 January 2026), "Discard preloaded disposables with outdated props": "if a disposable template has the netvm changed, the preloaded disposable would still remain with the old setting". The commit is in tag `v4.3.40` (13 January 2026) and not in `v4.3.39`. So R4.3 systems with `qubes-core-dom0` up to 4.3.39 had the `netvm` version of this bug, and got the fix as an ordinary update.
- **No bulletin.** None of the 126 bulletins mentions preloading. QSB-109 is dated 14 August 2025 and QSB-110 is dated 17 March 2026 (XSA-480).
- **What the fix covers.** `is_preload_outdated()` compares volumes and properties, and the template's `property-set` / `property-reset` events refresh waiting disposables. Firewall rules and tags are not compared. They were not mentioned in the issue, in the pull request's 17 comments or in its reviews. That gap is P6-2. It is still open on `release4.3` (`16d5a733`) and on today's `main` (`99478535f5`): no firewall or tag comparison, no `firewall-changed` handler, no `clone-properties` handler.

Why this decides the question:

- It is the same feature, the same trigger (a `dom0` change to the disposable template), the same bound (the disposables already waiting) and the same healing.
- The setting was the stronger one. A disposable template with `netvm` set to none is the setup QSB-047 itself names as not affected, and `netvm` is the only setting its fix was about ("these changes concern only NetVM settings, not firewall settings"). If a stale `netvm` on waiting disposables was an ordinary fix, a stale firewall on them is not bulletin material.
- Upstream read a report that says in plain words that the user's disposables stay networked against the user's intention, and did not treat it as a security issue.

The draft's "Upstream status" row (L30) says a search for "preload firewall" found no existing report. That is true for those search words and still misleading: the existing report of this bug class is `#10525`, and it is the most relevant fact for the placement.

Two smaller upstream signals point the same way:

- From this project's own batch of reports of 2 December, upstream gave the `security` label to `#11316` and `#11317`, and not to the four firewall reports `#11318`, `#11319`, `#11320` and `#11321` (all four still open, `P: default`, `needs diagnosis`).
- Of the 126 bulletins, three are about Qubes' own firewall rules: QSB-004 (IPv6 rules set to allow), QSB-047, and QSB-056 (missing anti-spoofing rules). All three describe standing gaps. None is about a short gap after a settings change.

## 4. Comparison with QSB-047, `04-HIGH` and `05-MEDIUM`

| | QSB-047 (2019) | `04-HIGH` (`#11318`) | `05-MEDIUM` (`#11319`) | Upstream `#10525` (fixed in 4.3.40) | P6-2, tightening | P6-2, `expire=` |
|---|---|---|---|---|---|---|
| What goes wrong | A restricted qube starts a disposable that has full network access. | A named disposable loses the firewall it inherited. | A temporary allow rule stays active after its deadline. | Waiting disposables keep the template's old `netvm`. | Waiting disposables keep the template's old firewall rules. | A disposable created during the temporary window keeps the allow rule after the deadline. |
| What starts it | Nothing. It was the default setup. | A routine reboot or `qubes-core-dom0` update. | A `qubesd` restart during the window, or (item 4) a disposable created during the window. | A `dom0` change to the template. | A `dom0` change to the template. | Time passing. On stock code this is item 4 of `05-MEDIUM`. |
| Can a qube cause it, or use it whenever it wants? | Yes, any time. | It needs no trigger; the qube simply has access from then on. | No for the restart case. For item 4, a qube that may start disposables can start one during the window (from the code, not shown). | No. | No. A qube can only be the one that receives the waiting disposable. | Same as `05-MEDIUM`, item 4. |
| How long it lasts | Until the user reconfigures. | Until the user saves the rules again. | Until the qube restarts or its rules are saved again; `qvm-firewall` hides the rule. | The 1 or 2 disposables already waiting. | The 1 or 2 disposables already waiting. | The life of that disposable. |
| How upstream handled it | Bulletin. | Open, no `security` label, not yet diagnosed. | The same. | Feature request, default priority, ordinary update, no bulletin. | Not reported. | Covered by `#11319` and by this project's open pull request 999 to `qubes-core-admin`. |
| Live proof in this repository | — | Traces 10 and 28. | Traces 11 and 28 (restart case). Item 4 was source-only until Trace 41. | — | Trace 09 (before), Trace 41 (before and after). | Trace 41 (before; after only with commit 1, not with the `11319` fix). |

What the table says:

- **Against QSB-047:** P6-2 shares the subject (a disposable with more network access than configured). It has none of the three properties that made QSB-047 a bulletin: standing, default, and usable by a malicious qube at will. The draft's own list of objections says this; `#10525` shows that upstream draws the line in the same place.
- **Against `04-HIGH`:** `04` needs no settings change, hits every named disposable of a restricted template, and stays until someone notices. P6-2 needs a settings change, hits the 1 or 2 waiting disposables, and ends by itself. This is unchanged from my earlier review.
- **Against `05-MEDIUM`:** the tightening case is narrower than `05`. It leaves no lasting state and hides nothing: `qvm-firewall <disposable> list` shows the old rule. The `expire=` case is neither narrower nor wider than `05` — it *is* `05`, item 4.
- I did not re-open the placement of `04`, `05` and `07`. I only note that the upstream signal in section 3 (no `security` label) applies to them too, and that they differ from P6-2 in the ways shown above.

## 5. My earlier arguments, tested again

| Earlier argument (`verify-fable-p6`) | Still true? | Notes after Trace 41 and this review |
|---|---|---|
| It affects only the disposables that were already waiting (1 by default, 2 from 32 GB). | Yes, for the tightening case. | Trace 09: the 2 waiting disposables got out, the third was blocked. Trace 41: 1 waiting disposable. For the `expire=` case on stock code it is *not* limited to waiting disposables: every disposable created during the window keeps the rule (the `05-MEDIUM` bug; from the code, and shown live by Trace 41 for a waiting one). |
| It heals once they are used. | Yes. | Two honest limits. First, "used" means that someone received the stale disposable, so the exposed use is exactly the next one after the change. Second, an unused stale disposable can wait a long time: it is replaced only when it is requested, at suspend, at reboot, or when a property or a volume of the template changes (from the code). |
| It needs a `dom0` settings change (or a temporary rule ending). | Yes. | No change. |
| No qube can trigger it. | Yes. | A qube can only be the requester that receives the waiting disposable. The default policy allows that (`qubes.OpenURL`, `qubes.OpenInVM` and `qubes.VMShell` to `@dispvm` are `allow` in `90-default.policy`, read in the lab's `dom0`), and qube requests reach the same `DispVM.from_appvm()` code. This path is still not shown live. |
| "The `expire=` example is not a case of this bug: the clone carries the same expiry time." (section 6, patch problem 3) | Half right. | Right about the cause: the waiting disposable is not stale compared with its template. Wrong to suggest that nothing leaks: on stock 4.3.53 the copied rule has no timer, so it stays active in `sys-firewall` (Trace 41, step 3). I correct that remark here. |
| "Systems upgraded from 4.2 do not get it automatically." (section 4) | **No. I retract this sentence.** | `qubes-dist-upgrade` turns preloading on at stage 5 when the machine has at least 15000 MiB (section 7.1, item 1). The sentence was copied into Advisory 49 and into the draft. |

Points in favour of promotion that I weighed, and why they do not carry it:

- **It is certain, not a race.** With preloading on, every tightening leaves the waiting disposable stale, and the very next disposable is the stale one. That makes it a solid MEDIUM bug. It does not give an attacker a way to cause the state or to keep it.
- **"The tool did not do what I configured."** QSB-050 (reinstalling a template did not reset its private volume) was a bulletin of that type. There the failure was lasting and defeated a recovery step. Here the setting does take effect, one or two disposables late.
- **Consistency with `05` and `07` in folder `01`.** Both also need a `dom0` action. But `05` leaves a lasting, hidden allow rule, and `07` lets a compromised qube keep an open connection alive on purpose. P6-2 has neither a lasting state nor attacker control.
- **A disposable that is already in use keeps its own copy of the rules by design**, before and after the fix. Nothing passes a template's firewall change on to its disposables, and commit 1 only discards *waiting* ones. So tightening a template was never a full, immediate cut-off. P6-2 breaks the narrower promise that disposables requested *after* the change get the new rules — for 1 or 2 requests.

## 6. What is proven, at which tier

| Claim | Tier today | Where |
|---|---|---|
| Tightening the template leaves the waiting disposable with the old rules, and its traffic gets out (disposable started from `dom0`). | **Live, before any fix.** | Trace 09 (`default-dvm`, `dom0`-wide value 2, HTTP 200 from both waiting disposables). Trace 41, step 2 (test template with its own value 1; 2 of 2 echo requests left `sys-net`). |
| Commit 1 removes the stale waiting disposable when the template's firewall changes. | **Live, after the fix**, on stock 4.3.53 with one hunk left out and two guard lines added. Unit only for commit 1 together with `11318` and `11319`. | Trace 41, step 6. Appendix C, build B, case E3. |
| A disposable preloaded during a temporary window still gets out after the deadline. | **Live, before any fix.** The cause is the `clone()` case of `#11319`. | Trace 41, step 3. |
| Commit 1 removes a waiting disposable when its temporary rule ends. | **Live, after the fix** (same adapted files). The `11319` fix for the root cause was not run live for a disposable. | Trace 41, step 7. |
| Wrong `audiovm-dom0` tag when the template's `audiovm` is none; gone with commit 1. | **Live** for a preloaded disposable. `guivm` and non-preloaded disposables: unit and source only. | Trace 41, steps 1 and 5. Cross-signoff check `1a`. |
| A qube that requests a disposable gets the stale one. | **Source only.** | `qrexec_policy_exec.py:311`, `admin.py:1344`, `DispVM.from_appvm()`. |
| The installer turns preloading on by default. | **Source, plus a live first-boot record for the `dom0` value** (new, section 8). The whole default chain was not seen live: in the lab the global `default_dispvm` is unset. | `qubes-anaconda-addon`, the Salt formula, `qubes-dist-upgrade`; the lab's `dom0` journal of 3 December. |
| With the fix, an up-to-date waiting disposable is still handed out (no false alarm). | **Unit only.** In Trace 41 all three requests after the fix were cold starts (about 41 to 43 s, against 1.3 s and 2.9 s before the fix). | Cross-signoff Round 2. Appendix C, case E0. |
| A tag change on the template also removes waiting disposables. | **Unit only**, and I found the record only for earlier versions of the patch (`k2-fable`) and, for the final commit, for a tag edited on the disposable itself (check `1b`). | — |
| Commit 1 without the `11319` fix stops preloading after a temporary rule has ended. | **Unit only** (this review). | Appendix C, build A, cases E1 and E7. |

## 7. Fact check of the `08-MEDIUM` draft

I checked every statement of the page against the traces, the runner, the patches, the upstream sources at the cited commits, the bulletin text, the review files and the upstream tracker. Result: 3 wrong, 21 imprecise, incomplete or out of date, 7 missing; everything else is accurate (7.4). The excerpts are copied correctly: all four `text` blocks are verbatim, in-order parts of Trace 09 and Trace 41, and the `.cast` text equals the `.txt` (224 events, 509 s).

### 7.1 Wrong — must be corrected

1. **L23: "systems upgraded from 4.2 do not get it automatically."** False for in-place upgrades. `qubes-dist-upgrade` (`scripts/qubes-dist-upgrade-r4.3.sh:611-614`, head `2e50777`; added by commit `05a4b31` of 7 August 2025, "Enable preloading of disposable qubes if enough memory") runs `qubesctl top.enable qvm.disposable-preload pillar=True` and `qubesctl state.apply qvm.disposable-preload` at stage 5 when `xl info total_memory` is at least 15000, without asking. Read from the script, not run. The sentence comes from my `verify-fable-p6` (section 4) and is also in published Advisory 49 (section 1). Correct the draft and Advisory 49, and add a visible retraction note to the published copy of my review. Suggested text: "In-place upgrades from 4.2 with `qubes-dist-upgrade` turn it on too, at stage 5, on machines with at least 15000 MiB (from the script; not run)."
2. **L249: "the `11319` patch's check that the qube's directory still exists at the top of `_expire_rules()`."** Wrong patch. Those two lines are added to `_expire_rules()` by the `11318` patch (`11318-qubes-core-admin-dispvm-firewall-r43.patch`, hunk `@@ -589,6 +589,9 @@`). The `11319` patch adds the same test only inside its new `_on_expire_timer()`. Trace 41's file has the two guard lines without the `self._expire_timer = None` line that `11318` puts next to them. The same slip is in `MAPPING-EDITS.md`, section 1.
3. **L37, step 3: "`qvm-firewall <disposable> list` and the rules in `sys-firewall` still show the old, wider access."** True for tightening (Traces 09 and 41). Not true for the temporary-rule case that step 2 also covers. After the deadline `qvm-firewall` no longer lists the rule (`Rule.api_rule` returns nothing for an expired rule, `qubes/firewall.py:383-386`; `admin.vm.firewall.Get` skips it, `qubes/api/admin.py:1798-1802`; both at `16d5a733`), while `sys-firewall` still applies it. That is the misleading display that `05-MEDIUM` describes. Trace 41 did not list the disposable's rules after the deadline, so this comes from the code (and from Trace 11 for an ordinary qube). The self-check at L214 words it correctly.

### 7.2 Imprecise, incomplete or out of date — should be corrected

| # | Where | What the draft says | What is exact |
|---|---|---|---|
| 1 | L8 | "Trace 41 is the live before-and-after run that condition asked for." | Partly. Carbon stated the condition twice. The quoted sentence (`verify-carbon-p6.md`, line 122) is met. Its summary (line 20) asks for "a live Qubes 4.3.2 `default-dvm` trace"; Trace 41 used a throwaway template with its own `preload-dispvm-max`, and in the lab the global `default_dispvm` is unset. |
| 2 | L10, L28, L112, L249, L257 | "one `firewall.py` hunk adapted"; "(with small offsets)" | Redone in memory (appendix B): `audio.py`, `gui.py` and `dvmtemplate.py` apply cleanly. `dispvm.py`: hunk 5 with fuzz 2, hunk 6 moved by 21 lines. `firewall.py`: hunk 2 with fuzz 1, hunks 4 and 5 with fuzz 2 and moved by 67 and 72 lines; hunk 3 cannot apply and was left out; two guard lines were added by hand. Fuzz means that context lines did not match; the page should say so. |
| 3 | L117 | "removed within 3 s" | The runner sleeps 3 s after the second rule change and then looks; in the `.cast` the check comes 4.0 s after the step began. Write "gone when checked about 3 s later". |
| 4 | L119 | Row "Short `accept expire=+5`, request after 7 s" | Not evidence for the fix. There is no run before the fix. And by the runner, the `.cast` timing and the code, no waiting disposable existed during the 5-second window: the step's own `reset` makes commit 1 discard any earlier one, the refill follows 30 s later, and `disp990` took 42.5 s to answer, which is a cold start. Stock code passes this row too. Drop it or call it a sanity check. |
| 5 | L3, L23, L25, L118 | The temporary-rule case is presented as part of the preload bug. | On stock code its cause is the missing timer on copied rules (`Firewall.clone()`). It hits every disposable created during the window, waiting or in use: item 4 of `05-MEDIUM`. With the `11319` fix the copy gets its own timer and the leak ends without commit 1 (unit test `test_003_clone_schedules_expiration`; not live). Commit 1 only removes disposables that are still waiting. The draft says this once, in a workaround note (L229). It belongs in the first paragraph and in the table. |
| 6 | L48 | `qubes-mgmt-salt-dom0-virtual-machines` (`e0836d5`) | That commit is `main` (version 4.4.0). R4.3 ships `release4.3`, `823040c` (4.3.19, the version installed in the lab). `qvm/disposable-preload.sls` is identical in both. |
| 7 | L47 | "`service/tasks.py:247` applies the `qvm.disposable-preload` Salt state" | Lines 247–249 turn on the `qvm.disposable-preload` *pillar*. The state of that name is pulled in by `qvm.default-dispvm` (`include`); it always sets the threshold and sets `preload-dispvm-max` only when the pillar is on. `tasks.py:315-318` then makes `default-dvm` the global `default_dispvm`. |
| 8 | L238 | "same content on `release4.3` and `main`" | Two added lines differ: the type note is `Optional[frozenset]` on `release4.3` and the newer union spelling on `main`. All other added and removed lines are identical. |
| 9 | L241 | "outdated waiting disposables are replaced at once" | They are discarded at once. The replacement is started 30 s later (`refresh_outdated_preload(delay=30)`). |
| 10 | L72 | "#11318 and #11319 carry no `security` label; the P6 Fable review concluded that 'narrower variants of them will not clear the bar'" | My sentence was about `#11318` and `#11321`, and began "Narrower variants…". The fact holds for all three (no `security` label today), but the quote's subject was changed. |
| 11 | L251 | "one new commit" | Two: the change `e990fc9e` and its merge `99478535`. Only `qubes/vm/qubesvm.py` changed; the five files of commit 1 are identical to the patch base. |
| 12 | L192–214 | Self-check | Steps 1 and 2 look only at the global default template. They miss templates with their own `preload-dispvm-max` — a group the page lists as affected, and the only setup Trace 41 tested. With an unset `default_dispvm` (as in the lab) `TPL` is empty and the commands fail. Loop over all templates that have a `preload-dispvm` feature. |
| 13 | L218–227 | Workaround: "(replace `default-dvm` if your disposable template has another name)" | The four commands switch the `dom0`-wide value, which only governs the global default template. A template with its own value needs the same toggle on that template. `k2-fable` gives that form (after recipe 3) and checked the flush in a unit run (`test_k2_workaround.py`); it was not run live. Trace 09 verified the `dom0`-wide form only. |
| 14 | L41, L62 | "the attack described in QSB-047"; "Its fix tells users to control disposables through exactly the setting that waiting preloads ignore" | The attack has the same shape, but for 1 or 2 requests after a change, not permanently. Waiting disposables do not ignore the setting; they miss changes made after they were created. And QSB-047 gives that sentence as a note on what its fix does not cover. |
| 15 | L83 | "the second disposable's identical lines are left out" | Same form, different name and address (`disp4311`, `10.138.16.247`). |
| 16 | L1 | Title: "(on by default on new Qubes OS 4.3 installs)" | Only with about 15 GB of RAM or more, as L3 says; and also on in-place upgrades (7.1, item 1). |
| 17 | L186 | "Every disposable of a template whose `audiovm` or `guivm` is set to none or to a non-default qube carries the wrong tag for its whole life — preloaded or not." | Live only for a preloaded disposable with `audiovm` none. The `guivm` half and non-preloaded disposables come from the code and from unit check `1a`. The sentence should say so. |
| 18 | L182 | "with the fix it is discarded and nothing stale is handed out (verify-fable-p6)" | That run tested the first `p6-02` patch and my fixup, not the final commit. For the final commit the proof is Trace 41 (live) and build B in appendix C. |
| 19 | L10, L112 | "5 December 2026 (23:52–00:01 UTC)" | The run ended at 00:00:56 on 6 December. |
| 20 | L23, L45, L83, L259 | "read from the installer and Salt sources, not from a live first boot"; "set by the lab; the lab was installed without the first-boot defaults" | Out of date for the lab that ran Trace 41. Its `dom0` journal shows the installer's Initial Setup running on first boot (3 December) with its default choices and setting `preload-dispvm-max` from None to 1 and the threshold to 1500 (section 8). So the `dom0` value in Trace 41's header was set by the installer, and the default is now seen live for that value. The same first boot then failed before `default_dispvm` was set, so the whole default chain was still not seen. I could not check the 30 November lab of Trace 09. |
| 21 | L26 | "Trace 41: … `dom0` `preload-dispvm-max=1`, `preload-dispvm-threshold=1500`" | Add that the lab's global `default_dispvm` is unset, so this `dom0`-wide value preloaded nothing; Trace 41 set the value on its test template. The trace's header line `default-dvm preload-dispvm-max=(inherits dom0 global …)` is a fixed string printed by the runner, not something observed. |

### 7.3 Missing — should be added wherever this text ends up

1. **Upstream `#10525`, pull request 771 and 4.3.40** (section 3). The page compares itself with QSB-047 and leaves out the closer precedent. (The tracker's index check allows only a fixed set of `qubes-issues` links; plain text such as `QubesOS/qubes-issues#10525` avoids adding a link.)
2. **Commit 1 must not be used without the `11319` fix.** Shown in a unit run with the real classes (appendix C), not live.
   - On the build Trace 41 ran (stock 4.3.53 plus its five files): after a temporary rule on the template has ended, the template still holds the expired rule in memory, because the stock timer only rewrites the file. Every waiting disposable created after that copies the rule and is judged outdated at once (`{'firewall': ['expired']}`). With the real `request_preload()`, three such disposables in a row were each thrown away and nothing was handed out, which means a cold start every time. So preloading stops working for that template until its rules are saved again (tested) or, from the code, until `qubesd` restarts.
   - With `11318` + `11319` + commit 1 this does not happen, because the `11319` timer removes expired rules from memory. One edge case remains there: a rule that is already expired when it is saved has the same effect.
   - Three added lines in `Firewall.clone()` (skip rules that have already expired) removed both cases in my unit run and left the intended cases unchanged. This is a proposal only: unit-run by me, not reviewed by a second model, not live.
   - Trace 41 neither shows nor excludes this: after each deadline its next request found no waiting disposable at all, so no request there met a newly made one.
   - The page says "the live result covers the commit's logic on the shipped R4.3 code" (L249). It should add this warning. An upstream pull request for commit 1 should depend on the `11319` one or include the three lines.
3. **A disposable that is already in use keeps the rules it was created with**, by design, before and after the fix. Users who tighten a template should also close its running disposables. The page's steps and workaround do not say this.
4. **No live check that an unchanged template's waiting disposable is still handed out after the fix.** All three requests after the fix in Trace 41 were cold starts. The unit runs say it is (`{}` for a fresh one).
5. **Upstream status of the related fixes.** This project's pull requests 999 ("firewall: resync and schedule expiring rules on load/clone") and 1000 ("dispvm: save inherited firewall on domain-create-on-disk") to `qubes-core-admin` have been open since 4 December. Upstream `release4.3` and `main` have no fix for P6-2 today.
6. **Whose address is in the capture.** `10.138.18.33` in Trace 41 is `sys-firewall` (it rewrites the source address), not the disposable. The link to the disposable rests on the timing, the unique target address and the two ICMP ids. That is enough, but readers should not take it for the disposable's address.
7. **The agent version in `sys-firewall`** is not in Trace 41. Today it is `qubes-core-agent-4.3.48-1.fc44`, the newest tag.

### 7.4 Checked and accurate

| Where | Statement | Checked against | Result |
|---|---|---|---|
| L3, L45–50 | From about 15 GB of RAM the installer pre-selects preloading; Salt sets 1 (2 from 32 GB) and a threshold of 5% of RAM between 1500 and 6000 MiB; the `dom0`-wide value applies to the global default template. | `qubes-anaconda-addon` `d19b7de` (= `release4.3`, 4.3.4, installed in the lab): `utils.py:185-194`, `gui/spokes/qubes_os.py:489-496` and `:623`, `service/tasks.py:240`, `:247-249`, `:315-318`. Salt formula on `release4.3` `823040c`. `dvmtemplate.py` `get_feat_preload_max()`. Lab journal. | Accurate (7.2, items 6, 7, 20). |
| L3 | The waiting disposable keeps the old rules; the next disposable can reach the network. | Traces 09 and 41. | Accurate for disposables started from `dom0` (7.2, item 5). |
| L5, L186–188 | Tag bug, its mechanism, the Salt policy lines, `mic.py`; "no access gained … was demonstrated". | Trace 41, steps 1 and 5. `gui.py:61-83`, `audio.py:52-67`, `:83-89`, `:116`, `qubes/__init__.py:793-818` at `16d5a733`. `qvm/template-gui.jinja` on `release4.3` (lines 19, 23, 38) and `qvm/sys-audio.sls`. `qubesguidaemon/mic.py`. | Accurate; source-only parts are labelled (7.2, item 17). |
| L7–15 | The gate box: Trace 41 is recorded with the two SHA-256 sums; the two files are not yet in `traces/`; the new two-model placement review is open; the fallback is to keep Advisories 01 and 49. | `sha256sum`; `ls` of the tracker's `traces/`; this review. | Accurate (7.2, item 1). This review is the Fable half of the last item, and its answer is no. |
| L8 | Quotes from the two P6 reviews. | `verify-fable-p6.md`, section 4 heading; `verify-carbon-p6.md`, line 122. | Verbatim. |
| L10 | SHA-256 of both trace files; 2 of 2 echo requests before, 0 after. | `sha256sum`; the trace. | Accurate. |
| L21–22 | Finding IDs and severity ratings. | `verify-fable-p6` table; `k2-gemini` table. | Accurate. |
| L24 | "Proposed: inside the Qubes threat model, in the class of QSB-047". | Sections 3 to 5. | A proposal, not a fact. Not supported: section 1. |
| L25 | Summary of the proof. | Traces 09 and 41. | Accurate (7.2, items 2, 3, 5). |
| L26 | Package versions; `release4.3` is `v4.3.53` = `16d5a733` (17 October 2026); Xen `4.19.6-7` adds only XSA-543. | Trace headers; `rpm -q` in `dom0` today; `git ls-remote` today; `qubes-vmm-xen` `release4.3` log (`99881cb` adds the XSA-543 fix, `e6c3642` only renames three patch files); QSB-126. | Accurate (7.2, item 21). |
| L27 | Both reviews confirmed the bug and found regressions in the first patch; Round 2 passed target `4A`, checks `1a`–`1c`. | The three review files; `cross-signoff/round2/test_r2_target4.log` and `.py`. | Accurate. |
| L28 | Commit ids `0b08e50379b8` and `6c9b8febe7c5`; 5 files, 82 lines added, 4 removed; replaces commit 2/4 of the older patch. | Patch headers; `SHA256SUMS.txt` (6 of 6 OK); `work-t41/commit1-p602.patch` equals lines 1–253 of the published `release4.3` patch; `patches/qubes-core-admin.patch`. | Accurate (7.2, item 8). |
| L29, L218–227 | Workaround and its Trace 09 result (0 of 3 got out); the per-template command did not help there. | Trace 09; `WORKAROUNDS.md`, section 10. | Accurate for the global default template (7.2, item 13). |
| L30 | `#11318` and `#11319` are open, `P: default`, `needs diagnosis`, without a `security` label. | GitHub API today. | Accurate; incomplete (7.3, items 1 and 5). |
| L31 | What stays in Advisories 01 and 49. | The two pages. | Accurate. |
| L35–39 | The five steps in plain English. | `dispvm.py` (`__init__`, `is_preload_outdated`, `from_appvm`), `dvmtemplate.py` (handlers, `refresh_outdated_preload`, `request_preload`), `api/internal.py:270-272` (suspend) at `16d5a733`; the labels "Limit outgoing connections to ..." and "Allow full access for" in `qubes-manager` `ui/settingsdlg.ui`. | Accurate, except step 3 for the temporary-rule case (7.1, item 3). |
| L41 | Qube-started disposables use the same code; file and line references; "found by reading the code". | `qrexec/tools/qrexec_policy_exec.py:311` on `release4.3` `205db68` (4.3.15, the version in the lab); `qubes/api/admin.py:1344` at `16d5a733`; `from_appvm()`. | Accurate and correctly labelled (7.2, item 14). |
| L56–64 | QSB-047: date and three quotes. | The bulletin text. | Verbatim. |
| L66 | `05-MEDIUM` and `07-MEDIUM` also need a `dom0` action. | The two pages. | Accurate. |
| L70–73 | The objections; the `k2-fable` quote. | `k2-fable.md`, point 9. | Verbatim (7.2, item 10, for the other quote). |
| L79–108 | Trace 09: description and two excerpts. | Trace 09. | Excerpts verbatim and in order; description accurate (7.2, items 15, 20). |
| L112–120 | Trace 41: method and table. | The trace, the runner, the `.cast`. | Accurate (7.2, items 2, 3, 4). |
| L122–178 | Two Trace 41 excerpts; the note on 100% packet loss. | The trace. | Verbatim and in order; 5 start-up lines left out, as stated. |
| L182 | Unit tests; `pylint` 0 warnings; `max-returns`. | Round 2 logs. | Accurate (7.2, item 18). |
| L190–214 | Self-check commands. | Read; the same commands ran in Trace 09 without using up the waiting disposables. | Correct for the global default template (7.2, item 12). |
| L232–234 | Verify after mitigation. | Traces 09 and 41. | Accurate. |
| L236–245 | What the fix changes; `git am` on the stack. | The commit's diff; `round2/verify_r2_all.log` (`AM-OK` on both branches); appendix C, build B. | Accurate (7.2, items 8, 9). |
| L247–251 | What Trace 41 ran; freshness. | Appendix B; `git log afb19463..origin/main`. | Accurate except the patch name (7.1, item 2) and 7.2, items 2 and 11. |
| L253–261 | Limits. | — | Accurate; one entry is out of date (7.2, item 20) and the list is incomplete (7.3). |
| L263 and all links | Link targets exist. | `_check/70-anchor-check.log` (74 anchored links, 0 missing); I spot-checked the review, patch, workaround and trace paths. | Accurate, once Trace 41 is copied into `traces/`. |

## 8. The lab, as seen read-only

Nine `dom0` queries through `dom0-exec-locked.sh` between 01:11 and 01:51 UTC: `rpm -q`, `sha256sum`, `rpm -V`, `systemctl is-active` and `is-enabled`, `qvm-features`, `qubes-prefs`, `qvm-prefs`, `qvm-ls`, `qvm-check`, `xl info`, `ls`, `grep`, `journalctl`, and one `rpm -q` inside `sys-firewall` through `qvm-run -p`.

1. **Packages.** `dom0`: `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41`, `qubes-anaconda-addon-4.3.4-1.fc41`, `xen-hypervisor-4.19.6-6.fc41`, kernel `6.18.64-1.qubes.fc41`. `sys-firewall`: `qubes-core-agent-4.3.48-1.fc44`. These match the draft. The six Qubes packages are at the newest tag of their `release4.3` branch (`git ls-remote` today). Xen is one build behind `security-testing`, as the draft says. I did not check the kernel.
2. **The "before" code is genuine upstream code.** The five files' SHA-256 sums in `dom0` today equal Trace 41's "stock" sums and equal `git show v4.3.53:<file>` in the upstream clone.
3. **Clean-up after Trace 41.** The five `.py` files are back, `qubesd` is active and `preload-test-dvm` is gone. `rpm -V qubes-core-dom0` is not clean, though: for exactly these five modules the packaged `*.cpython-313.opt-1.pyc` files are missing and the `*.cpython-313.pyc` files differ. That matches `clear_pyc()` in the Trace 41 runner, which deletes exactly these cache files. Python rebuilds them when needed, so this is harmless, but "byte for byte" is true for the source files only. I changed nothing.
4. **The lab is not a default install for disposables.** `qubes-prefs default_dispvm` is unset and `default-dvm` has no waiting disposable. `dom0` has `preload-dispvm-max 1` and `preload-dispvm-threshold 1500`; `xl info total_memory` is 24575.
5. **First boot (3 December 2026), from the journal.** The installer's Initial Setup ran; the lab's watch script drove it with key presses. It enabled exactly the installer's default set of Salt states for this machine, including the preload pillar, so its choices were left at their defaults. The `disposable-preload` state then set the two `dom0` features (appendix A). The values are what the Salt formula gives for this machine (24575 MiB: 1 and 1500). The same run then reported errors for two templates (`whonix-workstation-18`, `debian-13-xfce`), the task `ConfigureDefaultQubesTask` failed, and the two tasks after it did not run: the journal of that boot has no "Setup networking" and no "Create default DisposableVM" task line, and no `qubes-prefs default-dispvm` call. Those are the tasks that set `clockvm` and the global `default_dispvm`. That explains point 4.

What this adds: the installer's default was seen live for the `dom0` value on a 24 GB machine. What it does not add: a default install where `default-dvm` is actually preloaded through that value.

## 9. What would change this verdict

- Upstream treating this class as a security matter: a `security` label or a statement from the security team on a report of it, or a bulletin for any stale-preload bug.
- A demonstration that a qube can cause the stale state or keep it at will, or that the stale state outlasts the 1 or 2 waiting disposables.

Not enough by themselves: a run on `default-dvm` with the `dom0`-wide value, or a run in which a firewalled qube requests the disposable. Both would close gaps in section 6 and are worth doing for the folder-`02` page. Both would still show the same kind of bug that upstream handled as `#10525`.

## 10. Recommended next steps

I changed nothing outside this file. These are for the orchestrator and the repository owner.

1. Keep `08-MEDIUM` out of the tracker. Record the Fable result for the gate's last item as "no".
2. Copy Trace 41 unchanged into `traces/` and cite it from Advisory 01, Advisory 49 and `WORKAROUNDS.md` section 10 (the draft's fallback, "Set T41" in `MAPPING-EDITS.md`). First fix what those edit blocks share with the draft: 7.2, items 2, 4 and 5 (what exactly was adapted, the third "post-fix check", and whose bug the expiry case is). The slip of 7.1, item 2, is in section 1 of that file.
3. In `05-MEDIUM`, cite Trace 41, step 3, as the first live proof (before any fix) of item 4. Say plainly that the `11319` fix for it is unit-tested, not live, for a disposable.
4. In Advisory 49, section 1: correct the upgrade sentence, and update "neither read it from a live dom0" with the first-boot record of section 8.
5. Add the upstream precedent (`#10525`, pull request 771, 4.3.40) to the folder-`02` page.
6. Add the warning about commit 1 without `11319` (7.3, item 2) to the patch index. If the three-line change is wanted, give it the usual two-model review and a before/after test first.
7. If the owner wants upstream to fix this: an ordinary public issue or pull request that says the fix for `#10525` does not cover firewall rules and tags, with Trace 41 attached. By this repository's own rule it does not meet the bar for contacting the security team. The decision is the owner's.
8. Optional live runs for the folder-`02` page: `default_dispvm` set to `default-dvm` with the `dom0`-wide value; the disposable requested by a firewalled qube through `qubes.OpenURL`; a request after the fix with an unchanged template; the published stack (`11318`, `11319`, commit 1); and a new waiting disposable requested after a temporary rule has ended.
9. Lab hygiene, for whoever owns the lab: the missing cache files (section 8, point 3) and the unset `default_dispvm`.

## Appendix A. Evidence excerpts

**A1. Lab first boot** (`journalctl -b -3`, process `org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3934]`; `dom0` time is UTC):

```text
Dec 03 00:47:55 dom0 systemd[1]: Starting initial-setup.service - Initial Setup configuration program...
Dec 03 01:12:57 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3934]: INFO:anaconda.modules.common.task.task:Executing qubes configuration
Dec 03 01:13:07 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3934]: INFO:program:Running... qubesctl top.enable qvm.default-dispvm
Dec 03 01:13:11 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3934]: INFO:program:Running... qubesctl top.enable qvm.disposable-preload pillar=True
Dec 03 01:13:23 dom0 org.fedoraproject.Anaconda.Addons.QubesInitialSetup[3934]: INFO:program:Running... qubesctl --all state.highstate
```

From the output of that `state.highstate` (same process, `journalctl -o cat`):

```text
          ID: disposable-preload
    Function: qvm.vm
        Name: dom0
      Result: True
     Comment: ====== ['features'] ======
     Started: 01:13:31.786100
    Duration: 37.278 ms
     Changes:
              ----------
              qvm.features:
                  ----------
                  qvm.features:
                      ----------
                      preload-dispvm-max:
                          ----------
                          new:
                              1
                          old:
                              None
                      preload-dispvm-threshold:
                          ----------
                          new:
                              1500
```

```text
whonix-workstation-18: ERROR (exception Bad magic number for file header)
debian-13-xfce: ERROR (exception Overlapped entries: 'EGG-INFO/PKG-INFO' (possible zip bomb))
ERROR:anaconda.modules.common.task.task:Thread AnaTaskThread-ConfigureDefaultQubesTask-1 has failed: Traceback (most recent call last):
```

Task lines of that process, in order: "Setup up default kernel", "Setup up default storage pool", four "Install template …" lines, "Setting up default pool", "Setup up administration VM (dom0)", "Setup default template", "Executing qubes configuration" (01:12:57), then the failure at 01:14:03. There is no later task line, and `grep -c "qubes-prefs default-dispvm"` on that boot's journal gives 0.

**A2. In-place upgrade** (`qubes-dist-upgrade`, head `2e50777`, `scripts/qubes-dist-upgrade-r4.3.sh:611-617`):

```text
        if [ "$(xl info total_memory)" -ge 15000 ]; then
            echo "--> (STAGE 5) Enabling disposable qubes preloading"
            qubesctl top.enable qvm.disposable-preload pillar=True
            qubesctl state.apply qvm.disposable-preload
        else
            echo "--> (STAGE 5) Preloading disposable qubes skipped (below 15GB RAM)"
        fi
```

**A3. Upstream facts** (GitHub API, 6 December 2026):

```text
qubes-issues 10525  closed (completed, 2026-01-13, by marmarek)  type: Feature
                    labels: C: core, P: default, pr submitted     label history: no "security"
                    fixed by qubes-core-admin pull request 771, commit f03fe7bc (in v4.3.40, not in v4.3.39)
                    "firewall", "tag", "security": 0 mentions in the issue, its 6 comments,
                    the pull request's 17 comments and its 9 reviews
qubes-issues 11316  labels include: security
qubes-issues 11317  labels include: security
qubes-issues 11318  open   C: core, P: default, needs diagnosis, C: networking, affects-4.3
qubes-issues 11319  open   C: core, P: default, needs diagnosis, affects-4.3
qubes-issues 11320  open   P: default, needs diagnosis, C: networking, affects-4.3
qubes-issues 11321  open   P: default, needs diagnosis, C: networking, affects-4.3
qubes-core-admin    release4.3 = 16d5a733 (v4.3.53)   main = 99478535f5
                    on both: no firewall or tag comparison in is_preload_outdated(),
                    no firewall-changed handler, no clone-properties handler
```

**A4. Trace 41 timing** (from the `.cast`; seconds from the start at 23:52:27 UTC):

```text
step 2 (before the fix)   request  54.9   answer  56.2   ( 1.3 s, waiting disposable disp8953)   4 packets
step 3 (before the fix)   request 171.7   answer 174.6   ( 2.9 s, waiting disposable disp5976)   4 packets
step 6 (after the fix)    request 243.3   answer 284.2   (40.9 s, cold start disp9800)           0 packets
step 7 (after the fix)    request 398.5   answer 439.2   (40.7 s, cold start disp583)            0 packets
step 8 (after the fix)    request 453.1   answer 495.6   (42.5 s, cold start disp990)            0 packets
step 6: step begins 238.6, "preload-dispvm feature immediately after tightening: ''" at 242.6
```

## Appendix B. Commit 1 applied again to the stock files (in memory)

`patch -o -` of each per-file part of `work-t41/commit1-p602.patch` on `work-t41/orig/`, output hashed and compared with `work-t41/patched/` (the files Trace 41 installed; their sums equal the trace's "Patched SHA256SUMS"):

```text
qubes/ext/audio.py           applies cleanly                                         IDENTICAL to installed
qubes/ext/gui.py             applies cleanly                                         IDENTICAL to installed
qubes/vm/mix/dvmtemplate.py  applies cleanly                                         IDENTICAL to installed
qubes/vm/dispvm.py           Hunk #5 succeeded at 513 with fuzz 2.
                             Hunk #6 succeeded at 877 (offset -21 lines).            IDENTICAL to installed
qubes/firewall.py            Hunk #2 succeeded at 509 with fuzz 1.
                             Hunk #3 FAILED at 523.
                             Hunk #4 succeeded at 525 with fuzz 2 (offset -67 lines).
                             Hunk #5 succeeded at 593 with fuzz 2 (offset -72 lines). DIFFERS from installed:
     def _expire_rules(self):
         """Function called to reload expired rules"""
+        if not os.path.exists(self.vm.dir_path):
+            return
         self.load()
```

This confirms `_check/t41-patch/RESULT.txt`.

## Appendix C. Unit runs for the regression in 7.3, item 2

Real `qubes` classes, with the tree's own `test-packages` stubs plus the `qubesdb` stub and the `qrexec` module from `verify-fable-p6` (read only, no bytecode written), Python 3.12 from `stage-py-net/venv-fc41`, and an offline store in a temporary directory in RAM; nothing was kept. An offline store arms no timers, so the run waits until the deadline has passed and then calls the timer's function itself. Build S is `git archive v4.3.53`. Build A is S plus the five files from `work-t41/patched/`. Build B is S plus the `11318` and `11319` `release4.3` patches plus commit 1 (all three applied without rejects). "X" adds three lines to `Firewall.clone()`. The expiry step calls what the build's own timer calls (`_expire_rules()` on S and A, `_on_expire_timer()` on B). Values are the result of `is_preload_outdated()`, except in case E7.

| Case | S: stock | A: stock + Trace 41 files | B: stock + `11318` + `11319` + commit 1 | AX and BX |
|---|---|---|---|---|
| E0: new waiting disposable, template unchanged | `{}` | `{}` | `{}` | `{}` |
| E3: template set to `drop` | not noticed; stays in the list | removed from the list at once | removed from the list at once | not run |
| E1: temporary rule on the template ends, **then** a new waiting disposable is created | `{}` | **`{'firewall': ['expired']}`** | `{}` | `{}` |
| E5: template holds a rule that was already expired when saved; new waiting disposable | not run | `{'firewall': ['expired']}` | **`{'firewall': ['expired']}`** | `{}` |
| E6: waiting disposable created inside the window, checked after the deadline (the case commit 1 is meant to catch) | not run | `{'firewall': ['expired']}` | `{'firewall': ['expired']}` | `{'firewall': ['expired']}` |
| E4: after E1, the template's rules are saved again; new waiting disposable | `{}` | `{}` | `{}` | not run |
| E7: as E1, then the real `request_preload()` for three new waiting disposables in a row (refill and clean-up calls stubbed) | not run | **nothing handed out, 3 of 3 thrown away** | the first one is handed out | not run |

In E1 on builds S and A the template's rules in memory after the timer were `accept` (expired) and `drop`, while the listed rules were only `action=drop`. On build B they were only `drop`.

The three lines (proposal, see 7.3, item 2):

```diff
         rules = []
         for rule in other.rules:
+            if rule.expire and rule.expire.expired:
+                # already inert in the source; do not carry it over
+                continue
             # Rule constructor require some action, will be overwritten by
             # clone_properties below
             new_rule = Rule(action="drop")
```

## Appendix D. Limits of this review

- I did not run anything new in the live lab beyond the read-only queries. The regression in 7.3, item 2, is a unit result.
- I could not check the lab of 30 November (Trace 09); its run directory is not on this host.
- I did not re-run the cross-signoff tests; I read their logs and scripts.
- I read the upstream tracker through the public GitHub API without logging in. Label and comment data are as of 6 December 2026, about 01:00–01:45 UTC.
- I did not read the other placement review (`verify-carbon-p6-2-placement/`).
