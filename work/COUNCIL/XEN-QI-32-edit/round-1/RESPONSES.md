# Responses: XEN-QI-32-edit, round 1

Author: anthropic/claude-opus-5-5. Critic (cut and reader): openai/gpt-6.3-astra, another family than the author. Result: clean (0 open reader points).

## Cuts (7 applied, 0 not found)

1. REPLACE "The program learns only that the registers were in use, never their contents." WITH "It learns only whether they were in use, never their contents." Accepted. The limit of the effect ("never their contents") stays.
2. REPLACE "I showed this on a bare-metal AMD Ryzen 7 9700X with stock settings (item 1)." WITH "I confirmed this on a bare-metal Ryzen 7 9700X (item 1)." Accepted. No required fact is lost: the first sentence keeps the precondition ("on AMD systems with R4.3 defaults"), and item 1 keeps "stock Qubes OS 4.3.2".
3. DELETE "Other shared CPU resources pose the same concern." Accepted. The rest of that paragraph goes too (answer 6, below).
4. REPLACE "I booted the host 3 times with the default and twice with the option." WITH "I tested 3 default boots and 2 eager boots." Accepted. Both boot counts stay.
5. REPLACE "My Xeon defaults to eager switching, so I forced lazy switching with `spec-ctrl=eager-fpu=0`." WITH "On my Xeon, I overrode the eager default with `spec-ctrl=eager-fpu=0`." Accepted. The eager default and the option stay.
6. REPLACE "Eager switching had no measurable cost on my Xeon or on the Ryzen." WITH "Eager switching had no measurable cost on either CPU." Accepted.
7. REPLACE "Exclude `main`: Xen 4.22, which R4.4 development uses, always switches eagerly since commit 70a6abd2cd and rejects the option." WITH "Exclude `main`: R4.4 development uses Xen 4.22, which always switches eagerly (70a6abd2cd) and rejects the option." Accepted. Xen 4.22, R4.4, the commit and "rejects the option" all stay.

No cut removed a security ground, a behaviour change or a tested case, so nothing was restored.

## Sentences the reader would skip (answer 6)

- "Qubes OS disables simultaneous multithreading by default to keep qubes off sibling threads." Deleted. It explains a Qubes default to the people who set it (qubes-description-quality D1.5) and holds no required fact.
- "Qubes OS documents that it can't prevent all leaks between qubes." Deleted, with its link to the maintainers' own page, for the same reason.
- "My cost test was inconclusive." Kept. It is in item 3, and FACTS.md says to leave items 2 to 4 as they are. It is also that item's one limitation.
- "It supersedes the original figures for the HWP `performance` preset and lock hardening." Kept. The linked 14 Dec comment still shows the older figures for both, so without this sentence a reader comparing the two sources can't tell which is current (D3.6, T7).
- "Two got faster: the pinned qube-to-qube qrexec ping-pong by 2.6 to 2.8%, and two AVX-512 loops sharing one CPU." Kept. FACTS.md lists it as part of the cost result under "What the edited body must say", item 2.
- "Whether to document opt-in settings is a separate question." Deleted. It's an aside with no required fact.

## Other reader notes (answers 5 and 7)

- Answer 5, whether the command-line change keeps the existing speculation controls. No change. FACTS.md has no tested combined form of `spec-ctrl=eager-fpu=1` and `spec-ctrl=unpriv-mmio`, and merging them is the packager's call. The text names the current line so the maintainer can check it.
- Answer 5, whether the cost result holds on other CPUs. No change. The text already limits the claim to the two tested CPUs ("on either CPU").
- Answer 5, a separate issue for the hybrid proposal. Out of scope for this edit. FACTS.md says to leave item 2 as it is, and a change of the issue's scope or title is held for its own council round.
- Answer 7, no "Testing and verification" fold. No change. That fold is the PR rule, and the issue keeps its "Decisive lines from the re-check" fold.

## Final text

Final text: round-1 `cut-body.md` (sha256 a8ae7ee1aa3968bfc6fcbf42c98d8c37ceba986451d268fbd80671bebc1a5f38) with the three answer-6 sentences above deleted, plus the blank line they left. It is posted as `XEN-QI-W-32/planned/body.md`, sha256 1455b5420f5aebacf3261b2b9acb3aae855e4df2a34afacdbee2a7d8bbc89795. Style check on it: 0 failures, 0 warnings.
