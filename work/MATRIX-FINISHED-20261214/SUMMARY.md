# MATRIX-FINISHED-20261214: twelve "Finished" notes for the status room

`notes.md` holds the twelve notes in the order of the brief, separated by lines containing only `=====`. Each is one paragraph with no heading, list, bold or model name, and starts with what was audited, so the posting tool's `[agent] **Finished:**` prefix reads on into it. Nothing was posted, pushed or mailed. No subagent was started and no other lane's file was changed.

## What the orchestrator should know before posting

1. Style check. With the checker's default repository (QubesOS) every note has one FAIL, `disclosure`: a GitHub comment on QubesOS must end with `Written with AI assistance (<steps and models>).`. I did not add that line. The brief forbids model names in the notes and asks for one paragraph, the notes go to our own Matrix room and not to a QubesOS repository, and the `[agent]` prefix is the disclosure there. So the notes are checked with `--kind reply --repo faycalbaklouti/qubes-os-security-lab` (our tracker, where that comment rule doesn't apply): 0 failures and 0 warnings for all twelve. As a cross-check, each note with the trailer appended passes the default check with 0 failures and 0 warnings, so the trailer is the only thing the default run objects to. If you want the trailer in the room after all, the line is `Written with AI assistance (text by Claude Fable 5.2).`
2. Length. The notes have 79 to 97 words (mean 92). The brief says at most about 90. The 19-word sentence about the non-security stop is in every note as required, and I kept the attacker, the precondition and the limit of what was shown instead of cutting to 90.
3. Note 1 is time-bound: it says the #11407 correction and the #255 revision come after 20:46 UTC on 14 Dec. If it is posted after they went out, change that sentence to the past tense.
4. No submission council round was run. The brief asks for the style check only, and the standing rule puts Matrix status notes under the description skill's D0 checks.
5. I have no access to the room, so I could not check what was already posted there. The tool refuses exact repeats; an earlier "Finished" note for one of these audits would need a manual look.

## Where the notes differ from the brief's routing or wording

