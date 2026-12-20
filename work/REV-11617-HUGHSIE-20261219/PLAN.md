# REV-11617-HUGHSIE-20261219: plan

## Problem

hughsie asks that the Qubes code stop requiring `jcat-tool verify` (19 Dec) and, in a CHANGES_REQUESTED review on the PR's `openssl cms -verify` line, calls it "yet another external tool" (20 Dec 20:52 UTC, inline comment 4994960056). The PR exists because `qubes-fwupdmgr update-heads` stages a firmware image named by metadata that only `jcat-tool verify` checks, and that check passes a jcat file listing only a checksum, so dom0's check can go only once `update-heads` gets verified metadata another way.

State: head 8291e6e6, open; his review and inline comment are the newest items (GitHub API, 20 Dec 21:00 UTC); no reply of ours sent or queued.

## Facts (fwupd main 2db4da677, 20 Dec)

1. `refresh`: dom0 runs `jcat-tool verify`, then `fwupdmgr refresh FILE JCAT REMOTE`. The daemon (`fu_engine_update_metadata()`) requires every checksum and one verified signature (`REQUIRE_CHECKSUM | REQUIRE_SIGNATURE`) and refuses metadata not signed later than that remote's copy. dom0's check adds nothing here.
2. `update-heads` downloads its own metadata (default `https://fwupd.org/downloads/firmware.xml.xz`; documented use `--url=<custom-metadata-url>`, in the tests 3mdeb's `firmware-3c81bf....xml.gz`), checks it only with `jcat-tool verify`, parses the XML and stages the ROM. fwupd never sees this metadata.
3. fwupd verifies metadata only while storing it into a remote: the D-Bus API has no verify-only call, and `fwupdtool jcat-verify FILE SOURCE pkcs7` passes a checksum-only jcat because it skips kinds it doesn't find.
4. Live, fwupd 2.1.10 (Fedora 45 container), `lvfs` holding the stable feed: the 3mdeb file is refused (`new signing timestamp was 920228 seconds older`, exit 1), `update-heads`' default `.xz` too (`114 seconds older`, exit 1), the stable file again (`signing timestamp was not newer`, exit 2). With `lvfs` empty the 3mdeb file is accepted and replaces the remote's metadata (17 components instead of 4,553). Log: rollback-check.log.
5. The only Heads firmware found: x230 0.2.2 to 0.2.4 (September 2020) in the 3mdeb file, signed 8 Dec 2026; none in public stable or testing. marmarek marked `update-heads` experimental (fedd851ef, February 2023) and wrote most later commits to it.
6. Qubes R4.3 keeps its own openssl check downstream (qubes-fwupd patch 0011); changes here don't affect that package.

## Options (non-test lines on main)

| | Change | Lines | Trade-off |
|---|---|---|---|
| A | Drop `jcat-tool verify`, `--ignore-postquantum` and dom0's `Requires: libjcat`; `update-heads` hands its download to `refresh_metadata()` before parsing | about -85/+7 | Signature still required, but `update-heads` fails after any normal refresh (fact 4) and otherwise swaps the stable metadata for the 3mdeb file |
| B | As A, but `update-heads` reads the Heads release from fwupd's own verified data (`fwupdmgr --json search`) instead of downloading metadata | about -120/+30, docs, test rewrite | Uses fwupd's checks; a separately configured and refreshed remote replaces `--url`; untested (search output not checked against Heads metadata); a redesign of marmarek's feature |
| C | Remove `update-heads` (command, module, tests, doc, 7 images) with A's removals | about -530 | Least code; removes an experimental feature |
| D | Swap `jcat-tool verify` for `fwupdtool jcat-verify`, or keep the openssl check | 0 / +65 | D1 still passes a checksum-only jcat; D2 is what he rejected |

## What the maintainers prefer (evidence)

- hughsie on #11617 (19 and 20 Dec): no `jcat-tool verify`, no extra external tool. Rules out D and the PR as it is.
- hughsie on #8821 (2 Mar 2026): "I don't think the solution to 'we don't trust your crypto' should be 'we're doing to do our own crypto instead'." No wrapper-side crypto.
- marmarek on #8821: wants dom0 pre-verification "too"; Qubes keeps that downstream (fact 6).
- A keeps signatures but breaks `update-heads`' documented use (shown live), and B and C change or remove a feature. Picking between them is his call (and marmarek's); qubes-code-quality C6.3 makes anything not asked for a question to the maintainer.

## Decision

(b): push nothing. One reply in his inline thread (kind `reply`, `in_reply_to` 4994960056), three or four short sentences:

1. Agree: `refresh` needs no check in dom0, because fwupd already requires a signature there.
2. The exception is `update-heads`: it parses metadata fwupd never sees, usually the 3mdeb file from `--url`, and handing that file to `fwupdmgr refresh` fails once `lvfs` holds newer metadata.
3. The question: drop `update-heads`, or have it read its release from metadata fwupd already verified (the 3mdeb file would then need its own remote)?
4. Either answer removes `jcat-tool verify`, `--ignore-postquantum` and the openssl check; the next revision does it with tests in their own commit.

It ends with `Written with AI assistance (...)`. Line counts, the live log and the dates stay out of the reply.

Open points for the critic: is (b) right, or is one option clearly what he asked for? Should the reply name marmarek, or say that the only Heads firmware is from 2020?

## Decision after council round 1 (GPT 6.3 Astra: CHOICE (b), two wording points)

(b) stands: push nothing, one reply in his inline thread (kind `reply`, `in_reply_to` 4994960056). Changes from round 1, answered in round-1/RESPONSES.md:

1. Open by agreeing that dom0 should run neither OpenSSL nor `jcat-tool verify`, because fwupd already requires a signature on refresh.
2. `update-heads` parses its own download, including custom metadata given with `--url`; fwupd rejects that custom feed if `lvfs` already has newer metadata, and otherwise it replaces the stable metadata.
3. Ask directly: keep the experimental command and have it read its release from metadata fwupd already verified (a separately configured and refreshed remote instead of `--url`), or remove it? cc @marmarek.
4. No dates, counts, fwupd output, promise sentence or folds; the disclosure stays.

For the lane that implements his answer: tests in their own commit; drop dom0's `Requires: libjcat` but keep the UpdateVM's (`jcat-tool info` and `export`); run `python3 -m unittest -v test.test_qubes_fwupdmgr` and the end-to-end check from the proof page before and after.
