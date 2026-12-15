# Responses, council round 2 (patch), EXP-U45-02-FABLE

Author: anthropic/claude-opus-5-5. The third critic was configured as anthropic/claude-fable-5-2 but ran as claude-opus-5-5 (the author's own model), so it is not an independent review; the independent critiques are Astra (OpenAI) and Gemini 4 Neon (Google).

Reviewed head 6bf1b5f (tree 179add91). Revised head a86acc0099e360be27ad15a7ef724949a0bf6d40, tree 0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187. `git diff --shortstat origin/main`: before and after, "2 files changed, 8 insertions(+), 1 deletion(-)": the revision changed one test line and the commit message, no growth.

## openai/gpt-6.3-astra

- A2-B1 (live verification pending) accepted. Running on the reviewed tree: the stock arm (package built from `main` 71aa245), the patched arm (package built from a86acc0), the reverted arm, and `tests/test.yml` plus `tests/cleanup.yml` in three arms. Each records cancel, accept, normal `qubes.Gpg` use, and the second client's result with validity. The proof goes into the prose round's context.
- A2-B2 (validity limit missing) fixed in the commit message: "The other clients of that vault then get a good signature, with unknown validity, for data signed with such a key." The stock arm records gpg's `[unknown]` and the TRUST line, and the text is corrected if the run shows otherwise.
- A2-N1 fixed: the body opens with "A compromised client qube can add public keys to the vault keyring without the user noticing.", and "every" became "each configured client".
- A2-N2 fixed: "Qubes OS ships no rule that allows this call." (live: `AccessDenied (no matching rule found)` before the playbook, and no policy file mentions the service).
- A2-N3 fixed: "Ask instead, as qubes-gpg-import-key(1) describes. Keeping target= makes the prompt offer only the vault."
- A2-N4 fixed with the reason kept: "Leave out default_target=, since the Split GPG documentation warns that a preselected target makes these prompts easier to accept by mistake."
- A2-N5 partly fixed in the test: the assertion now matches a whole line, `in (_gpg_policy.content | b64decode).splitlines()`, so a later `default_target=` or any other suffix fails it. The existing "allows client to vault" assertion stays as it is: it predates this bug, and rewriting it is churn outside the fix (C3.3).
- A2-N6 accepted: the arm script shuts the vault down after the baseline check and prints the vault state just before the import.
- A2-N7 agreed: nothing else changes.
- A2-N8 recorded. The prefix WARN comes from the checker's sample; `split_gpg:` is used by c83494b, f915211 and 15f86a0 on `main`. The shape checker's "0 changed non-test code lines" doesn't count `.j2`; `git diff --numstat` shows 1/1 in the template and 7/0 in the test. Proof links, folds, disclosure and the rerun-the-playbook note stay in the PR text.

## ai-gateway/gemini/gemini-4-neon

- G2-B1 fixed: the long sentence is split and the validity limit added (see A2-B2).
- G2-B2 fixed: the man page is cited only for the dom0 confirmation; `target=` has its own sentence.
- G2-N1 fixed in the test: whole-line match (see A2-N5).
- G2-N2 fixed: no colon after `default_target=`, and "Split GPG documentation" as the docs page calls itself.
- G2-N3 fixed: "Qubes OS ships no rule that allows this call." refers to what Qubes OS ships, not to installing the collection; prefix WARN recorded (see A2-N8).

## anthropic/claude-fable-5-2 (ran as claude-opus-5-5)

- F2-N1 fixed: "The other clients of that vault then get a good signature, with unknown validity"; gpg runs in the vault, so the text no longer says it runs in the clients.
- F2-N2 fixed (see G2-B2).
- F2-N3 fixed: "the Split GPG documentation".
- F2-N4 fixed: "qubes.Gpg keeps its allow rule, because the vault asks before it serves a client."
- F2-N5 recorded (see A2-N8).
- F2-N6 rejected: with `.splitlines()` the one-line quoted form is 138 columns, over the 120 limit in `.yamllint`; the folded `>-` form stays.
- F2-N7 accepted: the test fix changed the tree to 0713fb8d. The packages and runs use commit a86acc0 on that tree; the RPM content (playbooks and roles) is the same as for 179add91.
