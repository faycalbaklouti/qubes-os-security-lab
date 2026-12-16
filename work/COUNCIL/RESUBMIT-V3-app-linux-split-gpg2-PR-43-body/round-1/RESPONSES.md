# Prose round 1 responses, QubesOS/qubes-app-linux-split-gpg2#43 description

Text written by `prose_writer.py` in a clean context (model record: `claude-opus-5-5`) from `PR-43/FACTS.md`, the final series and three merged bodies by the repository's maintainers (#24 and #25 by HW42, #26 by marmarek). The one disclosure sentence was added by this lane (Claude Opus 5.5) from its records before the round, so the round judged the text as it would be posted. Cut critic and reader: openai/gpt-6.3-astra, `RESULT: clean` (12 cuts applied, 0 not found; the reader restated what goes wrong and what the change does).

Final text: `PR-43/body.md` = the cut text, with these changes only.

## Restored facts that a cut removed

1. Security grounds, what was shown and on what: the cut of "On Qubes OS 4.3.2 with split-gpg2 1.1.16, I got a valid signature ..." removed the release and package (D4.1 asks for "what was shown, on what" in the first lines). Restored as "On Qubes OS 4.3.2 with split-gpg2 1.1.16, the vault's signing subkey produced a valid signature over a message nobody approved for signing."
2. Security grounds, the attacker by role: the cut of the first sentence removed "for example a compromised mail qube", and `style-check` then failed with `security-grounds ... missing: attacker`. Restored in the first sentence.

## Deleted because the reader skimmed them (answer 6)

1. "The vault logged only "command PKDECRYPT automatically allowed"." It repeats what the sentence before it says (no signing prompt); the log line stays on the proof page.
2. "GnuPG doesn't create such keys by default." It qualifies the limitation but is none of the facts a cut may not remove; the proof page keeps it.
3. The disclosure sentence stays, as the round requires.

## Checker on the final text (`PR-43/style-check.txt`)

`0 failures, 2 warnings`: `lead` (the first sentence names `qubes.Gpg2`) and `W11` ("PKSIGN requires `s`, `c` or `a`."). Both are kept as cut; the reasons are in the lane's SUMMARY.md.
