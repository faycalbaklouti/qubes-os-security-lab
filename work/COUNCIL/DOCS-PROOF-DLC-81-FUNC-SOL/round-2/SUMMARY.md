# Council DOCS-PROOF-DLC-81-FUNC-SOL, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: ai-gateway/gemini/gemini-4-neon | 1 cuts applied, 0 not found | - | - | 206 s |
| reader docs.patch: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 160 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-PROOF-DLC-81-FUNC-SOL/round-2/cut-docs.patch` (1 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The check also confirmed that a file-backed icon returned a path."

### Reader

1. This change adds a new proof README to `faycalbaklouti/qubes-os-security-lab` summarizing an offline functional review of the Qubes OS app-menu migration PR (`QubesOS/qubes-desktop-linux-common#81`), along with related checks against `qubes-core-admin-client#534` and `qubes-desktop-linux-manager#353`. It documents two blocker findings (loss of local menu entries on a second refresh and an `AttributeError` when directory lookup runs on server-side qube objects) and twelve follow-up issues covering inheritance, cache replacement, migration, icon lookup, RPM upgrades, performance, and CLI behavior. It also records which unit tests and offline checks passed, notes that neither a live Qubes desktop nor a full distribution upgrade was tested, and discloses the AI models involved.

2. For `faycalbaklouti/qubes-os-security-lab` itself: not stated (this adds a new review record rather than fixing an existing defect in the repository). For the reviewed upstream PR (`QubesOS/qubes-desktop-linux-common#81` and its companion PRs), the text describes failures on the reviewed head rather than on today's base (B1 and B2 worked on the base; only N5 is explicitly noted as also present on `main`, and baseline behavior for the rest is not stated):
- Standalone qubes lose their Start shortcut and locally synced entries, and AppVMs lose locally synced entries, on a second refresh if an empty archive is returned (B1).
- Callers passing server-side qube objects (integration tests are named; whether production dom0/qubesd callers are affected is not stated) hit an `AttributeError` in both directory helpers (B2).
- Smaller issues affect users or tools hitting unreadable intermediate template parents (N1), concurrent cache updates or failed installs (N2), failed legacy migrations (N3), reused qube names with stale files on disk (N4), the new-qube app picker when an icon exists only in the new store (N5), queued updates across many derived qubes without caching (N6), local lookups on a non-`dom0` hostname without a QubesDB name (N7), the RPC wrapper on an empty root-branch group (N8), hidden `.desktop` entries on export (N9), RPM upgrades leaving 19 dropped PNG icons behind (N10), multi-qube direct CLI exports (N11), and CLI icon queries without a custom icon (N12).

3. It adds one new Markdown file, `proofs/QubesOS__qubes-desktop-linux-common__81-functional-review/README.md`, with two finding tables (B1–B2 and N1–N12) linked to pinned GitHub source line ranges, a prose summary of offline test results and untested scope, four collapsed output-excerpt blocks, a collapsed table of models used by review step, and an AI-assistance disclosure line. It does not add reproducer scripts, raw log files, patches, or an entry in `proofs/README.md`.

4. Not stated. The text does not explain why this record is placed under `proofs/` without accompanying scripts or raw logs, why the functional review is split from the separate "F1 and F2" security review, why B1 and B2 are separated as blockers while N1–N12 are follow-ups, or why verification was limited to offline fixtures rather than a live Qubes environment.

5. Before merging, I would check or ask about:
- **Missing proof artifacts and index update:** Unlike other directories under `proofs/`, this patch contains only a `README.md` with no raw logs, no reproducer scripts, no runnable commands for the 14 findings, and no update to `proofs/README.md`. Seven findings (N1, N2, N4, N5, N7, N8, N9) have no output excerpt at all, and the combined excerpt block merges five unrelated findings without commands or labels tying each line back to its finding ID. I would ask for the raw logs and reproducer scripts to be committed alongside the README (or linked) and for `proofs/README.md` to be updated.
- **Real-world trigger and scope of both blockers (B1 and B2):** B1 relies on an empty archive from "a test stand-in" without explaining when the real service produces an empty archive (for example, whether it is triggered by N8 or happens normally for standalone qubes). B2 notes that server-side objects fail while the client CLI uses a different object, without stating whether any production path outside `tests_integ.py` (such as `qubesappmenusext` inside `qubesd`) calls those helpers with server objects; the actual missing attribute is also omitted from the visible table row.
- **Missing base-vs-head distinction for N1–N12:** B1 and B2 compare against base `992d022cd3`, and N5 notes the old lookup exists on `main`, but for the remaining eleven findings it is unclear which ones PR #81 introduces and which are pre-existing.
- **Wording and clarity issues in individual findings:** N10's bold lead says an RPM upgrade "reinstalls" dropped icons, while the following sentences say they "remained" and were "left ... behind" after erase, and "the independent rerun" is unexplained. N1 mentions an "intermediate template's parent" without naming what real Qubes qube chain has two template layers or what refusal triggers it. N4, N7, and N11 carry caveats suggesting their trigger conditions may not happen in normal Qubes use, so I would ask whether each is actually reachable in practice. N12 links to the man page rather than the code returning the placeholder.
- **Broken reader flow on the `#models-used` link and opaque IDs:** Paragraph 2 refers to "(F1 and F2)" with no explanation or link to the security review, and links "second-family verification" to `#models-used`, which leads to a collapsed section whose visible heading gives no information about the security review.
- **Client version overlap:** Paragraph 3 pins `qubes-core-admin-client#534` at a commit SHA while a later paragraph says client release `4.4.3` already includes that reviewed client change; I would verify whether PR #534 is already merged and shipped in 4.4.3 and clarify why both were run.
- **Verification of pinned GitHub links:** I would verify that all pinned commit SHAs and line ranges across the three external repositories resolve and point to the exact code described (including where B1/N2 and B2/N7 share ranges).

6.
- "Two model families verified the 14 functional, concurrency, performance, and packaging findings below."
- "The security review (F1 and F2) is separate and awaits [second-family verification](#models-used)."
- "These are call counts, not timings."
- "The offline runs used Python 3.12.3."
- "The desktop suite also passed with client release 4.4.3, which includes the reviewed client change."
- "A separate round trip preserved a desktop entry and a PNG byte for byte."
- "The staged install matched the Debian manifest patterns."
- "The RPC service had mode `0755` and the policy file `0644`."
- "The icon upgrade used RPM 4.18.2 and xdg-icon-resource 1.1.3 with the reviewed icon payloads and scriptlets."

7. There is no section or collapsed spoiler titled "Testing and verification" in this file; instead, the testing summary sits in plain view under `## What passed and what wasn't tested`, followed by four collapsed output blocks and a collapsed `Models by review step` block under `## Models used`. Of the collapsed blocks that are there, I would open `Second refresh, server lookup, and CLI output excerpts` because the visible descriptions of the two blockers omit the exact `AttributeError` detail and the before/after menu lists, and I would open `Models by review step` because the link in paragraph 2 jumps to `#models-used` where nothing is visible until it is expanded. I would not open `Passing desktop and companion client unit tests`, `Queue template-property reads`, or `Staged file permissions and icon upgrade result` on a first pass, because their key counts and permissions are already summarized in the visible text.
