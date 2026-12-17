# PRIORITY-ENTRY-XEN-F02-20261217: Independent Priority, Ownership, and Routing Judgment for `ENTRY-XEN-20261217` FINDING-02

**Verdict:** `kind=sec:low`, `owner=xen`, `route=a` (patchless bug report by email to `security@xenproject.org` alone; escalate to `QubesOS/qubes-issues` only if the Xen Security Team confirms it will not restrict `@releaseDomain` / `WATCHDEPTH` upstream), `template=none` (if a `[sec:low]` issue is ever filed later on `QubesOS/qubes-issues`, use `"Bug report (Markdown template)"`, i.e., `template=bug`).

**Scope compliance:** No repository code was edited, no issue, PR, comment, or mail was submitted, and no tracker or `JUDGE-QUEUE` file was modified.

---

## 1. Security Grounds (Qubes OS Threat Model and Xen Threat Model)

Directly verified against `/srv/qubes-lab/repos/xen` (`tools/xenstored/core.c:2329-2352`, `tools/xenstored/domain.c:46-48,645-781`, `tools/xenstored/watch.c:83-180,213-270`, `tools/ocaml/xenstored/{store.ml,xenstored.ml}`, `docs/misc/xenstore.txt:246-290`), upstream Xen git refs (`RELEASE-4.22.0`, `RELEASE-4.22.1`, `stable-4.22`, `staging`), `xen-devel` archive (`[PATCH v2 0/4] tools/xenstore: fix issue related to XSA-417`, `msg209434.html`), XSA-115 (`CVE-2020-29480`), QSB-063 (`qubes-secpack/QSBs/qsb-063-2020.txt`), `qubes-vmm-xen` (`main` `9b0525d`, `release4.3` `60777e8`), `qubes-core-vchan-xen` (`866285adb878`), `ENTRY-XEN-20261217`, and `ENTRY-XEN-20261217-ver` (`logs/live-r44-finding02.log`, `logs/live-r43-amd1bm-finding02-control.log`, `logs/xs-ver-r44-watches.log`, `logs/xs-ver-r43.log`).

1. **Attacker and what they control:**
   - **Xen threat model:** A guest administrator (root/kernel) in any unprivileged domU. The guest controls all XenStore wire messages on its shared xenbus ring, including 3-argument depth watches (`XS_WATCH("@releaseDomain", token, "1")`, accepted because `XENSTORE_SERVER_FEATURE_WATCHDEPTH` is enabled for all domains by default in `tools/xenstored/domain.c:46-48`) and exact 2-argument watches (`XS_WATCH("@releaseDomain/<domid>", token)`).
   - **Qubes OS threat model:** Any compromised unprivileged qube (AppVM, HVM, PVH, or disposable). On Qubes OS R4.4, even an unprivileged user (`uid=1000`, group `qubes`) can open `/dev/xen/xenbus` (`crw-rw---- 1 root qubes`, verified live). Although Linux `xenbus_dev_frontend.c` strips the 3rd watch-depth argument from userspace, userspace can register exact 2-argument `@releaseDomain/<domid>` watches plus plain `@releaseDomain`; guest root/kernel bypasses `xenbus_dev_frontend.c` and can register depth=1 `@releaseDomain` directly on the xenbus ring with zero domid guessing.
