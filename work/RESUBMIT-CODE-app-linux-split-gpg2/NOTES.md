# RESUBMIT-CODE-app-linux-split-gpg2 lane notes

WORKING: RESUBMIT-CODE-app-linux-split-gpg2 - setup and investigation

model: this session runs on Claude Opus 5.5 (anthropic/claude-opus-5-5; the writer gate chose it while Fable 5.2 access is constrained, see /srv/lanes/.fable.state and family.note). Two short retries ran on the same model through ai-gateway-anthropic/claude-opus-5-5.
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-15T11:48Z
guide read: qubes-app-linux-split-gpg2 (references/repos/qubes-app-linux-split-gpg2.md and families/apps.md) 2026-12-15T11:48Z
rules read: /srv/lanes/rules/REVIEW-RULES.md, PROOF-RULES.md, JUDGE-QUEUE/README.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md 2026-12-15T11:55Z

## Inputs
- PR: https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43, head e1983c03b8c3d1dfc2d233dc1d00a394dade4d02, base main c72f19ce425e16f5120322422c52ad1568ffcbb2 (git ls-remote on 15 Dec: main unchanged).
- Snapshot taken_at 2026-12-15T11:00:23Z: no reviews, one codecov bot comment, no maintainer comment on the PR or on QubesOS/qubes-issues#11366 (labels there: C: split-gpg2, P: default, affects-4.3, cryptography, needs diagnosis, pr submitted).
- Our records: tracker docs/submissions.md lines 213-214; proof folder proofs/QubesOS__qubes-app-linux-split-gpg2__43/ (bare metal 4.3.2, 12 Dec). No JUDGE-QUEUE item, claim, done or held record for this PR before this lane.

## Session 2 (resumed 2026-12-15T14:06Z)

model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, provider anthropic), the writer gate's choice while Fable 5.2 access is constrained.
resume check: the first attempt (11:46-13:10Z) only investigated (no lab VM, lock, build or monitor was started; checked in attempt-1/out.jsonl); it ended on provider errors ("model suspended" then gateway ECONNRESET, 20 turns in a row).
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-15T13:30Z
guide read: qubes-app-linux-split-gpg2 (references/repos/qubes-app-linux-split-gpg2.md, families/apps.md) 2026-12-15T13:30Z
rules read: DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md 2026-12-15T13:30Z

WORKING: RESUBMIT-CODE-app-linux-split-gpg2 - decision and plan

- Snapshot taken_at 2026-12-15T13:08:50Z: PR 43 and qubes-issues#11366 last updated 2026-12-12T13:56Z; no review, only the codecov bot. main c72f19ce, PR head e1983c03 (git ls-remote 15 Dec).
- Baseline on main (aws2, gpg 2.4.4, Python 3.12, pylint 4.2.0, mypy 2.4.1): ./run-tests.sh --coverage 27 tests OK (1 skipped); pylint 10.00/10; mypy --strict no issues (work/base-*.log).
- Reproduced on main (C1.1): new TC_Server.test_015_key_usage fails at the first PKDECRYPT after SETKEY <[SC] primary>: b'S INQUIRE_MAXLEN 4096\n' != b'ERR 67108989 Wrong key usage\n' (work/arm-base.log).
- GnuPG 2.4 hidden recipients, measured on main: gpg sends SETKEY <[SC] primary> + PKDECRYPT before the [E] subkey; prompt hook called twice (work/probe-base.log). So refusals must be error replies that keep the connection (command_SCD precedent), not Filtered.
- Decision: rewrite (PR-43/DECISION.md). Plan: option C (PR-43/PLAN.md).
- Duplication (C3.7): keygrip lookup with refresh: 1 place on base, 2 on the PR head (_lookup_key, setkeydesc); target 1.
- shortstat before (main...PR head): 2 files changed, 403 insertions(+), 14 deletions(-).


## Session 3 (resumed 2026-12-15T14:57Z after the orchestrator's STATUS check)

model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5); the 14:2xZ status turn ran on the refusal fallback openai/gpt-6.3-astra (no code or text).
resume check: council round 1 (started 14:07Z as a monitor-backed command) never got a critic slot (43 critics running, cap 42 for RESUBMIT items) and died at the monitor's 1-hour deadline; restarted detached (bash session) at 15:14Z after the plan fix below. The fix itself was not written yet (only test_015). perf3bm: the five sg2-* throwaway qubes from 14:18Z were halted, boot_id 7824a2b8 unchanged, no lock needed (no dom0 package change).
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-15T15:35Z (the code edit at 15:16Z came before this reload; the diff was re-checked against C0-C8 after it, see below)
guide read: qubes-app-linux-split-gpg2 (references/repos/qubes-app-linux-split-gpg2.md) 2026-12-15T15:35Z

WORKING: RESUBMIT-CODE-app-linux-split-gpg2 - code, tests, end-to-end proof

