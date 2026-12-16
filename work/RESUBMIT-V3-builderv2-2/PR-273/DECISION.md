# PR #273 (QubesOS/qubes-builderv2): decision

Decision: keep unchanged. No revision, no new body, no queue item.
Model: Claude Opus 5.5 (anthropic/claude-opus-5-5), this lane, 2026-12-16T04:36Z.

## What I read

- #273 (snapshot 2026-12-16T04:07:35Z): open, head 988b6b6a5ebef0d3127759fd134e6ab34536e525,
  base main, one commit touching qubesbuilder/plugins/installer/Makefile (+3/-1), no reviews,
  only a codecov comment. Title still ends [bug:mid].
- QubesOS/qubes-builderv2#275 by fepitre (maintainer), open, head 7821487e2ee879810172543fb7e29aaa73eb45ed,
  two commits:
  - 4a98321301e8 "installer: verify templates cache signatures", whose message says
    "Supersedes QubesOS/qubes-builderv2#273" and "Closes QubesOS/qubes-issues#11391";
  - 7821487e2ee8 "tests: add installer template signature tests" (tests/test_installer.py, +252,
    plus a pytest-installer CI job).
  DemiMarie left an inline review comment on its verify-templates script.
- QubesOS/qubes-issues#11391: closed as completed by fepitre's commit b462830d (same patch,
  same "Supersedes" line) on 14 Dec; labels security and P: major.
- Our records: JUDGE-QUEUE/held/SEC-KIND-XFAM-QubesOS-qubes-builderv2-273.md and
  ...-qubes-issues-11391.md already say "do not edit" for the same reason.

## Why #273 adds nothing

#275 does everything #273 does and more:

| Point | #273 | #275 |
|---|---|---|
| Drop the blanket rpmkeys --import of every repo key | yes | yes |
| Leave out the [fedora]/[fedora-updates] keys | yes, sed filter | yes, --exclude-repo fedora/fedora-updates |
| Same rpmkeys checks as qvm-template (_pkgverify_level all, flags 0x0) | yes | yes |
| Verify on the cache path (iso-templates-cache) | yes | yes (iso-templates-verify) |
| Verify on the full ISO build path (templates from the cache) | no | yes |
| Tests in the repository's fixtures | no | yes, own commit |
| Written by the component's maintainer | no | yes |

The one caveat our body raised (a Fedora updates repo named [updates] would have its key
imported) applies to #275 in the same way, because both exclude by section name. It's a
design remark on a maintainer's code, not a demonstrated bypass, so it stays in our tracker
(rule: few unsolicited reviews). No other behaviour of #273 is missing from #275.

Rewriting #273 to the 15 Dec standard would mean reworking a PR that the maintainer has
explicitly superseded with his own. That adds review noise and nothing a reviewer needs.

## Not done, and why

- No commit split, shape round, FACTS.md, prose round or queue item: the PR stays as it is
  (orchestrator note: "if it doesn't, keep it unchanged and say so in the lane summary").
- The title tag ([bug:mid] vs the confirmed [sec:high]) isn't changed either: the held
  SEC-KIND-XFAM record already decided "do not edit" because fepitre superseded the PR.
- Closing #273 is a public action and not mine to take. Suggestion for the orchestrator:
  leave #273 open until #275 merges, then close it with one short line pointing to #275
  (or let the maintainer close it). That would be a separate, owed-to-nobody comment and
  needs its own council round if chosen.
