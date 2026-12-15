# Clarity judgement: QubesOS/qubes-builder-gentoo#15

Checked against: live PR (open, ready, head `5c2610a`, base `main` `c668a71` = current upstream main, no comments or reviews), its diff, QubesOS/qubes-issues#11386 (open), and the tracker proof folder at `e1343c1`.

Verdict: the planned body needs changes before the PATCH. The final version is in `QubesOS__qubes-builder-gentoo__15.final-body.md`.

## What a maintainer needs first
Who can attack this and what they get: someone on the network path (the fetch is plain HTTP) can make the stage3 check pass for a tarball they choose, and the builder then extracts it as root. The planned first line names the mechanism (`gpg --verify` followed by raw `awk`) but not the result. It also leaves out the trick that makes the attack work: stock awk reads every `SHA512 HASH` line, so the attacker uses a Gentoo-signed file that has no SHA512 section of its own. A reviewer will ask "why doesn't the real hash line fail sha512sum?" unless that sentence is there.

## Diff coverage gaps in the planned body
- HTTPS and `gpg --decrypt` with the stricter awk are covered.
- The `GENTOO_MIRROR` `+<KEY_FPR>` enforcement appears only inside the long test sentence. It is a **behaviour change**: an unkeyed `GENTOO_MIRROR` used to be accepted and now aborts the build. That has to be said plainly, up front.
- The Portage regex fix is hidden in a parenthesis. It is actually the most user-visible change: stock picks a broken URL on the current mirror listing. I ran a two-line `curl | grep` check today against https://distfiles.gentoo.org/snapshots/ (stock pattern gives `portage-20261211.tar.bz2" title="portage-20261211.tar.bz2`, new pattern gives `portage-20261211.tar.bz2`). That check is decisive and copy-pasteable, so it goes in the visible text.
- Not mentioned at all: the snapshot listing used to hardcode `http://distfiles.gentoo.org` and now follows `GENTOO_DISTFILES`.

## Evidence placement
- The visible text is one ~170-word sentence of version and stat soup. Replace it with a three-row before/after table that quotes the decisive lines verbatim (`stage3-...: OK` with rc=0 compared with `Wrong checksum` with rc=1, `PORTAGE_BINHOST=...` written compared with `Refusing GENTOO_MIRROR ...`, and the live bootstrap). Then add a short "Tested" paragraph with the versions.
- The before and after folds repeat the same 13-line header because they come from one run. Merge them into one fold built from the single combined log (`e2e-ab-tampered-digests.log`).
- The regression fold has about 30 lines of container mount table (overlay paths). That buries the point and adds nothing. Cut it with an explicit omission marker. The full file stays linked.

## Questions the planned body raises and doesn't answer
- `[: : integer expected` at line 7: the script was run directly, so `VERBOSE` and `DEBUG` were unset (qubes-builder normally sets them). Add one line saying so.
- `[expired]` on the Gentoo keys: this shows on stock and on the PR alike, and the PR doesn't change it. Add one line saying so.
- `e2e-prepare-chroot-base.log` (linked for the build output) starts with an earlier A/B attempt in which stock and patched both stopped with rc=8/rc=32 because of harness setup errors. A reviewer who opens it will see that. Add one sentence saying the A/B was rerun and which log holds the counted run (the rule about keeping what first looked bad).

## Kept unchanged
`Fixes QubesOS/qubes-issues#11386`, the tracker permalinks at `e1343c1`, the versions (Fedora 45, gnupg2 2.4.9-18, wget2-wget 2.3.0-3), the stock and PR SHAs, every verbatim trace line apart from the trimmed mount table, and `Written with AI assistance.` as the last line. The untested scope is now explicit: container only, script run directly rather than through `make template`, and the full template build (`02_install_groups.sh`/`04_install_qubes.sh`) not run (the proof README says this but the planned body didn't). No media: this is a terminal flow, so verbatim text is right.
