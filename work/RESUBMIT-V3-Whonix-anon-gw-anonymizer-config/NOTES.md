# Lane notes: RESUBMIT-V3-Whonix-anon-gw-anonymizer-config

skills loaded: qubes-code-quality, qubes-submission-council (SKILL.md read in full) 2026-12-16T05:14Z; qubes-description-quality and clear-human-communication not needed, because no text was written for posting.
guide read: anon-gw-anonymizer-config - no guide exists (neither references/repos/anon-gw-anonymizer-config.md nor STYLE-*/repos/ on the lab host); closest Whonix guides are qubes-core-admin-addon-whonix and qubes-template-whonix, not relevant to a profile file. 2026-12-16T05:15Z
Model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5, every assistant message in out.jsonl; no refusal fallback).

## Freshness and duplicates
- Whonix/anon-gw-anonymizer-config master d498a4a6 = the PR's base; refs/pull/11/head 149e7a22 = snapshot head (git ls-remote, 16 Dec).
- Our items: submissions.md lines 117 (#11) and 226 (#10); JUDGE-QUEUE has L5b-anon-gw-anonymizer-config-11-body (done, pr-body-edit of 13 Dec) and RESUBMIT-V3-ISSUES-other-5-anon-gw-anonymizer-config-10 (issue-edit of #10, queued). No other open PR touches this file.

## Owner note (C1.2)
1. Owner: onion-grater `FilteredControlPortProxySession.handle()` / `match_and_parse_filter()` decides which key applies to which client; the profile file only supplies values.
2. Existing helper: none needed; the key the code reads is `apparmor-profiles`.
3. Siblings: all example profiles in Whonix/onion-grater use `exe-paths` (maintainer revert 196c69c).
4. Places this patch would change: one profile file. Same-job count: `apparmor-profiles: ['*']` 0 places on base, 1 on head; `exe-paths` 1 on base, 1 on head.

## Scratch check
tmp/scratch/check.py (onion-grater's verbatim match expression): base loopback False / remote True; head loopback True / remote True.

## Shortstat
PR head vs base: 1 file changed, 3 insertions(+), 1 deletion(-). After this lane: unchanged (nothing queued).

## Resume (withdraw #11, close #10)
skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-16T06:23Z
Model: Claude Opus 5.5 (PI_MODEL=claude-opus-5-5).
