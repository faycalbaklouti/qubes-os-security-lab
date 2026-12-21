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
