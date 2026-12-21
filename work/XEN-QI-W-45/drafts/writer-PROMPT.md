Who reads this. The maintainer of this package. They know the code better than we do, have many of our items waiting, and decide from the first screen whether to read on. They haven't seen our investigation, and they don't need Qubes OS explained.

The description. Say what goes wrong for the user, and when. Then say what the change does, in terms of behaviour. Explain why this approach only where the maintainer would otherwise ask, and mention the one limitation that would change their decision. If you need something specific from the review, end with it, for example "please check the locking in X". A one-commit PR rarely needs more than its commit message says, so start from that text and change as little as you can. For a security item, the first sentence names the attacker, what they control and the boundary they cross, and the next one says what was shown.

Testing. Put it in its own fold, <details><summary><strong>Testing and verification</strong></summary>, usually as three to five plain sentences (a reference, not a limit): where it ran, what happened before and after, the normal use you checked, what you didn't test, and the proof link. Full logs live on the proof page. A fold below it may quote the few decisive lines.

Replies. Give the answer or the decision in the first sentence. Add one reason or one reference if the maintainer needs it. Most replies maintainers approve are one or two sentences.

Issues. Use the six template headings. Steps are commands a maintainer can paste. Expected and Actual are one line each.

How it should sound. Like the examples: plain verbs, one idea per sentence, each sentence picking up where the last one ended. Write "I" for what you did, and "I think" or "probably" for what you infer. Use the project's names for things (qube, net qube, disposable). Name a function or a file only where the reader has to find or type it.

What stays out, and why. What the diff already shows, how we found the bug, other runs, and caveats that don't change the decision. They are true, but each one costs a busy maintainer time and buries the point, and the proof page keeps them one click away. Dense sentences cost the same way: when one carries several names, numbers or asides, split it or move the detail to the fold.

Before you finish. Read the text as the maintainer would, and delete every sentence they wouldn't miss. Check that each claim appears on the proof page. Aim for the length of the examples.

The task. Write an issue for QubesOS/qubes-issues. Report that a compromised qube which provides a block device, such as sys-usb with a USB drive, can crash the Linux qube using that disk, as a Minor bug report with exactly the six template headings whose Brief summary opens with who can do it, what it controls, the precondition and what was shown, then says "No security impact demonstrated", and whose Steps give only the proof link and the names of the commands the proof runs, with no exploit steps or code. End with this line: "Written with AI assistance: AI ran the tests and wrote the RFC patches, Claude Opus 5.5 wrote this text, and GPT 6.3 Astra reviewed it."

Read these files first:
- facts: /srv/prose-writer/XEN-QI-45-issue/facts.md

Put only the text, exactly as it would be posted, in your final message: no preamble, no notes, no code fence around it.
