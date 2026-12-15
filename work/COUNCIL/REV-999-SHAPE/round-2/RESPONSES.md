# Round 2 (shape) responses, REV-999-SHAPE

Author of the patch and of these answers: anthropic/claude-fable-5-2 (lane REV-999-DEDUP). The round is clean:
three valid critiques, no blocking point, three times `ship`. The non-blocking points are answered below with the
same four outcomes as in round 1. None of them changes the patch, so the reviewed artifact is the one that ships.

| | commit | tree | patch sha256 | `git diff --shortstat` against main `54618967` |
|---|---|---|---|---|
| Round 2, and after these answers | `8ec7b5ccad37beccddc9c6610dbf6289621c434e` | `66e8a93b8dc23cb6823d4fa5112b6f765243a8ed` | `f2ec52850ae981ff13b1dd55b165111ddb0805a55ad2584d46c16a170f814e62` | 4 files changed, 111 insertions(+), 14 deletions(-) |

Evidence paths are relative to the lane dir `/srv/qubes-lab/runs/completion-20261212/REV-999-DEDUP/`.

## openai/gpt-6.3-astra (verdict: ship)

Blocking: none.

Non-blocking

1. Smallest fix; keep the implementation. REJECTED (no change): none asked.
2. Owner and the second pass over the rules; no scheduling hunk can go on its own. REJECTED (no change): none
   asked.
3. Existing helpers and fixtures are reused; keep that. REJECTED (no change): none asked.
4. Delete neither `test_010_auto_expire_removed_vm` nor `test_190_domain_load_firewall_broken`. REJECTED (no
   change): both stay.
5. Retain the test corrections and disclose the persistence changes (an expiry now writes a disposable's remaining
   rules to disk and overwrites manual edits of the XML). FIXED in the text, no code: the commit message already
   says that the timer no longer reloads the file and why, and `planned/pr-body.md` now has the sentence "The
   timer no longer reloads the file, because a disposable has none." `NOTES.md` lists both effects under
   "Decisions a reviewer might question".

## anthropic/claude-opus-5-5 (verdict: ship)

Blocking: none.

Non-blocking

1. `qubes/tests/firewall.py:593`, `fw.rules = list(rules)` is redundant now that `save()` rebinds `self.rules`;
   revert to main's `fw.rules = rules`. REJECTED, with a run: with main's line the test passes on the revised
   code, as the critic says, but it also passes when `save()` keeps expired rules in `self.rules`
   (`logs/probe-test006.txt`, last case). The test's own `rules.pop(2)` then removes the rule from the firewall's
   list too, and the last comparison is a list with itself. With the copy that variant fails. So the copy is what
   lets the test notice a missing purge. The round-1 critique of the same model had measured the same thing
   ("Without the copy, `test_006` also passed when `save()` stopped dropping expired rules").
2. The commit body has 12 lines and the repository's p90 is 9; move the `test_006` sentence to the PR text.
   REJECTED for the commit, done for the PR text. The body has 9 text lines (12 with the two blank lines and the
   issue line), and `style_check.py --kind commit-msg` reports nothing about it (`logs/style-check.txt`). Marek
   merges each commit as written and the PR text never reaches history (the guide, section 5), so the reason for
   editing his existing test has to be in the commit that edits it. The PR text now says it as well, as the test
   rule asks: "The existing expiry test changes because it never ran its timer."
3. The handler also runs in offline apps (backup restore); harmless, no change. REJECTED (no change): none asked.
   Offline no timer is armed, and the handler only reads the file.
4. `test_006` depends on wall-clock sleeps with about 1 s of margin; keep it and watch for flakes. REJECTED (no
   change): none asked. Measured: 30 of 30 runs passed in a row on a host with a load average of 12 on 16 CPUs
   (`logs/repeat-test006.txt`). It also passed in the 9 revert-check variants where it should, and in the
   whole-suite run.

Points from its numbered answers

5. An already-expired rule passed to `admin.vm.firewall.Set` leaves memory at once, not when the timer fires.
   REJECTED (no change): on main the timer fires in the same loop iteration and the rule is gone after its reload,
   and no reader shows an expired rule in between.
6. Every `firewall.xml` is read when `qubes.xml` loads, and a broken one logs a warning at each start. REJECTED (no
   change): this is what "simply always load firewall on domain load" asks for, and the PR text names the warning.

## ai-gateway/gemini/gemini-4-neon (verdict: ship)

Blocking: none.

Non-blocking

1. `test_010_auto_expire_removed_vm` calls the private `_expire_rules()` directly; leave as it is, or rework it if
   it is touched again. REJECTED (no change): left as it is, for the reasons in round 1 (the only test that fails
   without the removed-qube check; it checks two visible effects).
2. The last `assertRaises` block of `test_190_domain_load_firewall_broken` passes on main on its own; acceptable
   to keep. REJECTED (no change): kept. It is the only assertion that fails if the handler falls back to the
   default rules (`logs/unit/arms/domain-load-defaults.txt`).

Points from its numbered answers

3. If `replace_file()` fails, the expired rules are already gone from `self.rules`. REJECTED (no change): every
   reader skips expired rules, as answered in round 1.

## After the round

The skills and the repository's own guide were replaced on the lane host at 15:17 UTC, while this round ran. The
commit was checked against the new versions afterwards (`NOTES.md`, section "Checked against the repository's
guide"). The critics of this round had the same guide as an input. `style_check.py` reports no failure on the tree.

Its linguistic detectors need spaCy, which the host lacked, so they first ran at 15:38 UTC. In the commit body
they flagged two semicolons and one sentence with a long subject. Those were fixed by amending the message only:
commit `8ec7b5cc` became `b9dea620aa5313c03e1ee24a959e08c4feabbf35`, the tree is still
`66e8a93b8dc23cb6823d4fa5112b6f765243a8ed`, and `git diff` between the two commits is empty. The patch file
changed with the message (sha256 `5fd893c07c6667e48900d2c842d4e83248dc742f789aae3d38c28db5d2a3f16e`), so round 3
runs on that file. The subject, the second paragraph's wording and the issue line are as reviewed here; the second
and third sentence of the first paragraph are new.