2. **Boundary crossed:**
   - **Under Qubes OS:** Cross-qube isolation (unprivileged qube -> real-time lifecycle timing and numeric domids of all unrelated qubes on the host, including offline `vault` qubes and transient disposables). `do_check_domain()` (`domain.c:713`) fires `@releaseDomain/<domid>` (`WATCH_DOM`) when any domain shuts down, and `destroy_domain()` (`domain.c:685`) fires both `@releaseDomain` and `@releaseDomain/<domid>` (`WATCH_BOTH`) on destruction. Combined with sequential domid allocation (upstream `xen/common/domid.c` allocates sequentially from `domid_last + 1` until 32,751; Qubes Patch `1011` disables wraparound reuse), an attacker observes exact shutdown/destruction timestamps, total domain churn since boot, consecutive HVM + `-dm` stubdomain pairs, and disposable teardown timing. Qubes previously treated this exact cross-qube lifecycle watch leak as a security issue in **QSB-063** (shipping XSA-115).
   - **Under Xen:** Cross-domain isolation (unprivileged domU -> lifecycle timing and exact numeric `<domid>`s of co-resident domains). In **XSA-115 / CVE-2020-29480** (2020-12-15), the Xen Security Team classified unprivileged special watches as a vulnerability (*"A guest administrator can also use the special watches, which will cause a notification every time a domain is created and destroyed... might be commercially interesting or might make other attacks easier"*), and Juergen Gross restricted `@releaseDomain` to privileged callers in `190ddd3403` (*"as they allow to gain information about presence of other guests on the host"*). Crucially, when Juergen Gross later opened `@releaseDomain` to `DOMID_ANY` in April 2026 (`258263a4fb`, part of `[PATCH v2 0/4] tools/xenstore: fix issue related to XSA-417`, `https://www.mail-archive.com/xen-devel@lists.xenproject.org/msg209434.html`), his security rationale explicitly claimed:
     > *"This doesn't open a security hole, as the only knowledge which can by gathered from that change is that a domain is gone, not that a domain with a specific domid is existing."*
     That premise is **contradicted by `8032c10dbb` (`WATCHDEPTH`) + `258263a4fb`**: with `XENSTORE_SERVER_FEATURE_WATCHDEPTH` on by default, an unprivileged guest registering `XS_WATCH("@releaseDomain", tok, "1")` (or exact `@releaseDomain/<domid>`) DOES learn specific `<domid>`s of unrelated domains the moment they shut down (before destruction completes) and again on destruction. Furthermore, `docs/misc/xenstore.txt:280-282` still states `<wspecial>` events are restricted to privileged callers or explicitly `SET_PERMS`-enabled domains, and `oxenstored` (`tools/ocaml/xenstored/xenstored.ml:419`) still keeps `@releaseDomain` dom0-only.
   - **What is NOT crossed:** No qube names, XenStore values, VM UUIDs, device paths, or guest memory leak, and `@introduceDomain` remains `n0` (dom0-only). Impact is strictly narrower than the full root-watch side of XSA-115.
3. **Precondition:**
   - **Upstream Xen:** Any host running **released Xen 4.22.0 or 4.22.1** (or `stable-4.22` / `staging`) with the **C `xenstored` daemon** (`SUPPORT.md`: `Status: Supported`, `Security-Support-Until: 2031-07-30`). Hosts running `oxenstored` or Xen `<= 4.21` are unaffected.
   - **Qubes OS:** Default **unreleased Qubes OS R4.4** (`qubes-vmm-xen` `main` `4.22.0-1`, `%define build_ocaml 0`, running C `/usr/sbin/xenstored`). **Zero shipped Qubes OS releases** are affected (R4.3 uses Xen `4.19.6`, confirmed unaffected). Inside R4.4, no opt-in feature, PCI passthrough, or user action is required.