- Capability letters measured with gpg 2.4.4 (--quick-add-key): sign s, encr e, auth a, renc r, time and group no letter, cert primary cESCA. r = restricted encryption (ADSK), gpg decrypts with it (pubkey-enc.c "ADSK key has been used for decryption"). PKDECRYPT accepts e or r; PLAN.md and DECISION.md updated before the council restart (PR head accepts only e).
- Code (option C): GPGErrorCode.WrongKeyUsage, GpgServer.key_capabilities (set in setkeydesc()), refuse_wrong_key_usage() called by command_PKDECRYPT (b'er') and command_PKSIGN (b'sca') before request_timer(). 25 non-test lines.
- Duplication (C3.7): keygrip lookup with refresh: 1 place on base, 1 on the revision (setkeydesc only). Error reply via fake_respond(): reused, as command_SCD/command_AGENT_ID.
- Test: TC_Server.test_015_key_usage, raw Assuan only (32 lines). The gpg --throw-keyids part was dropped: Debian 12 builds run the unit tests (pybuild) and with GnuPG 2.2.40 that decryption already fails on main (client sends SCD GETINFO version, command_SCD filters it; work/deb12/deb12-main-hidden.log). Follow-up tracker note, not this PR.
- Three arms (aws2, gpg 2.4.4): main FAIL (b'S INQUIRE_MAXLEN 4096\n' != b'ERR 67108989 Wrong key usage\n', work/arm-base.log), revision OK (work/arm-fix.log), revision with __init__.py from main FAIL, same line (work/arm-revert.log).
- CI: ENABLE_SLOW_TESTS=1 ./run-tests.sh --coverage 28 OK (1 skipped); pylint 10.00/10; mypy --strict clean (work/fix-*.log). Debian 12 container (gpg 2.2.40, Python 3.11.2): 28 OK (1 skipped) on the final tree; main test_015 FAIL (work/deb12/).
- One Debian run failed TC_Termination.test_003_agent_kill (2 s wait, load 33 on 32 cores); 30/30 on main and 30/30 on the revision afterwards. Existing timing-dependent test, untouched by this change; follow-up note.
- Commit c385da23ebae28dcc630769c69dd7938d5211c19 (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned, no trailer), tree bab8823b553f6e368aea4063fbbedf28d61967fc, branch fix/enforce-openpgp-key-usage. style-check --kind commit-msg: 0 failures, 0 warnings.
- shortstat after (main...revision): 2 files changed, 57 insertions(+) (before: 403 insertions, 14 deletions).
- RPM: split-gpg2-1.1.17-1.fc44.rsg2pr43.noarch.rpm from c385da23 (sha256 ee4e6422...), Fedora 44 container with builderv2's generate-spec; splitgpg2/__init__.py sha256 prefix 52e77e8cf9c89c22 (main and official 1.1.16: ea28a91d0aa360af).
- End to end on perf3bm (Qubes OS 4.3.2 bare metal, Xen 4.19.6, dom0 6.18.66, boot_id 7824a2b8, KSM not used by the test; no timing claims), 15:31-15:33Z: stock 1.1.16 A/B valid signature without PKSIGN prompt, C signed with [E]; revision A/B/C ERR 67108989 Wrong key usage; reverted (1.1.16 reinstalled) same as stock. Normal use identical in all arms (decrypt normal and --throw-keyids for RSA and ed25519/cv25519, sign denied exit 2, sign approved Good signature); PKDECRYPT auto-allowed 6 on stock vs 4 with the revision. ed25519 signing "No secret key" in all arms = subkey-only qubes-auto-keyring by design (diag in work/e2e/log/diag-ed25519.log).
- Council round 2 (patch) started 15:44Z in parallel with round 1 (both waiting for slots).

- 15:30:25Z my perf3bm state check ran `qvm-run -u root sg2-tpl-stock true`, which started the stock template; it stayed running (idle, no change) through both run_all passes. AppVMs started while their template runs use the template's last committed root volume, and each arm log prints the installed split-gpg2 version, so no result changes. Shut down at cleanup.
- Council round 1 (plan): GPT 6.3 Astra blocking (3 points; RESPONSES-r1.md draft). Round 2 (patch on 866c92cd): Gemini 4 Neon blocking (test_016 hangs up mid-inquiry and pins INQUIRE_MAXLEN; stale capabilities after RESET); Gemini 4 Carbon timed out at 900 s (empty, not done).
- Accepted RESET: two families blocked on it; C3.3 (without it, RESET then PKDECRYPT/PKSIGN with no key can answer "Wrong key usage" where main prompts and then returns the agent's error). command_RESET() sets key_capabilities = None after forwarding RESET. Arms: no-reset copy fails test_015 (b'ERR 67108989 Wrong key usage\n' != b'ERR 67108881 No secret key <GPG Agent>\n'); no-r copy fails test_016; main fails test_015; revision passes both.
- Measured agent replies (GnuPG 2.4.4 and 2.2.40): RESET then SETHASH and PKSIGN -> ERR 67108881 No secret key <GPG Agent>; renc PKDECRYPT then END -> ERR 16777281 Invalid object <gcrypt> (2.4.4).
- Commit 13b6c3352b7ae74c2b174ea3395a046af9664c44, tree cebb9a7ef9a86da0a785fa02c7d4e98b763c670d; shortstat 3 files changed, 93 insertions(+), 1 deletion(-) (growth from 57: test_016 and the RESET check (round 1 and 2 points), the RESET line, the config note). style-check commit-msg 0/0, shape 0/0.
- CI on 13b6c335 tree: setup.py build OK, 29 OK (1 skipped), pylint 10.00, mypy clean; Debian 12: 29 OK (2 skipped).
- RPM split-gpg2-1.1.17-1.fc44.rsg2pr43b from 13b6c335 (sha256 f5409885...), __init__.py prefix f7dd5dc5846d28a8; e2e run 2 started 16:44:37Z. Earlier run logs kept in work/e2e/log-c385da23/.
- Council round 3 (patch on 13b6c335) started 16:43Z.
