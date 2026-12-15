# Responses to council round 2 (patch), QubesOS/qubes-doc#1787

Author: Claude Fable 5.2, 14 Dec 2026. Result of the round: clean (3 valid critiques, 0 blocking points). All three critics chose B again and asked for no change to the diff. Every non-blocking point is about the commit message. The message was reworded once; the tree is unchanged.

`git diff --shortstat` against main `43dfee9c`: before the round 2 insertions, 2 deletions; after the round 2 insertions, 2 deletions. Commit before: `48fbd3f5`; after: `a7918c812f266cea01c90695e00db3c5a89345bb`; tree both times `a21020259af9b1281331ed85d577d952d69df073`.

## The commit body after the round

```
Examples 1 and 2 use "*" as the argument of their policy rules. Such a
rule lets the untrusted qube connect to every TCP port that listens on
127.0.0.1 in the mytcp-service qube, not only to port 444. The rule of
example 1 also matches port 445 before qrexec reaches the "+445" rule
that example 3 adds. So port 445 goes to mytcp-service instead of
mytcp-service-bis.

Use "+444" in examples 1 and 2.
```

`style-check --kind commit-msg --repo QubesOS/qubes-doc --all-linguistics` (with the spaCy detectors): 0 failures, 0 warnings. Before the rewording it gave the two warnings Gemini quotes (T1 framing opener, W12 possessive).

## Claude Opus 5.5

| Point | Outcome |
|---|---|
| Where the change goes, no sentence, no warning, testing | No change asked; none made. |
| Sentence 1 opens with a frame (S1, T1) | Fixed: the first sentence is a main clause with "Examples 1 and 2" as subject. |
| Bare qube names read like adjectives (W1, W9) | Fixed: "the untrusted qube", "the mytcp-service qube" where the name is first used. |
| Two possessives in sentence 2 (W12) | Fixed: "The rule of example 1", "the "+445" rule that example 3 adds". |
| "then" can be read as time (W6) | Fixed: "So port 445 goes to ...". |
| "listening on localhost" is broader than the mechanism | Fixed: "listens on 127.0.0.1", which is what the service connects to (`/dev/tcp/127.0.0.1`). |
| Subject: keep | Kept. |
| The shape review that counts must come from GPT or Gemini, not from Opus | Agreed. The shape round runs next on tree `a2102025`; the item counts the verdicts of the critics outside the Anthropic family, and SUMMARY.md lists each critic's family. |
| Optional `:doc:` link to the qrexec argument section: leave it out | Left out. |

## GPT 6.3 Astra

| Point | Outcome |
|---|---|
| Sentence 1 delays the effect and has a heavy subject | Fixed, see above. The proposed wording ("reach every TCP service", "The wildcard argument matches every port") was not copied; the message keeps "rule" and "argument", the page's words. |
| Sentence 2: two possessives, "stands below" hides which rule wins; say that the wildcard matches port 445 before qrexec reaches example 3's rule | Fixed with that structure: "The rule of example 1 also matches port 445 before qrexec reaches the "+445" rule that example 3 adds." |
| "Use "+444" in both rules." points at the wrong pair | Fixed: "Use "+444" in examples 1 and 2." |
| Scope and verification: keep, nothing to add | No change. |

## Gemini 4 Neon

| Point | Outcome |
|---|---|
| Sentence 1 breaks T1, S1, S2 | Fixed, see above. |
| Sentence 2 breaks W12 and has no link back to sentence 1 | Fixed: the sentence starts from "The rule of example 1" and says "also". |
| Closing line has an ambiguous referent | Fixed. |
| Run the checker with the spaCy environment until it reports zero warnings; update the branch, the patch file and the recorded hash in sphinx-build.txt, README.md and FACTS.md before the shape round | Done: 0 warnings; branch `doc-connecttcp-port` is at `a7918c81`; the patch files in `PR-1787/` and in the proof folder are exported again; the hash is updated in FACTS.md, push.md and the proof README; `sphinx-build.txt` says that the build ran on the commit with the earlier message and the same tree. |

## Next

Shape round (`--kind shape`) on tree `a21020259af9b1281331ed85d577d952d69df073`.
