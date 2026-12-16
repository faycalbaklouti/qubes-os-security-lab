# QubesOS/qubes-core-agent-linux#703: decision (RESUBMIT-V3, 16 Dec 2026)

**First decision: keep the code and split the tests into their own commit. Changed by the council to a small revision,
then held after its last round (see HOLD.md).** The split alone (`6df9c166`, `68b001c4`, final tree `e3fc0db6` = the posted
head's tree) went to the shape round RV3CAL-703 round 1, which found two real defects; they are fixed in:

1. `dd1751c0` "Add qubes.ConnectUDP and qvm-connect-udp" (tree `75ca647e`): both programs, packaging, CI build dependencies,
   man page, README; the posted head's message without its `Co-authored-by: sisyphus-dev-ai` trailer and without the
   claim that ids are never reused within a call (the 32-bit counter wraps).
2. `3f7b3cb4` "Add tests for qubes.ConnectUDP and qvm-connect-udp" (tree `740a0bed`): the Rust `mod tests` blocks of
   `lib.rs`, `batch.rs` and `qvm-connect-udp.rs`, the four doc tests in `batch.rs` (two of them `compile_fail`),
   `qubesagent/test_connect_udp.py` with its spec line, the `check-connect-udp` make target and its `run-tests` line, which
   now stops the script when the Rust tests fail.

The release build compiles the same forwarding code as the posted head. Round 3 asked for three more removals, two of
them in runtime code; council rounds are capped at three, so the item is held. Decided by Claude Opus 5.5 (this lane).

## Why the code stays

- The maintainers' review is answered and waits on them. valpackett reviewed on 8 Dec ("The code seems reasonable overall. I
  can nitpick all day but that's mostly code style and such."). Each of her 11 inline comments got an answer on 9 Dec, with
  the changes she asked about made (pacing without the yield loop, `default-features = false`, `%config(noreplace)`, the
  `probe()` closure, the retry delay). Three answers left a choice to her (crates as PKGBUILD `source=()` entries, named
  structs for the sock_diag messages, reusing the send vectors); she hasn't answered them. marmarek's requests of 5 Dec
  (`--bind`, 32-bit ids, a configurable limit) are in the code since 6 Dec.
- A rewrite now would change reviewed code without a maintainer asking for it, and would need a new end-to-end run.
  valpackett's reservation about "a >2k line custom program" is a design question for the maintainers to decide; the code
  doesn't answer it either way.

## Is a reply owed to valpackett? No.

Her review's top-level text raises the premise and notes that "off-the-shelf tools don't tend to support this", with "(we
could fix them though maybe?)" as an aside; it asks us nothing to do. Every inline point has our answer, and the open choices
are hers. A comment now would only repeat our answers or bump the thread. The force-push of the split carries no reply; the
new body says what the PR does. If she or marmarek answers, that comes first.

## Tests and the commit split

- Commit 1 passes `./run-tests` on its own (35 Python tests; the Rust crate builds) and CI's shellcheck line (113 files):
  `ci/logs/pr703-c1-dd1751c0.txt`, in a Fedora 44 image with CI's Rust packages.
- Commit 2 passes `./run-tests` (Rust: 18 and 7 unit tests, 4 doc tests; Python: 61 tests, 26 of them the contract tests)
  and the shellcheck line: `ci/logs/pr703-c2-3f7b3cb4.txt`.
- The end-to-end proof of 12 Dec (bare-metal Qubes OS 4.3.2, dom0 policy, WireGuard through the forwarder) tested the posted
  head `47c7d183`; the revision changes no line of the forwarding code, so it still covers the behaviour.

## Size

`git diff --shortstat` against main: posted head 17 files changed, 2924 insertions, 6 deletions; the revision 17 files
changed, 2907 insertions, 6 deletions (against the posted head: 5 files, 22 insertions, 39 deletions).

## Model record

- First version (3 Dec): GPT 6.2 Astra (attribution record, transcript of the session that made the commit).
- Later revisions (about 30 force-pushes, 4-9 Dec): the models are not in the records this lane can read; the attribution
  record covers the first commit only.
- This split, the commit message of the tests commit, and the records: Claude Opus 5.5.
- Live proof of 12 Dec: Claude Opus 5.5 (attribution record, lane L4-e2e-net).