4. **What was shown (and honest limits):**
   - **Live nested Qubes OS R4.4** (`4.4.1 Rdevel`, `xen-hypervisor-4.22.0-1.18`, `xen-runtime-4.22.0-1.18`, stock `/usr/sbin/xenstored`, dom0 `ksm_run=0`, `logs/live-r44-finding02.log`): stock dom0 `@releaseDomain` perms are `n0 r32757` (`DOMID_ANY` read; `@introduceDomain` is `n0`). Normal user in `untrusted` (domid 8) read `n0|r32757|` via `/dev/xen/xenbus` and received live `@releaseDomain/9` and plain `@releaseDomain` events when unrelated offline `vault` (domid 9, `netvm=none`) shut down (`21:37:43Z`), and `@releaseDomain/10` + plain `@releaseDomain` when `work` (domid 10) shut down (`21:38:17Z-18Z`). After dom0 ran `XS_SET_PERMS(@releaseDomain, n0)`, restarting and shutting down `vault` (domid 11) produced **0** `@releaseDomain/11` events, while qrexec/vchan checks on `vault` and `untrusted` continued working.
   - **Live bare-metal Qubes OS 4.3.2 control** (`amd1bm`, Xen `4.19.6-9`, `ksm_run=0`, `logs/live-r43-amd1bm-finding02-control.log`): `@releaseDomain` is `n0`, guest `XS_GET_PERMS` returns `EACCES`, and victim shutdown produces 0 events.
   - **Source-bound ASan/UBSan harness** on unmodified `RELEASE-4.19.6` vs `RELEASE-4.22.0` `tools/xenstored` (`logs/xs-ver-r44-watches.log`, `logs/xs-ver-r43.log`): proves raw-ring 3-argument `XS_WATCH("@releaseDomain", "tok1_depth1", "1")` from unprivileged `dom10` receives `@releaseDomain/20` on `dom20` shutdown and destruction without pre-registering domid 20 (R4.3 rejects depth=1 with `EINVAL` and delivers 0 events on plain watch); dom0 `XS_SET_PERMS(@releaseDomain, n0)` stops events for `dom30`.
   - **Limits and verification gap:** Both finder (`ENTRY-XEN-20261217` R21-R26 fallback) and verifier (`ENTRY-XEN-20261217-ver`) ran on Google Gemini (`gemini-4-neon`/`gemini-4-carbon`), and this priority judge is also `gemini-4-neon`. A **non-Gemini (Claude or GPT) cross-family verification** is still required before submission. Runtime `n0` was tested as a stand-in rather than a rebuilt RPM package, and R4.4 ran in a nested VM rather than bare metal.

---

## 2. Kind and Priority: `[sec:low]`

- **Why NOT `[sec:mid]`:** The exposure is limited to numeric domids and shutdown/destruction timestamps — no qube names, XenStore values, UUIDs, creation events, or memory/integrity impact. Even full XSA-115 was rated by the Xen Security Team and QSB-063 as *"non-sensitive domain and device lifecycle events"*. In Qubes OS, zero shipped releases are affected (R4.4 is unreleased).
- **Why `[sec:low]` and NOT `[bug:low]`:**
  1. Under `~/.omo/agent/AGENTS.md` rule 7b (*"Kind follows demonstrated impact, not support status"*), `sec` vs `bug` is decided strictly from the four grounds under the project's threat model; low severity and unreleased Qubes status lower priority to `low`, not kind to `bug`.
  2. Both upstream Xen (**XSA-115 / CVE-2020-29480**, `190ddd3403`) and Qubes OS (**QSB-063**) explicitly classified unprivileged `@releaseDomain` watch disclosure as a security boundary issue.
  3. Although upstream Xen's Security Team intentionally allowed `@releaseDomain` for all domains in April 2026 (`msg209434.html`), their stated security rationale assumed guests would NOT learn specific domids — an assumption directly broken by `8032c10dbb` (`WATCHDEPTH`) + `258263a4fb`, which also diverges from `docs/misc/xenstore.txt:280-282` and `oxenstored`.
  4. Rating it `[sec:low]` avoids overclaiming while accurately flagging a live-proven cross-domain/cross-qube metadata regression of an XSA-115 / QSB-063 protection.

---

## 3. Code Ownership: `owner=xen`

This is **100% unmodified upstream Xen code**, already shipped in **released, security-supported upstream Xen versions**:

- **Introducing commit:** Upstream Xen commit **`258263a4fb8fa3e46800ff903cf1c65fa0538bac`** (*"tools/xenstored: allow `@releaseDomain` watch for all domains"*, Author: Juergen Gross, authored 2026-04-29, committed 2026-05-21, `Reviewed-by: Jason Andryuk`, `Release-Acked-by: Oleksii Kurochko`), interacting with upstream commit **`8032c10dbb102f61e13ed34896bf684a47d319e2`** (*"tools/xenstored: expand special watch handling with depth feature"*, 2026-04-21) and default `XENSTORE_SERVER_FEATURE_WATCHDEPTH` in `tools/xenstored/domain.c:46-48`.
- **Released upstream Xen versions affected (verified directly on upstream `xenbits.xen.org` / `gitlab.com/xen-project/xen`):**
  - **`RELEASE-4.22.0`** (`d45d5687f144`, released **2026-07-30**; `SUPPORT.md`: `C xenstored daemon: Status: Supported`, `Security-Support-Until: 2031-07-30`)
  - **`RELEASE-4.22.1`** (`097059df47db`)
  - **`stable-4.22`** (`59e7e3917930`) and **`staging`** (`5ff7769ab68d`, 4.23-dev)
  - **Unaffected:** Xen `<= 4.21.x` (including Xen `4.19.6` in Qubes R4.3) and `oxenstored` (`tools/ocaml/xenstored/xenstored.ml:419` remains dom0-only).
