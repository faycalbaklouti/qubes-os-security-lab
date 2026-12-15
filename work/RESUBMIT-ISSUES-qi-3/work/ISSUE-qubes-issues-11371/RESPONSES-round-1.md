# Responses to council round 1, RESUBMIT-ISSUES-qi-3-11371

Revision after this round: Claude Fable 5.2 (most edits, new title), Claude Opus 5.5 (refusal fallback for Fable in this turn: the last Brief summary sentence, the model line, this file).

G = gpt-6.3-astra, N = gemini-4-neon, O = claude-opus-5-5; B = blocking, NB = non-blocking.

## Blocking

- G-B1 and N-B1, "a rule written for the default GUI or audio qube will also match". Fixed. Brief summary: "qrexec policy uses these tags to say which qubes an interface or audio qube may query. With the wrong tag, policy lets the default one query a disposable that it doesn't serve." This matches the cited rules: in `sys-audio.sls` L52-L59 at e0836d5 the audio qube is the source and `@tag:audiovm-sys-audio` the target of Admin API queries (list, properties, features). The subject of each sentence is short. Additional information says "I made no qrexec call through one of these tags".
- G-B2, fold caption. Fixed: "two named disposables of one disposable template with different settings" (the run changes `tags-dvm` between `tags-disp` and `tags-disp2`, log lines 12-33).
- N-B2, "My test system runs Qubes OS in a virtual machine." Fixed: removed. The qubes in this run never start, so no setting of the virtual machine appears in the log.

## Non-blocking

- G-NB1, properties versus tags. Fixed: "The `guivm` and `audiovm` properties of the disposable follow the template, so only the tags are wrong." "Interface qube" is the glossary term.
- G-NB2, separate inspection step. Fixed: step 3 prints both properties and lists the tags; Actual behavior shows both empty properties.
- G-NB3, cause sentence and permalink. Fixed: "qubesd tags a new disposable for the default interface qube when it creates it (`gui.py` at v4.3.53 L61-L65), and `audio.py` does the same for the audio qube. It then copies the properties of the disposable template without the event that replaces these tags, and adds the tags of the template (`dispvm.py` L393-L405)."
- G-NB4, signposts. Fixed: "(case 2 in the fold)" and "[Test record](PROOF_URL). The fold is its run log."
- G-NB5, headings, versions, Expected, Actual. Kept.
- G-NB6, `[bug:mid]` and no security claim. Kept; the summary states what policy allows, and Additional information says it wasn't tested.
- G-NB7, checker and model line. On this host style-check runs the D0 detectors; 0 FAIL, 1 WARN (S6 on the one-line model disclosure, recorded in the lane note). The model line has no "unknown" entry and names only critics that returned.
- N-NB1, "It has..." in Actual. Fixed: "Both properties are empty, and the disposable has the interface tag and the audio tag for dom0:".
- N-NB2, the `sys-audio` paragraph. Fixed: "The policy that the `sys-audio` formula installs shows how these tags are used ([rules](...#L52-L59))", now only the tag rules; the limitation is its own sentence.
- N-NB3, opaque code link. Fixed: the links are labelled `gui.py` at v4.3.53 and `dispvm.py`, and `audio.py` is named.
- N-NB4, model line. Fixed (see G-NB7).
- N-NB5, length of Additional information and "stock". Fixed: the fold is introduced once; "stock" is gone from the fold summary.
- O-NB1, policy sentence. Fixed (see G-B1).
- O-NB2, "tags of the system defaults". Fixed: "the tags for the default interface qube and audio qube".
- O-NB3, why the old tag survives. Fixed (see G-NB3): "without the event that replaces these tags".
- O-NB4, scope "A new disposable". Fixed: "Its run without the fix shows the same tags on an unnamed disposable." (PR #1014 before-run).
- O-NB5, length and the virtual-machine sentence. Fixed (see N-B2, G-NB4).
- O-NB6, boot_id line and `[rc=1]`. Fixed: "The last command counts the qubes left over: it prints 0, and `grep -c` then exits with status 1." The boot_id line stays; it is part of the run log.
- O-NB7, model line. Fixed (see G-NB7).
- O-NB8, title by Gemini. Fixed: Claude Fable 5.2 wrote "New disposable keeps the tags of the default interface and audio qubes [bug:mid]". It goes in the queue item as a separate key with that reason, since the brief limits title changes to kind changes.
- O-NB9, template name. Fixed: "Any template can take the place of `fedora-44-xfce`."

## Choice

All three critics chose option A of PLAN.md. A is kept.
