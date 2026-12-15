# Lane LBL: title and type triage of our open items (12 Dec 2026)

Scope: GitHub search `author:faycalbaklouti is:open`, minus dfmbrollins/*, boykopovar/*, flightlessmango/*.
193 items reviewed: 49 `QubesOS/qubes-issues` issues, 30 issues in other repos, 114 PRs (53 repos).
Raw data in this dir: `items.json`, `comments.json`, `qi-types.json`, `qi-labels.json`, `qi-peer-titles.txt`, `merged-titles.json`.

## Vocabulary found

- qubes-issues: 315 labels (`C: core`, `C: networking`, `C: Xen`, `C: gui-virtualization`, `C: windows-tools`, `C: split-gpg2`, `C: audio`, `C: Whonix`, `affects-4.3`, `P: minor/default/major`, ...). Issue types Bug and Feature.
  Peer titles (#11252-#11370) are mostly plain sentences; a minority use a component prefix (`usb-proxy: ...`, `video-companion: ...`, `core-admin: ...`, `qvm-template: ...`). Our titles mix both, which fits.
- Templates now include `bug-report-minor.md` (applies `P: minor`).
- QubesOS PR repos: `component: imperative lowercase` (`api: reject ...`, `vmupdate: retry ...`) or plain imperative (`Fix ...`, `Add ...`). All our QubesOS PR titles already follow one of these; `perf(<component>):` is our agreed perf form.
- Other repos (Whonix, Kicksecure, mirage, Rudd-O, unman, v4l2loopback, ...) use plain imperative titles; ours match.

## Renames (applied)

| Item | Old title | New title | Reason |
|---|---|---|---|
| Whonix/onion-grater#15 | Top-level \| regex rules bypass $ anchor, opt-in profiles allow cross-VM onion control/DisableNetwork, and merger crashes on empty events | Regexes with a top-level `\|` bypass the `$` anchor, opt-in profiles allow cross-VM onion control and DisableNetwork, and the merger crashes on empty events | The bare `\|` right after "Top-level" reads as a title separator, so the first bug is hard to parse at a glance. No comments, no maintainer reference. |
| ben-grande/qusal#147 | qvm-wireguard feeds unvalidated Endpoint to dom0 qvm-firewall, raw socat SshAgent exposes PKCS#11 opcodes, and missing audiovm events | sys-wireguard: missing DNS= drops all client connections, unvalidated Endpoint can widen the dom0 firewall rule, plus SshAgent and audiovm policy gaps | Title left out item 3 (no `DNS=` drops every new client connection), the most user-visible bug and one of the two reproduced live on 4.3.2. Adds the `sys-wireguard:` prefix the repo uses. No comments, no maintainer reference. |

## Considered and left alone

| Item | Why not renamed |
|---|---|
| QubesOS/qubes-issues#11365 | unman criticised the "static IP" wording ("manually set IP" is the right term). A maintainer referred to it, so per lane rule it stays. Listed for review. |
| QubesOS/qubes-issues#11331 | HW42 asked for separate issues; the title covers two problems. Maintainers commented, so no rename; splitting is a body/issue job, not a title job. |
| QubesOS/qubes-issues#11320, #11364, #11350, #11391 | Maintainer or user discussion in comments; titles stay. |
| QubesOS/qubes-issues#11371 | "DispVM created from template" could say "disposable template"; understandable as is, marginal gain, not worth a timeline event. |
| QubesOS/qubes-issues#11375 | Code-level wording, but names the component and the effect (`qubes-ipv6-disabled.nft` skipped). |
| QubesOS/qubes-core-agent-linux#707 | `perf: Start ...` has a capital after the prefix; cosmetic only. |
| QubesOS/qubes-windows-utils#11 | Doesn't say it serves #11362, but matches repo style and the body says so in line 2. |
| mirage/qubes-mirage-firewall#241 | Maintainer commented; title still accurate after the Randomconv change. |
| All `[low priority]` titles (51 items) | Set by priority judges; not touched. |
| Long multi-bug titles in small repos (quBSD#13, heads#2280, ansible-qubes#22, mirage-qubes#83, rust-vmm#221, qubes-core-wg#1, win-idd-driver#10) | Long but accurate and specific; renaming would not make triage clearer. |

## Issue type check (qubes-issues)

Types read with GraphQL `issueType`: 48 Bug, 1 Feature (#11369).

- #11369 "Evaluate default Xen microarchitectural mitigations..." is already type **Feature** (Feature request template). Correct; no mismatch.
- No Feature-typed item is really a bug.
- Possible Bug -> design/feature mismatches (for the orchestrator to judge; we cannot change type):
  - #11365: marmarek says clones copying a manually set IP is intended; what is left (two running qubes with one IP overwrite each other's NetVM rules, PR core-admin#1011) is still a bug, but the discussion is a design one. Likely stays Bug.
  - #11364: Atrate asks why executables should be refused by qubes.OpenInVM; the requested change is a behavior/design change for Windows qubes. Debatable; Bug is defensible.

## Doubts for the priority judge (not changed)

- The 12 qubes-issues with a `[low priority]` title tag (#11374, #11377, #11380, #11381, #11385, #11388, #11389, #11390, #11393, #11394, #11395, #11397) carry label `P: default`, because they were filed before the minor template existed. The title tag is now the only minor signal and contradicts the label. We can't relabel; a maintainer could switch them to `P: minor`.

## What we cannot do

- Labels: `repository.viewerPermission = READ` and `issue.viewerCanLabel = false` on all 49 qubes-issues items (GraphQL, 12 Dec). PR labels are the same (no triage on any upstream repo).
- Issue types: setting `issueType` needs triage permission; with READ we can only pick it at creation through the template.
- Titles: `viewerCanUpdate = true` (author), so title PATCH works.