- **Qubes OS relationship (inheritor, not author):**
  - `qubes-vmm-xen` carries **zero patches** to `tools/xenstored/` on both `release4.3` and `main`. `qubes-vmm-xen` `main` (`9b0525d`) packages upstream `4.22.0-1` (commits `735109b`, `d247ff0`) with `%define build_ocaml 0` (`xen.spec.in:4`), so Qubes R4.4 inherits C `xenstored` verbatim.
  - Qubes's `/dev/xen/xenbus` `0660 root:qubes` permissions (`#9717`) and Patch `1011` (no domid reuse) make exploitation slightly easier from non-root guest userspace, but neither is the root cause: a guest kernel on stock upstream Xen 4.22 needs neither, because raw-ring 3-arg `XS_WATCH("@releaseDomain", tok, "1")` delivers every dying `<domid>` directly.
  - `qubes-core-vchan-xen` commit `866285adb878` (2026-11-28, PR `#48`) adds `@releaseDomain/<domid>` watching for Xen `>= 4.22` with the comment (`vchan/io.c:93,339`) *"Only privileged callers get that event; elsewhere nothing changes"* — confirming Qubes is an unwitting downstream inheritor, not requesting world-readable `@releaseDomain`.

---

## 4. Routing Decision: Route `(a)` (`security@xenproject.org` Alone)

**Recommendation:** **Route `(a)`** — send **one patchless security bug report to `security@xenproject.org` alone** (no `Cc:`, no inline/attached patch or diff per Stefano Stabellini's 15 Dec Xen DCO rule, explicit "no embargo" statement + link to published public proof page). Do **not** open a `QubesOS/qubes-issues` issue now.

**Conditional follow-up rule:** If `security@xenproject.org` replies that `258263a4fb` + `WATCHDEPTH` exposing unrelated `<domid>`s is intended upstream behavior and will **not** be restricted in Xen 4.22.x / 4.23, **then** open a concise `[sec:low]` issue on `QubesOS/qubes-issues` citing Xen's explicit upstream wontfix disposition, QSB-063, and `qubes-core-vchan-xen` `866285a` so Qubes maintainers can decide whether to restore `n0` downstream in R4.4.

### Comparison of the four routes

| Route | Verdict | Why chosen / rejected |
|---|---|---|
| **(a) Patchless mail to `security@xenproject.org` alone** | **Recommended** | Matches Xen Security Policy (`security@xenproject.org` for vulnerabilities in released, security-supported Xen `4.22.0`/`4.22.1`), matches **10/10** prior upstream Xen security reports in this audit (`EXP-U39-02/08/09`, `EXP-U56-F01`, `EXP-U67-01`, `EXP-U71-F02`, `S36-S40`), respects `@marmarek`'s explicit steer on `qubes-vmm-xen#229` (*"relevant XSA (and other) patches are pulled via point releases (on devel version, which doesn't have full security support)"*), leverages Invisible Things Lab's membership on the Xen pre-disclosure list, and puts the exact `msg209434.html` vs `WATCHDEPTH` contradiction directly before the code owner (Xen) first. |
| **(b) `QubesOS/qubes-issues` issue alone** | **Reject** | Misroutes a bug in **released, security-supported upstream Xen 4.22.0/4.22.1** (`owner=xen`) to a downstream that carries zero `tools/xenstored/` patches and has not yet shipped R4.4, leaving all non-Qubes Xen 4.22 C `xenstored` users unreported and bypassing Xen's security contact. |
| **(c) Both simultaneously** | **Reject** | Creates premature noise on `QubesOS/qubes-issues` for an unreleased R4.4 devel package (`xen-4.22.0-1`) before upstream Xen has answered whether it will fix `258263a4fb`/`WATCHDEPTH` in a Xen 4.22.x point release. Breaks consistency with every other upstream Xen security finding in `SUBMISSION-GAP-20261217/TABLE.md` (even those crashing shipped Qubes R4.3 went to `security@xenproject.org` alone). Because `watch_mail.py` receives Xen Security Team replies promptly (e.g., `EXP-U71-F02` was answered within 44 minutes on 17 Dec), waiting for Xen's answer avoids wasted Qubes triage if upstream fixes it and yields a far more actionable Qubes issue if upstream declines. |
| **(d) Tracker only until R4.4 preview** | **Reject** | Upstream Xen `4.22.0` and `4.22.1` are **already released** (since 2026-07-30) and security-supported until 2031-07-30, and verified security findings are not withheld in the tracker (`AGENTS.md` rule 7 / 7g / 13-14 Dec standing rules). |

