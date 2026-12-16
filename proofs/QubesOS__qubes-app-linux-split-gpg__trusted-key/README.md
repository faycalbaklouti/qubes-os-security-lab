# qubes-app-linux-split-gpg: `--trusted-key` plants lasting trust in the backend (end-to-end proof)

A Split GPG client that sends `--trusted-key <fpr>` makes the backend store that key as ultimately trusted; afterwards every client of the backend gets `TRUST_ULTIMATE` for that key's signatures. With the patch the backend refuses the option, also from an unpatched client, and normal use including sops keeps working.

## Environment

- Real hardware, Qubes OS 4.3.2, Xen 4.19.6. Throwaway template `e2e-k1a-tpl` (clone of `fedora-44-xfce`, GnuPG 2.4.9-16.fc44) and three throwaway AppVMs on it without network: backend `e2e-k1a-vault`, clients `e2e-k1a-gpga` (attacker) and `e2e-k1a-gpgb` (victim).
- dom0 policy `/etc/qubes/policy.d/29-e2e-k1a.policy` (in `setup-once.sh`): `qubes.Gpg * <client> @default allow target=e2e-k1a-vault` for both clients. The backend's 5-minute prompt was pre-accepted by touching its `stat.<client>` files.
- Packages, each installed in the template with `dnf`, then template and qubes restarted (`swap.sh`):
  - `qubes-gpg-split-2.0.87-1.fc44` as shipped in the template (`phase-shipped.log`)
  - `2.0.89-1.e2estock` built from upstream `7cf7339` with `rpm_spec/gpg-split.spec.in` (`phase-main.log`)
  - `2.0.89-1.e2epatched` built from the patch commit, same tree as `507bee8` (`phase-patched.log`, `phase-patched-bypass.log`)
- sops 3.13.3 upstream release binary (sha256 `e5bec334...`, matches the release checksums), git-core 2.56.1.
- KSM: off in dom0 (`/sys/kernel/mm/ksm/run` = 0); nothing in this test depends on it.

## Result

| Step | 2.0.87 shipped | main 2.0.89 | patched |
|---|---|---|---|
| B verifies third-party signature (before) | `TRUST_UNDEFINED` | `TRUST_UNDEFINED` | `TRUST_UNDEFINED` |
| A: `qubes-gpg-client --trusted-key <fpr> -k` | exit 0 | exit 0 | "Forbidden option: --trusted-key", exit 1 |
| B verifies again | `TRUST_ULTIMATE` | `TRUST_ULTIMATE` | `TRUST_UNDEFINED` |
| A uses an unpatched client binary against the patched backend | | | backend refuses, B still `TRUST_UNDEFINED` |
| `gpg --update-trustdb`, then `--check-trustdb` in backend | still `TRUST_ULTIMATE` | still `TRUST_ULTIMATE` | n/a |
| tracker's published awk self-check | prints nothing | prints nothing | prints nothing |
| corrected self-check (`selfcheck.sh`) | prints the fingerprint | prints the fingerprint | prints nothing |
| reset with `--import-ownertrust` (`<fpr>:2:`) | `TRUST_UNDEFINED`, check empty | same | n/a |
| sign / verify, encrypt / decrypt, `git commit -S` + `verify-commit` | work | work | work |
| sops encrypt (own key + untrusted third-party key) and decrypt via wrapper | work | work | work |
| third-party key trust after the sops run | `TRUST_ULTIMATE` (sops planted it) | `TRUST_ULTIMATE` | `TRUST_UNDEFINED` |
| sops with `SOPS_GPG_EXEC=qubes-gpg-client` (no wrapper) | fails (`--yes` unrecognized) | fails | fails |

The last row means sops can't use `qubes-gpg-client` directly with any version, so the patch's behaviour change for direct callers does not affect sops.

The throwaway qubes, template and policy file were removed after the run (see the lane summary).

## Files

`setup-once.sh`, `lib.sh`, `phase.sh`, `swap.sh`, `bypass.sh`, `selfcheck.sh` (corrected check), `oldcheck.sh` (published check), the four `phase-*.log` files, and `tracker-correction.md`. `setup-attempts/phase-shipped-attempt1.log` is an earlier run in which git was missing (template not restarted after installing it) and the third-party key had no encryption subkey; its poisoning steps match the final run.

`patch/0001-Disallow-trusted-key.patch`: the patch exactly as tested (applies with `git am`). `traces.md`: the full traces of the runs, as quoted in the submission.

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
