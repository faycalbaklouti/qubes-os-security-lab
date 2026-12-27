# QubesOS/openqa-tests-qubesos#71 package version check

## Commits

- Base: `9678470cddca`
- Before: `5985101277af`
- Tested unsigned: `57a041efaef3`
- Final GPG-signed: `2e5bcce19c43` (key `C639016166787AC6`)

The final signed commit has the identical tree `9b7ac14484085273aa8434d32db6b6da157e26f0` as the tested unsigned commit. `after.log` and `syntax.log` come from `57a041efaef3`. `commit.patch` is exported from signed `2e5bcce19c43`.

## Method

Both changed Perl files were checked with `perl -c` in a Perl 5.38.2 and Mojolicious 9.35 harness. The harness used minimal `basetest` and `testapi` stubs and the real mapping file. It compared `5985101277af` with `57a041efaef3` over 9 cases. All 18 outcomes matched what was expected, and matching RPM and dpkg lists pass on both.

## Results

| Case | Before | After |
|---|---|---|
| Arch-only, Dom0-only, empty or missing list | fail | skip (green) |
| Matching versions plus an empty win10 line | fail | pass |
| Version mismatch or failed upload | fail | fail |

## Not tested

This revision wasn't re-run on live openqa.qubes-os.org. The earlier `5985101277af` was tested on a private openQA instance against update job lists 209510 and 204519 ([earlier openQA proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0fef38fe966cd289754a306b17d5ae1945285736/proofs/QubesOS__openqa-tests-qubesos__package-versions-check/README.md)).

## Files

- [before.log](before.log): before-fix run
- [after.log](after.log): after-fix run
- [syntax.log](syntax.log): `perl -c` on both changed Perl files
- [commit.patch](commit.patch): patch exported from signed `2e5bcce19c43`
- [revision.diff](revision.diff): diff from `5985101277af` to `57a041efaef3`
- [verify_check_packages_versions.pl](verify_check_packages_versions.pl): harness
- [code-review.md](code-review.md): independent code review, staged in the published proof folder

<details><summary>Models used</summary>

- Initial commit and private openQA test: Claude Opus 5.5
- Initial review: GPT 6.3 Astra
- Code revision and Perl harness: GPT 6.3 Astra
- Independent code review: Gemini 4 Carbon
- PR body, reply and this page: Claude Sonnet 5.6
- Prose review rounds 1 and 2: Gemini 4 Carbon

</details>

Written with AI assistance: Claude Opus 5.5 wrote the initial commit and ran private openQA checks, GPT 6.3 Astra revised and tested it, Gemini 4 Carbon reviewed code and text, and Claude Sonnet 5.6 wrote this page, with no check by hand.
