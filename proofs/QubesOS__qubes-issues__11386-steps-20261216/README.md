# Steps of qubes-issues#11386, run on 16 Dec 2026

A Gentoo template build trusts unsigned hash lines appended to a signed `.DIGESTS` file ([QubesOS/qubes-issues#11386](https://github.com/QubesOS/qubes-issues/issues/11386)). So an attacker who controls a Gentoo mirror or the network path can make the build extract a stage3 tarball of their choice, without any signing key. Only Gentoo template builds are affected. I reproduced it with the build script alone: it accepted such a file and extracted a dummy tarball.

I ran the issue's script as written on Ubuntu 24.04 with GnuPG 2.4.4 and Git 2.43, then the same script with the head of the fix PR [QubesOS/qubes-builder-gentoo#15](https://github.com/QubesOS/qubes-builder-gentoo/pull/15).

| `prepare-chroot-base` | Signature of the stage3 list | Appended hash | Dummy tarball extracted |
|---|---|---|---|
| `main` at `c668a71` | good | accepted (`OK`) | yes, `chroot/MODIFIED` exists |
| PR #15 head `5c2610a` | good | refused (`Wrong checksum`) | no |

On the stock script the run exits 1 after the extraction, because the dummy tarball has no `etc` directory. The script serves the files from a local web server, so it needs no network attacker.

Files: [repro.sh](repro.sh) and [run-stock.log](run-stock.log) for `c668a71`, [repro-pr15.sh](repro-pr15.sh) and [run-pr15.log](run-pr15.log) for PR #15. The logs show the working directory as `~/repro`. KSM was on in the host, and the result doesn't depend on timing or memory.

Models used: verification run and this page by Claude Opus 5.5.

Written with AI assistance: an AI agent ran the steps and wrote this page, and no step was checked by hand.

<!-- models: QubesOS/qubes-issues#11386 -->
## Models used for each step of QubesOS/qubes-issues#11386

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown model; an AI agent in the 9-12 Dec audit passes (attribution.json and DEEP-ATTRIB.md leave the finder unknown; the earliest record of this bug's test is the Gemini 4 Carbon session 'Carbon audit stubdom-legacy+wayland+gentoo+pkgs', whose outputs held 71% of proofs/QubesOS__qubes-issues__11386-11388 on 11 Dec 09:05 UTC, counted as verification, not discovery) |
| verification | Gemini 4 Carbon (first run of the forged-.DIGESTS test, 11 Dec, DEEP-ATTRIB); Claude Opus 5.5 (proof folder 11386-11388, TR-issues, 12 Dec); Claude Opus 5.5 (re-run of the issue's script with stock c668a71 and PR #15 head 5c2610a, 16 Dec, this lane) |
| proof page | Claude Opus 5.5 (proofs/QubesOS__qubes-issues__11386-steps-20261216, 16 Dec, this lane) |
| review | unknown (before the first posting); GPT 6.3 Astra (council rounds 1-2 of the 16 Dec rework, cut and reader); GPT 6.3 Astra (16 Dec hold: plan round 1, prose round 2); Claude Opus 5.5 (pre-judge, 16 Dec) |
| text | Gemini 4 Neon (original body, 11 Dec, DEEP-ATTRIB); Claude Opus 5.5 (edits by TR-issues and CL-qi, 12 Dec); Claude Opus 5.5 (body by prose_writer.py in a clean context, 16 Dec; plan, council answers, restorations and the 16 Dec hold changes by Claude Opus 5.5, this lane, 0 fallback messages) |
| kind judgement | GPT 6.3 Astra with Gemini 4 Neon as refusal fallback (SEC-KIND-SWEEP-20261214, proposed sec:mid); Claude Opus 5.5 (SEC-KIND-XFAM, confirmed sec:low); Claude Opus 5.5 (pre-judge priority check, 16 Dec) |
<!-- /models: QubesOS/qubes-issues#11386 -->
