# Council XEN-QI-55-edit, round 1 (issue, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-55-edit/round-1/cut-body.md` (5 cuts applied, 0 not found in the text).

### Cuts

- DELETE "If a user attaches a USB drive from `sys-usb` to a Windows qube with Qubes Windows Tools 4.3.0-1, a compromised `sys-usb` can receive unrelated memory pages of that qube."
- REPLACE "The driver re-reads `sector-size` while the disk is connected and sizes requests from the new value. The re-read is in `FrontendReadDiskInfo()` in `src/xenvbd/frontend.c`." WITH "The driver re-reads `sector-size` in `FrontendReadDiskInfo()` while the disk is connected and sizes requests from the new value."
- REPLACE "I reported the bug on win-pv-devel on 16 Dec (msg00083), and nobody has replied. That report went to the public list, not to security@xenproject.org." WITH "I reported it publicly on win-pv-devel on 16 Dec (msg00083), not to security@xenproject.org. Nobody has replied."
- REPLACE "Since 4.3.0-1 is still in `current-testing`, a fixed driver can ship before 4.3.0-1 reaches `current`." WITH "A fixed driver can ship before 4.3.0-1 reaches `current`."
- REPLACE "I didn't test it, so I don't know whether it leaks memory the same way." WITH "Whether it leaks memory the same way is unknown."

### Reader

1. A compromised storage qube can read unrelated memory from a Windows qube that uses a block device it provides. The Windows disk driver trusts a sector size that the storage qube can change after the disk is connected.

2. A 4 KiB write exposed 32 KiB of Windows memory, including data from another process. This was demonstrated on Windows 11 with Qubes Windows Tools 4.3.0-1 from `current-testing`. Whether the version in `current` is affected is unknown.

3. A reference driver change stopped the leak. What it changes in the driver is not stated.

4. Not stated.

5. I'd ask whether 4.2.2-1 is affected, where to review the reference fix, and whether the fixed driver handles legitimate disk changes correctly. Should 4.3.0-1 stay in `current-testing` until a fix ships?

6. I would have skimmed these sentences:

   > On 21 Dec, `xenvbd` master was still at `df4cd2c55715` (11 Nov).

   > I reported it publicly on win-pv-devel on 16 Dec (msg00083), not to security@xenproject.org.

   > Nobody has replied.

   > I only tested 64-bit Windows 11 with 4.3.0-1.

   > Written with AI assistance: AI agents ran the tests and checked the upstream status on 21 Dec 2026, and Claude Opus 5.5 wrote this text, reviewed by GPT 6.3 Astra.

7. There's no “Testing and verification” section in the rendered text. I'd open the linked proof to check the evidence that the extra memory belonged to another process and that the reference fix prevented the leak.
