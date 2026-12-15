I'm leaving the description as it is, because I think a reviewer needs the details it covers. It explains how two qubes, the UpdateVM and a qube that stores backups, can send text into three tools, and how I tested the fix. I don't think a description written by a person would be much simpler, because it would have to cover the same cases.

I tried to make the description and the before-and-after screenshots as clear as I could. I added the screenshots because you asked on QubesOS/qubes-desktop-linux-manager#366 for screenshots in GUI PRs. The test logs are in collapsed sections below the description.

The security problem is the same whoever wrote the fix. The Template Manager and the backup and restore tools show template descriptions and error output from other qubes as rich text. A compromised UpdateVM can use that to make dom0 decode an image of its choice, when the user selects a template or when a template operation fails. A compromised qube that stores backups can do the same when a backup or restore fails. In my test on Qubes OS 4.3.2, running in a virtual machine, dom0 rendered SVG images from both qubes and a PDF image from the UpdateVM. I don't think that problem should be set aside because of how the PR is written.

It's your call to close this or any other PR. You asked for a shorter, more readable description, but you didn't say which parts were unclear or point to a problem in the code. So I read your comment as an objection to LLM-written work rather than to this change. Which parts of the description did you find unclear or unnecessary, and did you see a problem in the code?

Written with AI assistance (text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).
