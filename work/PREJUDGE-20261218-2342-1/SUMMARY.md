# PREJUDGE-20261218-2342-1: verdict for REV-SPLITSSH3-DEMI-20261218-PR-3

Judge: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; every assistant message of this session's transcript). Checked at 2026-12-18T23:49:13Z.

| Item | Decision | Reason | Style checks |
|---|---|---|---|
| REV-SPLITSSH3-DEMI-20261218-PR-3 (pr-revision, QubesOS/qubes-app-linux-split-ssh#3) | post | The revision answers DemiMarie's two comments (an unreadable option file is an error; do it in Python) with one Python loader. Shape round 4 said ship on exactly tree 953d3d79, and the body and reply are the clean prose rounds' cut texts. | body 0 FAIL / 2 WARN, reply 0 / 6, commit 1 0 / 4, commit 2 0 / 3, shape 0 / 2 |

Verdict: `JUDGE-QUEUE/verdicts/REV-SPLITSSH3-DEMI-20261218-PR-3.json`. It approves tree 953d3d79570b72facc1e8a6007bca98e669c38b9, body sha256 6250d7a48378e3d1d2abe479f39ec0cbed69cdcad2d91e0d283bd95a89662f2a and reply sha256 294e46fba27a101f757d0e13b23834f48429036167b2324162b5ad7ae98f44db, with the title `Read .ssh-add-option whenever it exists [sec:mid]`. The PR head seen at the final live read was 612d6d38cf88. The last activity by someone else is DemiMarie's comment of 2026-12-18T20:17:02Z.

## Warnings, one sentence each

- Body W12 (possessive, line 5): this is the clean round-2 cut sentence, and rewriting it would change approved text for a style hint.
- Body S6 (long disclosure sentence): the disclosure has to name each step and model, and it is one true sentence.
- Reply W11 x3 (identifier density): those sentences are about the commands and options she asked about, so the names are the content.
- Reply S6 long sentence and two semicolons (disclosure line): this is the comment form `Written with AI assistance (<steps and models>).`, which lists the steps.
- Commit 1, two S6 long sentences and one semicolon: accepted in patch round 2 and unchanged since. The S11 `--` is the `--ignore-errors` option, a false positive.
- Commit 2 prefix: the repository guide allows `tests:`. Its S6 long sentence and semicolon were accepted in round 2.
- Shape size (101 changed non-test lines): the maintainer asked for Python, and one program replaces two shell loops.
- Shape old-tests (4 lines removed): the poll loop of `wait_for_socket()` moved into `wait_for()`, and no assertion was removed.

## Notes that did not hold the item

- The body's testing sentence "The three new tests fail on the shipped package" holds for Fedora 44. On Debian 13, test_080 passes on the shipped package, which the "Test results" fold right below shows.
- The proof page says Claude Fable 5.1 wrote "the answers to the critics". The round-4 answers (no code change) were written by Claude Opus 5.5 in the resume turn. That is an internal step, and no submitted code or text changed in it.
- lanes4 does not resolve from aws2. The code lane ran only on aws2, and both of its transcripts are there.

## Steps and models (this lane)

- Reading the item, lane records, councils, transcripts, snapshot and live PR; bundle and tree checks; style checks; verdict; this summary: Claude Opus 5.5.

Style-check outputs: `stylecheck/` in this lane dir.