### Why this differs from `PRIORITY-EXP-U70-F01-20261217` (and aligns with earlier `xenstored` / Xen reports)

- **`EXP-U70-F01`** (`QubesOS/qubes-issues#11422`) targeted commit `625da9654a88`, a **Qubes-authored** commit on `QubesOS/linux-next` that **does not exist in upstream Linux**, so `QubesOS/qubes-issues` was the only valid upstream tracker. Here, `258263a4fb` is an **upstream Xen commit** already released in `RELEASE-4.22.0` and `RELEASE-4.22.1`.
- **Earlier `xenstored` reports** (Advisory 26 `M1-XENSTORED-01/02`; Advisory 60 `send_event()` stall, XSA-514 `pad`, `DOMID_ANY` NULL deref): `@marmarek` closed `qubes-vmm-xen#229` on 11 Dec 2026 specifically because Qubes takes upstream Xen / `xenstored` fixes via upstream Xen point releases rather than downstream patches on devel branches. After Stefano Stabellini's 15 Dec DCO clarification (`MAIL-STEFANO-XEN.md`), all verified upstream Xen security reports go to `security@xenproject.org` alone as patchless bug reports (`EXP-U39-02/08/09`, `EXP-U56-F01`, `EXP-U67-01`, `EXP-U71-F02`, `S36-S40`).

---

## 5. Template: `template=none` (Conditional: `template=bug` if Later Escalated)

- **Now (`route=a`):** `template=none` (no GitHub issue is opened).
- **If later escalated to `QubesOS/qubes-issues`** (only if Xen Security Team confirms upstream wontfix, or if the orchestrator overrides to `(b)`/`(c)`): use **`"Bug report (Markdown template)"`** (`template=bug`, `issueTypeId: "IT_kwDOAJvXVc4AEsbi"`), keeping the `[sec:low]` title suffix. Per the orchestrator's 2026-12-17T18:16Z decision on `EXP-U70-F01` (`EXP-U70-F01-ISSUE-WRITER-20261217/ORCHESTRATOR-DECISIONS.md`), `AGENTS.md` rule 7b, and `/srv/qubes-lab/tracker/ops/tools/post_apply.py:48-53` (`qubes_issues_template()`), `"Minor bug report (Markdown template)"` is restricted strictly to `[bug:low]` and `post_apply.py` rejects it for `[sec:low]`. No `@ben-grande` mention is warranted (`qubes-vmm-xen` recent commits are Marek Marczykowski-Górecki, not `ben-grande`, and the bug is not disposable-specific).

---

## 6. Downstream Pre-Submission Gates (Before Sending Mail)

