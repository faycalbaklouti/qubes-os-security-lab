# Security findings in community projects

These findings affect third-party and community projects that run on Qubes OS, not Qubes OS itself, and their ratings follow each project's own trust model. No page here is a Qubes Security Bulletin. Each page names the attacker and the boundary of the project that is crossed. Each page also says what was shown, how to check your own system and what the fix state is.

> This audit used third-party AI services. Material shared with them and published here cannot be treated as confidential. See [SECURITY.md](../../SECURITY.md).

The rating in a file name is this tracker's own. A finding is listed here only if it is a security issue under the trust model of its own project. Other findings go on the notes page of their audit, such as the [qubes-mcp audit notes](../../docs/audits/exp-u43-2026-12-14.md).

The three pages below are about [qubes-mcp](https://github.com/alex-schose/qubes-mcp), version 1.2.0.

| Advisory | What breaks | How it was shown, and the fix state |
|---|---|---|
| [02-LOW: qubes-mcp, clone of a project lead](02-LOW-qubes-mcp-lead-firewall-bypass-by-clone.md) | A compromised hub agent can clone a project lead and open the firewall of the clone, on the net qube of the lead. | Live on two bare-metal Qubes OS 4.3.2 systems. No packet was sent. Not fixed upstream. |
| [03-LOW: qubes-mcp, menu entries with a path](03-LOW-qubes-mcp-menu-items-dom0-png-retint.md) | A compromised hub or project lead can make dom0 re-tint existing PNG files, including menu icons of qubes outside AI space. | Live on two bare-metal Qubes OS 4.3.2 systems. Not fixed upstream. |
| [04-LOW: qubes-mcp, qube name probes](04-LOW-qubes-mcp-qube-name-probes.md) | A compromised agent can test which qube names exist, with no dialog for a wrong guess. | Live on bare-metal Qubes OS 4.3.2. Not fixed upstream. |

The fix states were checked on 15 December 2026.

Earlier findings in community projects are in the folder [02-outside-threat-model-worth-fixing](../02-outside-threat-model-worth-fixing/README.md) and on these pages: [Devuan template](../../docs/community-devuan-template-audit.md), [forum audio qube policy](../../docs/community-forum-audio-qube-policy-audit.md) and [qubes-core-wg](../../docs/community-qubes-core-wg-audit.md).

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Gemini 4 Neon, review by Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