- "Two reviewers from different model families". Seven audits (1, 4, 5, 7, 9, 10, 12) have one finder lane and one verifier lane in another family, so those notes say "A second model family confirmed". Four (3, 6, 8, 11) have a verifier and a separate cross-family review, so they say "Reviewers from two model families". Note 2 says "Two reviews across two model families" because the verifier lane itself ran on two families (Opus 5.5 and Gemini 4 Neon) and the cross-family review on Opus 5.5.
- Note 8 (qubes-builderv2 and CI). Only the openQA finding has a second family (the PR review on Opus 5.5). The two qubes-builderv2 bugs were found and verified by the same family (Gemini 4 Neon; the assigned Fable verifier declined), so the note attributes only the security finding to two families and reports the two bugs as found by the audit.
- Note 6 (qubes-mcp). The verifier queued finding 01 as sec:mid; the cross-family review lowered it to sec:low and rated the anonymity-gate half (01b) non-security. The note follows the review: three low-priority security problems, three non-security results (03, 05, 01b). This matches the brief.
- Note 10 (docs and forum guides). The verifier queued two items for finding 01: the Salt formula PR and a qubes-doc PR held until 19 Dec 18:00 UTC. The note names only the Salt formula fix, as the brief does; the writer lane decides whether a doc change is still needed.
- Note 11 (community tools). The cross-family review says one issue naming both files would be quieter than two. The brief says two reports. The note says "Reports to slchris/qubes-salt-config and slchris/qubes-air are being prepared" and gives no number.
- Note 12 (OpenBSD). The verifier's route is "issue / private security report (per SECURITY.md)". The note says "One report to the project".
- Note 4 (dom0's Fedora base). The queue item has `not_before` 18:00 UTC on 14 Dec, but at 16:17 UTC the patch lane had no patch yet, so the note gives no time.
- Note 3 (VirtIO-GPU). The note says "shown in a test harness" because the review states that no real AMD GPU and no QEMU run were used.

## Per note: sources and style-check result

Paths are under `/srv/qubes-lab/runs/completion-20261212/` on the lab host. Quotes are shortened with `...` and otherwise copied from the source. "Check" is the result of `style-check --kind reply --repo faycalbaklouti/qubes-os-security-lab` on the final note; the default-repository run adds the one `disclosure` FAIL described above.

### 1. Cards and devices in dom0 (95 words)

Sources, `EXP-U32-ver/SUMMARY.md` and `verifier-notes-for-writer.md`:
- "EXP-U32-01: PCI SD card reader path to `QubesOS/qubes-issues#11407` ... | **confirmed** (AEM sub-claim refuted/corrected; ...) ... | `sec:mid` ... | `issue-edit` (or comment) on our open `QubesOS/qubes-issues#11407`, coordinated with `REV-255-UKI-revision.json` (`not_before: 2026-12-14T20:46:00Z`); no new issue"
- "EXP-U32-02 ... **confirmed (technical) / downgraded (routing)** — hardening only, no confidentiality/integrity break in running dom0 | ... `bug:low` ... | **tracker only**"
- "EXP-U32-03 ... **confirmed** (reliability / DoS only) ... | **tracker only**"
- "A compromised AppVM to which the user attaches an SD card in the built-in PCI SD reader via `qvm-block attach` ..., writing an unencrypted `qubes_dom0` LVM volume group onto the card"
- "both executed the card's `/sbin/init` as dom0 PID 1"
- "Anti Evil Maid (AEM) claim in EXP-U32 (and `#11407`) is overstated"
- "Verifier: `ai-gateway/gemini/gemini-4-neon` ..., separate model family from finder `EXP-U32` (`anthropic/claude-opus-5-5` ...)"
- Queue: `JUDGE-QUEUE/items/EXP-U32-ver-11407-sd-card.json` and `REV-255-UKI-revision.json`, both `"not_before": "2026-12-14T20:46:00Z"`.

Check: 0 failures, 0 warnings. INFO S2 (two long subjects): kept, each names the thing the sentence is about.

### 2. Windows qubes (94 words)

Sources, `EXP-U33-XFAM/VERDICTS.md` and `SUMMARY.md`, `EXP-U33-ver/SUMMARY.md`:
- "XFAM: 1 confirmed, 9 downgraded, 1 refuted, 0 duplicate"
- "A compromised qube that provides a block device to a Windows qube receives pages of unrelated Windows guest memory. This was shown live twice with the stock QWT 4.3.0-1 driver, with zero leaked in the control and patched runs."
- "Shown live on bare-metal Qubes OS 4.3.2 (Xen 4.19.6, KSM off) with Windows 11, stock QWT 4.3.0-1 and Driver Verifier off"
- "Next step: a Fable writer lane writes a plain win-pv-devel bug report that describes the fix shape, followed by a short public qubes-issues ticket `[sec:mid]` that links to it."
- "it puts the security grounds first, then the workaround (don't attach block devices from less trusted qubes to Windows qubes) and a link to the upstream report"
- Model mix table in `EXP-U33-XFAM/SUMMARY.md`: finder mostly Gemini 4 Neon and Carbon; verifier Opus 5.5 (90 messages) and Gemini 4 Neon (80); cross-family review all Opus 5.5.

Check: 0 failures, 0 warnings. INFO S2 (long subject), S3 ("being written"): kept, the writer is our own lane and naming it would add an internal name.

### 3. VirtIO-GPU and Wayland (96 words)

Sources, `EXP-U35-XFAM/VERDICTS.md` and `SUMMARY.md`, `JUDGE-QUEUE/held/EXP-U35-ver-virglrenderer-amdgpu-blob-size.md`:
- "XFAM: 1 confirmed, 5 downgraded, 0 refuted, 2 duplicate"
- "F07 holds. It is a security fix for upstream virglrenderer, tagged `[sec:mid]`, and Qubes OS is not affected."
- "A guest VM given an amdgpu DRM native context." and "A guest can make virglrenderer map, report and unmap a different length than the buffer it actually maps."
- "passed three arms on 1.3.0 and main in both lanes, at harness tier" and "Not shown: a real AMD GPU, or a QEMU run."
- F06: "The security content is already fixed upstream"; F05b: "Duplicate of the open upstream MR !1651"
- Held note: "Posting needs a gitlab.freedesktop.org account, which we don't have; ... nothing goes upstream until they decide. The fix and proof stay in the tracker."

Check: 0 failures, 0 warnings. INFO S2 (long subject): kept.

### 4. dom0's Fedora base (95 words)

Sources, `EXP-U38-ver/SUMMARY.md`:
- "`EXP-U38-01` ... | **confirmed** ... | `sec:mid` | **PR** on `QubesOS/qubes-manager`"
- "A compromised UpdateVM (`sys-firewall` by default, untrusted by design) controls the `description` field" and "a compromised backup target or source qube (such as `sys-usb`) controls stderr quoted into `BackupVMsWindow`"
- "Selecting `u38v-svg` decoded and rendered the UpdateVM's SVG inside the Template Manager pane; ... crashed `/usr/bin/qvm-template-gui` immediately with **`SIGSEGV` (`crashed_rc=139` ..."
- "**Not demonstrated:** Arbitrary code execution"
- "`EXP-U38-02` ... **confirmed (duplicate / DoS-only; ...)** ... **tracker only**"
- "`EXP-U38-03` ... **confirmed for EOL base & coverage spot-checks; refuted for OpenSSL `CVE-2026-22796` / `CVE-2026-45447` note**"
- "**`EXP-U38` author model:** `anthropic/claude-opus-5-5`"; verifier on Gemini 4 Neon and Carbon.
- The patch lane's brief (aws2, `EXP-U38-FABLE-PATCH/prompt.md`): "Write the final patch for the confirmed security finding EXP-U38-01 in QubesOS/qubes-manager".

Check: 0 failures, 0 warnings. INFO S3 ("wasn't shown", "being written"): kept.

### 5. Debian, minimal and GNOME templates (79 words)

Sources, `EXP-U40-ver/SUMMARY.md`:
- Verdict table: `EXP-U40-01` confirmed `[bug:low]`, `EXP-U40-02` "**downgraded** (sub-claims 1 & 2 confirmed; sub-claim 3 **refuted**)", `EXP-U40-03` confirmed `[bug:low]`, `EXP-U40-04` confirmed `[bug:low]`, all "tracker only".
- "Sub-claim 3 (\"On Debian 13 with GNOME Software 48.3 its quit-on-close hook never attaches ...\") — REFUTED" and "`with_stock_plugin_STATE=EXITED`"
- "None. Zero security findings were confirmed; non-security submissions are stopped (14 Dec decision)."
- "**Finder lane (`EXP-U40`)**: `anthropic/claude-opus-5-5` ... **Verifier lane (`EXP-U40-ver`)**: `ai-gateway/gemini/gemini-4-neon`"

Check: 0 failures, 0 warnings. INFO W7 ("It refuted"): kept, the subject is the family named in the sentence before.

### 6. qubes-mcp (90 words)

Sources, `EXP-U43-XFAM/VERDICTS.md` and `SUMMARY.md`, `JUDGE-QUEUE/held/EXP-U43-ver-qubes-mcp-menu-items-issue.md`:
- "XFAM: 5 confirmed, 1 downgraded, 0 refuted, 0 duplicate"
- "Findings 01, 02 and 04 hold as security issues at low priority. Findings 03 and 05 stay `bug:low`. One sub-claim is downgraded: the anonymity-gate half of finding 01."
- 01a: "Real bypass of the operator-owned lead firewall (policy A8) under the project's own rules, shown live twice."
- 02: "A compromised hub or lead re-tints any existing PNG the dom0 user can write, in place, including another qube's menu icons outside AI space."
- 04: "The hub, leads and workers can test guessed names with no dialog on a miss"
- "On bare-metal Qubes OS 4.3.2 (two hosts, KSM off)"
- Held note: "Superseded by the Fable-written texts of writer lane COMMUNITY-SEC-DRAFT, which post-only judge JQ-COMMUNITY-SEC posts after its duplicate and channel checks."

Check: 0 failures, 0 warnings. INFO S3 ("were shown", "being prepared"): kept.

### 7. CTAP and U2F proxy (94 words)

Sources, `EXP-U44-ver/SUMMARY.md`:
- Verdict table: `EXP-U44-01` "**downgraded** (technically confirmed live; downgraded from Medium to non-security `bug:low` ...)", `EXP-U44-02`, `-03`, `-04` "**confirmed**", all `bug:low`, all "tracker only".
- "`EXP-U44-01` ClientPIN subcommand filtering is a **duplicate of** open, `@piotrbartman`-approved upstream PR https://github.com/QubesOS/qubes-app-u2f/pull/44 (for https://github.com/QubesOS/qubes-issues/issues/11131), where `@andrewdavidwong` removed the `security` label (\"applies only to the security of Qubes OS, whereas this is only about the security of external hardware keys\")"
- "`EXP-U44-01` unbounded `stdin` read ... is a DoS-only bug in `sys-usb` from an already-permitted qube"
- "`EXP-U44-02`, `EXP-U44-03`, and `EXP-U44-04` are functional, reliability, or policy-hygiene bugs (`bug:low`)."
- "All clean isolation claims in `EXP-U44/covered-clean.md` ... held under independent verification"
- "Independent verifier model: `ai-gateway/gemini/gemini-4-neon` ...; audit lane `EXP-U44` ran on `anthropic/claude-opus-5-5`"

Check: 0 failures, 0 warnings. INFO S3 ("is left"): kept.

### 8. qubes-builderv2 job graph and CI (93 words)

Sources, `EXP-U46-PR-REVIEW/SUMMARY.md`, `EXP-U46-ver/SUMMARY.md`:
- "`VERDICT: confirmed [sec:low] ready`. Reviewer: Claude Opus 5.5, the independent family. The finder and the verifier both ran on Gemini 4 Neon."
- "When a maintainer comments `openQArun`, a pull request's GitLab archive can make the openQA trigger API move files the service can write into the public asset directory, and publish symlinks to server files. It is a security bug in the project's test server, not in Qubes OS, and its priority is low."
- "No effect on Qubes users or signed packages. Production layout unverified."
- Verifier: "real `openQA` + `apache2` + `openqa-cli` in openSUSE Leap 15.6 container" and "**Not verified:** live `openqa.qubes-os.org` host permissions/proxy options"
- "EXP-U46-02 ... **confirmed** (non-security ...) ... tracker only" and "EXP-U46-03 ... **confirmed** (non-security) ... tracker only"
- The writer lane's brief (aws2, `EXP-U46-FABLE-PR/prompt.md`): "Write the final patch and pull request text for our security fix to QubesOS/openqa-tests-qubesos".

Check: 0 failures, 0 warnings. INFO S3 ("was started", "being written"): kept.

### 9. ZFS storage pool (97 words)

Sources, `EXP-U49-ver/SUMMARY.md`, the writer lane's brief (aws2, `EXP-U49-02-FABLE/prompt.md`):
- "02. `zpool import` in dom0 scans qube volumes; `zpool import -a` imports and mounts a pool a qube wrote | Confirmed, and broader than reported ... Preconditions: ZFS installed in dom0 and the user running `zpool import -a`. Shown: dom0 code execution ... | sec:mid"
- "The attacker is any compromised qube, with nothing more than write access to its own private volume."
- "01 ... Downgraded ... bug:low | Tracker note only"; "03 ... Duplicate of [QubesOS/qubes-issues#11413]"; "04 ... bug:low | Tracker note only"; "05 ... bug:low | Tracker note only"
- "Every step of this verification ran on anthropic/claude-opus-5-5 ... The finder lane EXP-U49 ran mostly on Gemini"
- Brief: "a new issue on QubesOS/qubes-issues ..., plus a fix PR in the repository that owns the fix if a small tested fix is feasible"

Check: 0 failures, 0 warnings. INFO S2 (long subject), S3 ("being written"): kept.

### 10. Doc recipes and forum guides (95 words)

Sources, `EXP-U51-ver/SUMMARY.md`:
- "`EXP-U51-01` ... **confirmed and strengthened** ... `sec:low` ... owning-layer PR to `QubesOS/qubes-mgmt-salt-dom0-virtual-machines` and revised doc PR to `QubesOS/qubes-doc`"
- "**Boundary crossed:** Limited GUI domain (`admin-global-permissions: 'ro'` ..., or `admin-global-permissions` disabled ...) to `dom0` global write Admin API"
- "**1A (`rwx -> ro`):** `qubesctl state.highstate` exited `rc=0` while leaving all 3 `sys-gui` lines in `/etc/qubes/policy.d/include/admin-global-rwx`. Live calls from `sys-gui` created `created-by-gui` in `dom0`"
- "`EXP-U51-03` ... **downgraded** *(default-install claim **refuted** ...)*"
- "**Findings 02, 04, 05, 06, 07, 08, 09, 10:** All factually confirmed ... all stay **tracker only**"
- "`EXP-U51` (which ran 100% on `anthropic/claude-opus-5-5` ...) ... this lane ... **`ai-gateway/gemini/gemini-4-neon`**"

Check: 0 failures, 0 warnings. INFO S2 (long subject), S3 ("being written"): kept.

### 11. Community tools (96 words)

Sources, `EXP-U52-XFAM/VERDICTS.md` and `SUMMARY.md`:
- "XFAM: 2 confirmed, 5 downgraded, 2 refuted, 2 duplicate"
- "slchris/qubes-salt-config `grpc-policy.sls` (sec:mid) and slchris/qubes-air `30-qubes-air.policy` (sec:low) each keep a rule that lets an allowed local qube call the relay's transport service directly. ... they let a compromised qube skip the dom0 prompt and the per-target grants for RemoteVMs. The qubes-salt-config case is proven end to end with the shipped v0.2.3 binaries. The qubes-air case is proven only up to the relay's SSH transport."
- "Findings 02 to 05 stay tracker-only at bug:low"
- 03b: "Duplicate of EXP-U23-04, our confirmed sec:mid finding"; 04b: "Duplicate of our open unman/shaker#36"
- Model table: finder and verifier analysis on Gemini 4 Neon, cross-family review on Opus 5.5.

Check: 0 failures, 0 warnings. INFO S2 (two long subjects), S3 ("was shown", "being prepared"): kept.

### 12. OpenBSD 8.0 template tester release (82 words)

Sources, `EXP-U54-BSD-GUESTS-ver/SUMMARY.md` and `verdicts.json`:
- "U54-01: OpenBSD 8.0 base userland ships with 0 syspatches installed (9 userland errata missing, 7 security ...) while release says \"errata up to 035\"; statically linked `qubes-img-rgba` and `qubes-set-monitor-layout` also embed unpatched `011_zlib`, `007_xlibs`, and `015_libcasr` permanently | confirmed (and strengthened) | ...; no exploit attempted | `sec:mid`"
- U54-02 to U54-08: each "confirmed", `bug:mid` or `bug:low`, "tracker only".
- "Finder lane `EXP-U54-BSD-GUESTS`: `anthropic/claude-fable-5-2` ... Verifier lane ...: `ai-gateway/gemini/gemini-4-neon`"
- Held note: superseded by the writer lane's text, as for note 6.

Check: 0 failures, 0 warnings. INFO S3 ("was tried", "being prepared"): kept.

## Model record

| Step | Model |
|---|---|
| Reading the briefs, summaries and verdicts | anthropic/claude-fable-5-2 |
| Text of the twelve notes | anthropic/claude-fable-5-2 |
| Style checks and this summary | anthropic/claude-fable-5-2 |

The lane's transcript on aws2 lists only `claude-fable-5-2` for every assistant message, with no refusal and no fallback model. No Gemini model wrote any part.

Skills loaded: qubes-description-quality and clear-human-communication (line in `NOTES.md`). No code was written, so qubes-code-quality was not needed.

## Files

- `notes.md`: the twelve notes.
- `SUMMARY.md`: this file.
- `NOTES.md`: the `skills loaded` line.
- `style-check.log`: the checker's full output for every note, in the three runs described in point 1.
- `STATUS`: written last.