1. **Supersede the verifier's draft queue item:** Do not queue `ENTRY-XEN-20261217-ver/judge-queue/ENTRY-XEN-20261217-ver-r44-releasedomain.json` (`new-issue` on `QubesOS/qubes-issues`); route through a `mail` item to `security@xenproject.org` alone instead.
2. **Mandatory non-Gemini cross-family check:** Because FINDING-02 was found (`ENTRY-XEN-20261217` fallback), verified (`ENTRY-XEN-20261217-ver`), and priority-judged here all on Google Gemini, a **Claude or GPT** lane must independently confirm the technical facts (including the `msg209434.html` vs `WATCHDEPTH` contradiction and `RELEASE-4.22.0`/`4.22.1` check) before submission.
3. **Claude writer lane + council + Claude-only mail judge:**
   - Have a Claude writer (`anthropic/claude-fable-5-1` or `anthropic/claude-opus-5-5`, never Gemini) author the proof `README.md` (consider naming the proof folder `xen__xenstored__422-releasedomain-world-readable` or keeping the staged logs with upstream-first framing, passing `git check-ignore`) and the patchless bug-report mail to `security@xenproject.org`.
   - Ensure the mail: (a) has `To: security@xenproject.org` and empty `Cc:`, (b) contains **no patch, diff, or `Signed-off-by:`**, (c) states immediately that there is **no embargo** and links the published public proof page, (d) leads with the four security grounds under Xen's threat model and explicitly cites `258263a4fb`, `8032c10dbb`, `190ddd3403` (XSA-115), `msg209434.html`'s `"not that a domain with a specific domid is existing"` assumption, `docs/misc/xenstore.txt:280-282`, and `oxenstored` parity, (e) includes both the raw-ring `WATCHDEPTH` (`XS_WATCH("@releaseDomain", tok, "1")`) harness result and the live Xen `4.22.0` reproduction (noting `XS_SET_PERMS(@releaseDomain, n0)` as the immediate mitigation/fix direction in words), and (f) carries the full per-step model disclosure.
   - Pass `qubes-submission-council` (non-Claude critic), `style-check --kind mail --repo xen-project/xen`, proof publication (`publish_and_push.py`), and a Claude-only mail judge.

---

## Models Used and Hosts

| Step | Model |
|---|---|
| Evidence review (`ENTRY-XEN-20261217` `SUMMARY.md`/`FINDINGS.md`, `ENTRY-XEN-20261217-ver` `SUMMARY.md`/`verdicts.json`/`judge-queue`/`planned`/`proof-for-publish` logs, `/srv/qubes-lab/repos/xen` commits `190ddd3403`/`cf4116c38c`/`d6bb63924f`/`fbcf400e72`/`8032c10dbb`/`42aeed3b53`/`258263a4fb`/`cdbcfd5d05`, `tools/xenstored/*`, `tools/ocaml/xenstored/*`, `docs/misc/xenstore.txt`, upstream `xen.git` `RELEASE-4.22.0`/`4.22.1`/`stable-4.22`/`staging` `core.c` & `SUPPORT.md`, `xen-devel` `msg209434.html`/`msg209339.html`, `xenproject.org/about/security-policy/`, `XSA-115`, `QSB-063`, `qubes-vmm-xen`, `qubes-core-vchan-xen` `866285a`, tracker Advisories `26` & `60`, `JUDGE-QUEUE/done` & `verdicts`, `SUBMISSION-GAP-20261217/TABLE.md`, `PRIORITY-EXP-U70-F01-20261217`, `PRIORITY-ENTRY-L1-20261217`, `post_apply.py`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`, non-Claude family, 0 refusals/fallbacks) |
| Kind, priority, ownership, routing, and template judgment (`SUMMARY.md`, `STATUS`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`, non-Claude family, 0 refusals/fallbacks) |

| Host | Role | `boot_id` |
|---|---|---|
| `aws2` (`qubes-lab-aws2`) | lane host | `e8ad5338-df7d-4ce8-b79d-67546ebeb636` |
| `aws` (`<cloud-host>`) | read-only evidence & git inspection; canonical output dir `/srv/qubes-lab/runs/completion-20261212/PRIORITY-ENTRY-XEN-F02-20261217/` | `01ef7bf1-d7c3-428f-b267-d98f2b13ad88` |
