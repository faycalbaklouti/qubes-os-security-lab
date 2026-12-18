# PLAN: reply to marmarek on QubesOS/qubes-issues#11378 (18 Dec), with two title retags

Problem: marmarek says the wildcard rule in step 4 of the issue is a bad idea in itself, since it lets a qube register
arguments for any service, qubes.VMShell included. Our 18 Dec live check shows the documented one-service rule refuses
the '+' name, so the bug needs the bad rule, and the priority judge lowered our tag from [bug:mid] to [bug:low].

Options:
1. Short reply: agree, give the one-service result with versions and the proof link, say we lowered the tag on the issue
   and on #262. Retag both titles first.
2. Same, but also edit the issue body to warn about the wildcard rule. Rejected: marmarek quoted step 4, and our rules
   forbid rewriting text a human has quoted; the body already says "Prevention: don't allow ... with a wildcard service".
3. Also propose closing #262 or ask him to relabel P: minor. Rejected: the verdict leaves merge, closure and labels to the
   maintainers, and he said "this sounds like a bug".

Maintainers' preference: option 1. qubes-description-quality D5.1 (replies maintainers approve have a median of 13 words,
one reference, no recap) and D5.3 (no arguing); marmarek labels by our title suffix (AGENTS.md 7d), so a title retag is
what lets the label follow.

Decision: option 1. Titles change only [bug:mid] to [bug:low]; bodies stay byte for byte.
