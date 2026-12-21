# CLOSE-XEN-REGULAR-20261221: plan

Writer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; Fable unavailable at lane start, family.note).

## Problem

On 21 Dec we filed Xen and Linux crash bugs on QubesOS/qubes-issues that have no security impact under the Qubes OS threat model. The user asked us to close the ones that were a mistake and keep regular Xen bugs off the tracker ("avoid flooding qubes os issue tracker with regular xen bugs", "close any issues that were a mistake"). Each closing comment has to tell a maintainer, in one or two sentences, why the issue is closed and where the bug is followed now.

## Which issues (facts checked 21 Dec ~12:45 UTC, anonymous API timelines and GITHUB-SNAPSHOT 11:56Z)

| Issue | Thread state | Facts hold? | Where it is followed |
|---|---|---|---|
| #11432 gnttab cache flush | open, 0 comments, only our label events | yes: DoS only (host crash), PLAN.tsv row 80 "already fixed (4.21+)" by 5642a6055c | upstream commit 5642a6055c |
| #11434 xen-blkfront BUG | open, 0 comments, only our label events | yes: only the qube using the disk crashes; Linux, not in PLAN.tsv (xen.git only) | our RFC thread on xen-devel and linux-block (msg00904, 12 Dec) |
| #11436 msixtbl NULL pdev->msix | open, 0 comments, only our label events | yes: host crash needing a compromised stub domain = DoS; PLAN.tsv row 49 "stubdom: pending user" | tracker proof page (PLAN.tsv doesn't route it to xen-devel) |
| #11439 multi-MSI zero count | open, 0 comments, only our label events | yes: same class; PLAN.tsv row 47 "stubdom: pending user" | tracker proof page |
| #11403 BAR write in HVM qube | open, 0 comments; andrewdavidwong labelled it 13 Dec | **no**: the bug is in Qubes OS's own QEMU patch 0005 (qubes-vmm-xen-stubdom-linux, by marmarek), not in upstream QEMU or Xen; no PLAN.tsv row | skip, see NOTES.md |

## Options for the comment text

A. One sentence: "Closing, not a security issue." Shortest, but leaves the maintainer asking why we filed it and where the bug goes.
B. Two sentences: the reason in the project's own terms (denial of service or a crash inside one qube is not a security issue under the Qubes OS threat model, so it's an ordinary upstream bug), then one link to where it is followed. Then the parenthesised disclosure.
C. B plus an apology and a note on our new filing rule. Adds process talk that the brief and D1.5 rule out.

Maintainers' preference: B. Marek's own phrasing for this class is "we do *not* classify mere denial-of-service (DoS) attacks as affecting the *security*" (security page, D4.2), and qubes-description-quality D5.1 puts approved replies at a median of 13 words with one reference and no recap. The closed precedent CLOSE-11414 and the mirage #242 close used the same shape (reason, one link, disclosure). Close as `not_planned`: nothing was fixed in Qubes OS.

## Shape of each comment

- Sentence 1: "Closing, as this is an ordinary <Xen|Linux> bug:" plus the effect and why it isn't a security issue under the Qubes OS threat model.
- Sentence 2: where it is followed, with one link: the upstream commit (#11432), the RFC thread (#11434), the tracker proof page at commit 583df300 (#11436, #11439). No claim that anything was or will be reported where PLAN.tsv doesn't route it.
- Last line: `Written with AI assistance (comment written by Claude Opus 5.5, reviewed by <critic>).`
- No headings, lists, apology or process explanation.

## Council

Round 1: this plan (kind plan). Round 2: the four comments (kind prose, cut pass plus reader test, one cut and one reader per comment). Then style-check `--kind comment --repo QubesOS/qubes-issues` on each final file.

## Decision (after round 1)

Option B, with the round-1 wording changes (RESPONSES.md in round-1): lead with "I'm closing this as an ordinary upstream <Xen|Linux> bug with no security impact under the Qubes OS threat model, since <effect>", then one link. #11403 stays open.
