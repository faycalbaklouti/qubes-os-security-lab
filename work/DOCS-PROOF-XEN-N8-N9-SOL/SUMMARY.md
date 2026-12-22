# Standalone Xen proof pages

The patch adds two date-free proof pages and four matching result logs.
It changes no historical proof, advisory, index, or Xen code. Nothing
was sent upstream or published by this lane.

| Page | Recorded result |
| --- | --- |
| `proofs/xenproject__xen__hypfs-shared-path-buffer/README.md` | Stock release: 12,215 errors in 400,000 concurrent reads. Patched release and debug: zero errors in 400,000 reads each. Both patched builds passed the recorded ordinary HypFS operations and XTF selftests. |
| `proofs/xenproject__xen__vchan-socket-proxy-read-size/README.md` | Stock process: `SIGABRT` on a local `EAGAIN`. Patched process: survived and exited 0. A separate normal-use run transferred 1 MiB each way over real Xen vchan; both receive digests matched the opposite transmit digests. |

## Evidence and scope

The original proof at `7aa9765817721365bdbc62be77855b9d8e049244`
records Xen `4.23-unstable` at `fd1959f8f6f5`, GCC 13.3.0, nested
KVM with Ubuntu 24.04 dom0, outer-host KSM on and Xen dom0 KSM off.
The source reports, local Xen source snapshots and held records support
the two cause descriptions. `XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md` gives
the introducing commits. Both code patterns were checked at the 4.14.0
tag, the recorded 4.17–4.22 stable refs and the tested staging commit.
In 4.14.0 the vchan source was under `tools/libvchan/`, not the later
`tools/vchan/` path used in the page.

The HypFS total combines wrong values and failed reads. There was no
stock debug run, and the ordinary-use checks ran only with the fix.
The release log shows a setting change; the debug log shows the same
value before and after the write. Both XTF selftests passed.
The vchan page distinguishes the local error run (survival and exit
status) from the ordinary transfer (payload integrity) and distinguishes
the log result from the source-only verbose-print finding. The round 3
reader caught an error in the count's type. Xen declares `int insiz = 0`
at the tested commit. The corrected page calls the count signed. Both
are functional bugs under Xen `AGENTS.md` §5.1, checked
at `28bd01fa26a37e9ecf51449b078dc04dcbc37eac`. The HypFS read needs the
control domain's privilege; the proxy abort was local to the tested
control-domain process. Neither test showed a privilege crossing.
No test was rerun. No bare-metal, Qubes OS package, or additional
release-level runtime verification was done.

The four staged logs and all folded excerpt lines match the historical
Git blobs byte for byte. The four serial captures retain a test-machine
hostname, so this patch does not copy them. The pages link to the
unchanged archive instead. The historical URL encodes one hyphen so the
style checker doesn't mistake that existing path for a test-machine
name. Decoding the URL resolves to the same pinned path. The new paths
contain no dates.

The submissions ledger, GitHub snapshot (`2026-12-22T13:28:47Z`), held
and done queue records and the retractions index did not show a matching
submission or retraction. The two old RFC entries remain held; their
judge notes say neither was sent. This was not a new upstream archive
search, and the patch does not authorize sending either draft.

## Checks

- `render_md.py --check` and `style-check --kind issue --repo
  faycalbaklouti/qubes-os-security-lab` were rerun on both READMEs
  applied from the exact candidate. Both reported zero errors or
  failures and zero warnings. The passive source-check phrasing
  produced only informational prompts.
- Both themes were inspected at 1280 and 390 pixels, with folds closed
  and open. Neither page nor its tables overflowed. At phone width the
  verbatim abort line scrolls inside its own code block. The before
  screenshot is the unchanged combined proof, since neither standalone
  page existed at the base.
- `git diff --cached --check`, fresh-index apply and reverse checks, and
  read-only `git apply --check --whitespace=error` on the lab tracker
  passed. The latter check was repeated against the current tracker
  head, `a91df2bc632c8f91e5e4465d0b8583517fbd8659`. The patch contains
  only the six additions listed in `FILES.txt`.
  Git binary hunks preserve the log line endings and whitespace; the
  applied blobs match the published originals.
  The candidate SHA-256 is
  `dbd782383ae4a1a9cf0d71c410224342653087b541c69831d70ee75b6e6a6b19`.
- The full clone failed on the source checkout's partial object store.
  The shallow blobless fetch timed out. A private checkout seeded with
  the lab's exact base commit, trees and needed blobs recorded
  `9e307db4dd4fbff91a0492030277aff0034aa480` in `BASE.txt`.

## Council and publication gate

Round 2 was clean on the earlier draft. Round 3 was also clean on its
input, SHA-256
`d11c30264c1567149c28cbbc97c15aa5cd8097d8ee8395182022a1cf78b3105e`,
but the reader caught the signedness error. The correction also
clarifies the HypFS debug-write evidence and drops a repeated sentence.
With the orchestrator's grant, Gemini 4 Neon reviewed the exact
corrected patch in round 4: `RESULT: clean (0 open reader points)`.
The lab's `COUNCIL/DOCS-PROOF-XEN-N8-N9-SOL/round-4/inputs/docs.patch`
matches the handoff `docs.patch` byte for byte. No edit followed that
review. Each round's findings have a response in `RESPONSES-*.md`.
Round 4's context staging kept one of the three desktop screenshots
because the basenames collided. The complete render set is in
`renders/`; see `RESPONSES-4.md` for the review dispositions.

## Models used

| Step | Model |
| --- | --- |
| Original finding and tested fix authors | Not recorded in the historical proof or held notes |
| Original kit preparation and review | Gemini 4 Carbon and Claude Opus 5.5 prepared the kits; Gemini 4 Carbon reviewed them, per the held notes |
| Original live tests | Claude Opus 5.5, per the historical proof |
| Source and archive checks, proof writing, render and patch checks | GPT 6.2 Sol (`openai/gpt-6.2-sol`) |
| Plan council | Gemini 4 Neon (`gemini/gemini-4-neon` in the council record); four points answered in `RESPONSES-1.md` |
| Prose council | Gemini 4 Neon; round 4 was clean on the exact corrected candidate |

Skills loaded at `2026-12-22T14:22:02Z`: clear-human-communication,
qubes-description-quality, qubes-code-quality, qubes-submission-council
and GitHub. The Xen guide and Xen `AGENTS.md` were read before drafting.
There was no tracker repository guide in the code-quality skill.
