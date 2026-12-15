# PLAN: issue for EXP-U63 finding 01 (deferred template change moves Whonix and Kicksecure tags at once)

## Problem

On R4.4 (`main`), a template change on a running qube is deferred until the qube shuts down, but the Whonix and Kicksecure add-ons move the qube's `anon-vm` and `sdwdate-gui-client` tags at once. The dom0 policy rules keyed on those tags then decide the running qube's own qrexec calls by the new template while it still runs the old system.

## Where and how

QubesOS/qubes-issues (the project's central tracker), created through GraphQL with the template that matches the priority judge's rating: `[sec:low]` maps to `P: minor`, so the "Minor bug report (Markdown template)", six headings exactly. Title without a `component:` prefix, `[sec:low]` last unless the judge decides otherwise. The body mentions @ben-grande: deferred templates are his area, and he asked on 14 Dec (status room, 21:22 UTC) to be mentioned on new issues about them.

## Options

A. File the issue now, with the four security grounds first, three steps on a default R4.4 install (`anon-whonix`, `fedora-44-xfce`), one fold with the observed trace, and one sentence that names the design choice for the fix (the add-on handlers skip `property-set:template` while the qube is not halted, or core pins `active_template` before `property-set:template` fires). A PR follows once the maintainer picks where the fix belongs.

B. Wait for the fix PRs (written by the patch writer) on the two add-on repositories and file a short issue that points to them, so the PR carries the explanation.

C. Keep it in our tracker until R4.4 is released.

## Trade-offs

- A tells the maintainer before release while the feature is still being worked on (core-admin#919 merged on 14 Dec, qubes-manager#458 open). It leaves the design choice to the maintainer. It adds one issue without a PR for now.
- B means fewer items and a PR that explains itself. But the fix needs a design decision between two repositories (two add-ons) and core, and a PR that guesses the owner is what maintainers asked us not to send (rule C6.3: raise design questions instead of guessing; palainp's "bird's-eye view" feedback). The patch writer is also not available today.
- C avoids noise for an unreleased feature, but the behavior would likely ship in R4.4. Security findings are exempt from "user-reported first" (marmarek, qubes-devel msg06016).

## Maintainers' preference (evidence)

- ben-grande wants deferred-template issues reported and to be mentioned (status room, 14 Dec 21:22 UTC).
- ben: "sometimes an issue is better explained with a PR" (12 Dec chat) argues for B once the owner of the fix is settled.
- marmarek exempts security issues from the user-reported-first rule (qubes-devel msg06016).

Choice before the council: A, with the design question in one sentence, and B's PR afterwards.

## Text plan (what the reader sees first)

- Title: the user-visible effect, for example "Running Whonix qube is treated as non-Whonix by qrexec policy as soon as its template is changed [sec:low]".
- Brief summary opens with the grounds: a compromised Whonix Workstation qube controls its own qrexec calls; dom0 policy keyed on `anon-vm` decides them; precondition is R4.4 and an administrator changing the template of the running qube between a Whonix and a non-Whonix template (opt-in action, not default); shown live on an R4.4 development build: `qubes.GetDate` went from refused to answered and `qubes.OpenURL`/`qubes.OpenInVM`/`qubes.StartApp` to other qubes from `deny` to a prompt, until shutdown. Then the limit: no Tor bypass or IP leak was shown.
- Steps: start `anon-whonix`; `qvm-prefs anon-whonix template fedora-44-xfce`; in the qube, `qrexec-client-vm @default qubes.GetDate`; `qvm-tags anon-whonix list`.
- Expected: the qube keeps its tags and policy decisions until it shuts down, as `active_template` ("Template in use") does.
- Actual: tags removed at once, `qubes.GetDate` answered; dom0 shows a "Denied: sdwdate-gui.ConnectCheck" notification about every second because the qube's own date tool loses access.
- Additional information: the reverse direction (a running Fedora qube gains the tags and can reach the `sdwdate-gui` services in `sys-whonix`; `gui-events-max-delay=100` stays after a revert) and Kicksecure in one sentence each; cause pointer (add-on handlers run before `AppVM.on_property_set_template` pins `active_template`) with permalinks; R4.3 unaffected (it refuses the change on a running qube); the design question; the mention; one fold with the before/after trace; proof link.
- Left out: lab and host names, KSM, the fix-arm test details (proof folder only), our tool names.
- Trailer: `Models used:` line, then `Written with AI assistance.`

## Decision after round 1 (all three valid critics chose A)

Option A. The text follows the accepted points above. Evidence links for the maintainers' preferences: marmarek, http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html; palainp, https://forum.qubes-os.org/t/ongoing-public-mass-llm-security-analysis-of-qubes-os/44428/101; ben-grande's request to be mentioned on deferred-template issues (status room, 14 Dec 21:22 UTC, recorded in AGENTS.md 7d). Precedent for a separate issue: qubes-issues#11182 and #11190, deferred-template defects filed separately and fixed. Introducing changes: QubesOS/qubes-core-admin-addon-whonix#31 and QubesOS/qubes-core-admin-addon-kicksecure#3 for qubes-issues#8070. GraphQL `createIssue` with the template matching the judge's rating and `issueTypeId` `IT_kwDOAJvXVc4AEsbi`. Not queued by this lane: the priority judge decides whether to file before R4.4 is released.

## Template note after round 2

The template follows the priority judge: the Minor bug report template for a low rating (P: minor), the Bug report template for a mid rating. Gemini 4 Carbon argued in round 2 that a `sec` item always takes the Bug report template; the judge decides.
