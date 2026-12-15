I've kept the description as it is, because I don't see how to make it much shorter without dropping something a reviewer needs. It covers three tools (the Template Manager and the backup and restore tools), two qubes that can send text into them, and how the fix was tested. A person writing it by hand would have to explain the same things, so it wouldn't be much simpler.

The security problem is the same whoever wrote the fix. These tools show text from other qubes as rich text. So a compromised UpdateVM can make dom0 decode an image of its choice, and so can a compromised qube that holds backups. On Qubes OS 4.3.2, dom0 rendered SVG images from both qubes and a PDF image from the UpdateVM. Closing the PR over its text leaves that problem in place.

I tried to make the text and the before and after screenshots as clear as I could. The screenshots are there because you asked for them in GUI PRs on QubesOS/qubes-desktop-linux-manager#366. The prose above the folds is about 440 words, and the test logs are folded below it.

It's your call to close this or any other PR. But your comment says the text is too long without pointing to a passage or to a problem in the code. Without that, I read it as an objection to LLM-written work rather than to this change. Could you point to a problem in the code, or to the parts of the description you found unclear or unnecessary?

Written with AI assistance (text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).
