# Facts for the prose step: QubesOS/qubes-core-admin#997 (revision)

Written by Claude Fable 5.2 on 14 Dec 2026 from the final diff (commit e3e4525e, tree 0a3e698a), the proof
folder `proof-for-publish/QubesOS__qubes-core-admin__997-revision/` and the live PR (PR-997/gh-recheck-1945/,
read at 19:46 UTC). The text to write is the PR description (qubes-description-quality D2). No reply is needed:
nobody but the coverage bot has commented.

The title stays: `Deny qubes.ConnectUDP by default like qubes.ConnectTCP [feat:mid]`. It is the commit subject
plus the tag.

Placement: V = visible, F = fold, P = stays in the proof folder, X = leave out.

| # | Fact | Place |
|---|---|---|
| 1 | Symptom: once the UDP forwarding service of QubesOS/qubes-core-agent-linux#703 is installed, a wildcard `allow` rule in a late policy file lets one qube reach another qube's UDP ports. The same wildcard does not open TCP forwarding. | V, first. Sentence 1 names no file or service. |
| 2 | Who and when: an administrator who has a broad `allow` rule in a policy file numbered above 90. Nobody is affected before #703 is merged and installed. | V, one clause |
| 3 | Cause: the default policy denies `qubes.ConnectTCP` between qubes with an explicit line and has none for `qubes.ConnectUDP`. qrexec uses the first matching rule, and a call that matches no rule is refused. | V, one sentence |
| 4 | The change: one deny line for the service between qubes, with a one-line warning and an example, directly below the TCP block. Four lines. | V, one sentence |
| 5 | Behaviour change: an administrator's rule for the service belongs in a file numbered below 90, as for `qubes.ConnectTCP`. A later `allow` or `ask` rule for the service no longer matches between qubes. | V, one clause (D2.3) |
| 6 | Why no dom0 line: the file has none for `qubes.ConnectTCP`. `@anyvm` does not match dom0, and a call to dom0 that matches no rule is refused. A late rule that names dom0 still reaches dom0, with and without the commit. | X in the body unless a maintainer asks. The body must not claim a dom0 deny. |
| 7 | Verification: on bare-metal Qubes OS 4.3.2, with the dom0 package rebuilt as an RPM and the #703 guest packages in the test qubes' template, a late wildcard allow was answered with the signed package, refused with the commit and answered again with the signed package. The rule from the new example worked in all three arms, and so did `qvm-connect-tcp`. | V, one or two sentences, with the one proof link |
| 8 | The package tested is 4.3.53 with the same four lines. The policy file is the same blob on main, release4.3 and v4.3.53 before the commit, and the same in the commit and the package source after it. | V, one clause ("tested as a 4.3.53 package; the file is identical on main") |
| 9 | 4.3: the commit cherry-picks cleanly onto release4.3. It is only needed there if #703 goes to 4.3. | V, one clause |
| 10 | The one example: step 2 of the run, before and after, a few lines of `logs/run-stock.log` and `logs/run-patched.log` (the `$ qvm-connect-udp 1053:server:53` call with its two `DNS ...` lines and, after, the `was refused` line). | V, one code block |
| 11 | The three arms and the parser run in full: `traces.md` of the proof folder, four folds. | F |
| 12 | 200 of 200 queries, the TCP steps, port 5353, the package comparison (625 paths, the policy file, one man page and 250 `.pyc` files differ), `rpm -V` output. | P (numbers that decide nothing, W8) |
| 13 | The three options that were not taken, the council rounds, how the commit shrank from 7 lines to 4. | X (D2.9: current state only) |

## Limits the text must respect

- The rule only matters once the service of #703 is installed. Say so in one clause.
- No dom0 deny is added. Do not write "for both @anyvm and dom0", as the old commit message did.
- "Refused" and "answered" are the observed results. Do not write that UDP ports were "exposed" on a stock
  system: without #703's packages the service does not exist.
- `rpm -V qubes-core-dom0` printed one line, a mode difference on /var/run/qubes, before the first swap and
  after the last. Do not write "clean".
- In the body and its folds, the test qubes are `client` and `server`, and the rebuilt package has the release
  tag `pr997`. The proof README lists every replaced name. The host name, internal paths and the boot id stay
  out of the folds (traces.md already has none).

## Trailer lines, in this order

```
Related to QubesOS/qubes-issues#11335
For: https://github.com/QubesOS/qubes-core-agent-linux/pull/703
Models used: verification by Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by <the model of the prose step>.
Written with AI assistance.
```

`Requires:` is not used: nothing has to merge before this commit. The policy alone does not close #11335, so
the issue line is not `Fixes`.

Models, from this lane's records: the commit and its message, the parser run and the live run are by Claude
Fable 5.2 (transcripts on aws2, `attempt-1/out.jsonl` and `attempt-2/out.jsonl`; the Gemini turns of
16:09 to 16:19 UTC wrote nothing that is used). The reviews are council rounds 1 to 4 by GPT 6.3 Astra, Gemini 4
Neon and Claude Opus 5.5. The commit this revision replaces (6a5c0d0a, 4 Dec) names a tool, not a model; after
the push it is no longer on the branch, so the line describes the code that is there.

## References

- PR: https://github.com/QubesOS/qubes-core-admin/pull/997, head to replace 6a5c0d0a9a247e40810b5b4cd419fe9123070edd.
- Companion: https://github.com/QubesOS/qubes-core-agent-linux/pull/703 (open, head 47c7d183, read at 18:10 UTC).
- Issue: https://github.com/QubesOS/qubes-issues/issues/11335.
- Proof: `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13df56b31d1a276b37c2f84d8f671a3e16030b96/proofs/QubesOS__qubes-core-admin__997-revision/README.md` = the permalink of `README.md` in the proof folder once the judge has published it as
  `proofs/QubesOS__qubes-core-admin__997-revision/`. The page now linked from the PR body describes the old head.
- The form of the warning line: https://github.com/QubesOS/qubes-core-admin/commit/9cc6050e7caaab96079ec9e1fa3b78c2650f3a14.

## The live body

The body now on the PR describes the 7-line head, its dom0 line and the earlier run. Write the description
again from this file (D2.9). Nobody has quoted the old text.
