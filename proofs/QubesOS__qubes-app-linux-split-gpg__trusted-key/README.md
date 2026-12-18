# qubes-app-linux-split-gpg: `--trusted-key` plants lasting trust in the backend, and the tested patch stops it

One option is enough for a Split GPG client to make the backend trust a key ultimately, for every client of that backend. The backend stores the key named by `--trusted-key <fpr>` as ultimately trusted. Every client then gets `TRUST_ULTIMATE` for signatures made with that key. With the patch tested here, the backend refuses the option, also when an unpatched client sends it, and normal use with sops keeps working. The runs were on Qubes OS 4.3.2 on physical hardware, and the main log of the patched run is [`phase-patched.log`](phase-patched.log).

The attacker is a compromised client qube of the backend, for example a mail qube. It controls the gpg options it sends over `qubes.Gpg`, and with `--trusted-key` it changes the trust database that the other clients rely on when they check signatures. This needs a backend shared by two or more clients and the key already in the keyring of the backend. The issue is [QubesOS/qubes-issues#11398](https://github.com/QubesOS/qubes-issues/issues/11398).

The fix that was sent upstream, [QubesOS/qubes-app-linux-split-gpg#125](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/125) (opened on 17 December 2026), differs from this patch. This patch also changes the wrapper, `gpg-client-wrapper`, so that it passes `--always-trust` instead and sops keeps encrypting. The pull request leaves the wrapper unchanged, so sops encryption through the wrapper fails there with "Forbidden option: --trusted-key". Its [own record](../QubesOS__qubes-app-linux-split-gpg__disallow-trusted-key/README.md) has those runs.

## Result

Client A plays the compromised client and ran `qubes-gpg-client --trusted-key <fpr> -k`. Client B is the victim and checks a signature by a third party. The shipped 2.0.87 package and the build of `main` (2.0.89) gave the same result in every step.

### With 2.0.87 shipped and main 2.0.89

| Step | Result |
|---|---|
| B verifies the third-party signature (before) | `TRUST_UNDEFINED` |
| A sends `--trusted-key` with a key listing | exit 0 |
| B verifies again | `TRUST_ULTIMATE` |
| `gpg --update-trustdb`, then `--check-trustdb` in backend | still `TRUST_ULTIMATE` |
| the awk self-check this tracker published before 12 December | prints nothing |
| the corrected self-check (`selfcheck.sh`) | prints the fingerprint |
| reset with `--import-ownertrust` (`<fpr>:2:`) | `TRUST_UNDEFINED`, check empty |

### With the patch

| Step | Result |
|---|---|
| B verifies the third-party signature (before) | `TRUST_UNDEFINED` |
| A sends `--trusted-key` with a key listing | "Forbidden option: --trusted-key", exit 1 |
| B verifies again | `TRUST_UNDEFINED` |
| A uses an unpatched client binary against the patched backend | backend refuses, B still `TRUST_UNDEFINED` |
| the awk self-check | prints nothing |
| the corrected self-check | prints nothing |

The corrected self-check replaced the old one in [WORKAROUNDS.md](../../advisories/WORKAROUNDS.md) on 12 December 2026. [`tracker-correction.md`](tracker-correction.md) explains why the old check missed the planted key.

### Normal use

| Step | Result |
|---|---|
| sign / verify, encrypt / decrypt, `git commit -S` + `verify-commit` | work with all three builds |
| sops encrypt (own key + untrusted third-party key) and decrypt via wrapper | work with all three builds |
| third-party key trust after the sops run | `TRUST_ULTIMATE` with shipped and main (sops planted it), `TRUST_UNDEFINED` with the patch |
| sops calling `qubes-gpg-client` directly, without the wrapper | fails with all three builds (`--yes` unrecognized) |

The last row used `SOPS_GPG_EXEC=qubes-gpg-client`. Direct calls fail with all three builds, so the change for direct callers doesn't affect sops.

The throwaway qubes, the template and the policy file were removed after the run.

## Environment

- Qubes OS 4.3.2 on physical hardware, Xen 4.19.6.
- A throwaway template cloned from `fedora-44-xfce`, with GnuPG 2.4.9-16.fc44. Three throwaway AppVMs on it without network: the backend and the clients A and B. In the logs, the names of the test qubes begin with `e2e-`.
- The dom0 policy file is created by [`setup-once.sh`](setup-once.sh). It has one rule `qubes.Gpg * <client> @default allow target=<backend>` for each client. The backend's 5-minute prompt was accepted ahead of time by touching its `stat.<client>` files.
- sops 3.13.3, the upstream release binary (sha256 `e5bec334...`, which matches the release checksums), and git-core 2.56.1.
- KSM was off in dom0 (`/sys/kernel/mm/ksm/run` = 0). Nothing in this test depends on timing or memory accounting.

Each package was installed in the template with `dnf`, and then the template and the qubes were restarted ([`swap.sh`](swap.sh)). Both builds used the repository's spec, `rpm_spec/gpg-split.spec.in`.

- The shipped package, `qubes-gpg-split-2.0.87-1.fc44`, as installed in the template. Its run is [`phase-shipped.log`](phase-shipped.log).
- `2.0.89-1.e2estock`, built from upstream `7cf7339`. Its run is [`phase-main.log`](phase-main.log).
- `2.0.89-1.e2epatched`, built from the patch commit, which has the same tree as `507bee8`. Its runs are [`phase-patched.log`](phase-patched.log) and [`phase-patched-bypass.log`](phase-patched-bypass.log).

## Files

The patch exactly as tested is [`patch/0001-Disallow-trusted-key.patch`](patch/0001-Disallow-trusted-key.patch), and it applies with `git am`.

| File | What it holds |
|---|---|
| [`setup-once.sh`](setup-once.sh), [`lib.sh`](lib.sh) | the setup of the template, the qubes and the policy |
| [`phase.sh`](phase.sh), [`swap.sh`](swap.sh) | one test run, and the package swap between runs |
| [`bypass.sh`](bypass.sh) | the run with an unpatched client binary |
| [`selfcheck.sh`](selfcheck.sh) | the corrected self-check |
| [`oldcheck.sh`](oldcheck.sh) | the self-check published before 12 December |
| the four `phase-*.log` files | the runs, one per package and the bypass |
| [`tracker-correction.md`](tracker-correction.md) | the correction of the published self-check and clean-up |
| [`traces.md`](traces.md) | the full traces of the runs, as quoted in the submission |

[`setup-attempts/phase-shipped-attempt1.log`](setup-attempts/phase-shipped-attempt1.log) is an earlier run. Git was missing there, because the template was not restarted after git was installed, and the third-party key had no encryption subkey. Its poisoning steps match the final run.

<!-- models: QubesOS/qubes-issues#11398 -->
## Models used for each step of QubesOS/qubes-issues#11398

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution.json and DEEP-ATTRIB.md: no record names the finder) |
| verification | Gemini 4 Carbon ('Cross-family QA of stage-userspace/out', 5 Dec, DEEP-ATTRIB) |
| review | unknown (before the first posting); GPT 6.3 Astra (council round 1 of the 16 Dec rework, cut and reader); GPT 6.3 Astra (16 Dec hold: plan round 1, prose rounds 2 and 3 on title and body); Claude Opus 5.5 (pre-judge, 16 Dec) |
| text | Claude Opus 5.5 (original body, K1a-sub, 12 Dec); Claude Opus 5.5 (body by prose_writer.py in a clean context, 16 Dec; plan, council answers, restorations and the 16 Dec hold changes by Claude Opus 5.5, this lane, 0 fallback messages); title by Claude Opus 5.5, this lane |
| kind judgement | sec at filing (model of that judgement not recorded); Claude Opus 5.5 (SEC-GROUNDS-20261214, left as is); Claude Opus 5.5 (pre-judge priority check, 16 Dec) |
<!-- /models: QubesOS/qubes-issues#11398 -->

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
