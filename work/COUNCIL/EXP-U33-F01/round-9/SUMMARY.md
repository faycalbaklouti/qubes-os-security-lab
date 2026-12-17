# Council EXP-U33-F01, round 9 (mail, xen-project/win-pv-drivers), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut mail-r9.txt: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 45 s |
| reader mail-r9.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 47 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## mail-r9.txt

Cut text: `/srv/lanes/council/EXP-U33-F01/round-9/cut-mail-r9.txt` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "I saw this with xenvbd version <version>" WITH "I saw this with xenvbd <public-ip>"
- REPLACE "in the functions named below" WITH "in the functions below"
- REPLACE "reporting this as a normal bug and not as a security issue." WITH "reporting this as a bug, not a security issue."
- REPLACE "In my run with the shipped driver the write returned success, and a scan" WITH "With the shipped driver, the write succeeded. A scan"
- REPLACE "My script starts that process only so that I can recognize its data." WITH "My script starts that process only to identify its data."
- REPLACE "A fix has to stop the sector size from changing under Windows, and it" WITH "A fix must keep the sector size stable under Windows and"
- REPLACE "I built db1af4dede92 with the EWDK, once unmodified and once with all" WITH "I built db1af4dede92 with the EWDK, unmodified and with all"
- REPLACE "Without change 1, two more test builds failed the first writes after the" WITH "Both builds without change 1 failed the first writes after the"

### Reader

1. This reports a bug in xenvbd that lets a block backend receive unrelated memory from a Windows guest when the sector size changes on a connected disk. The author reproduced it with the shipped driver and tested three proposed safeguards, with one difference between the proposed fix and the test build.

2. Windows guests using xenvbd can write more data than requested at the wrong disk offset, exposing memory from other processes to the backend. Reads also returned data from the wrong offset. The confidentiality impact matters in Qubes OS, where the backend may be less trusted than the guest. Xen's Windows frontend assumes a trusted backend.

3. The author proposes keeping the original sector sizes for the frontend's lifetime, rejecting requests that exceed their data buffers, and enforcing scatter-gather list bounds in release builds. The test build retained sector sizes only until reconnect.

4. Windows continues to use the original sector size. Keeping it stable prevents the driver from interpreting requests differently between queuing and preparation, while allowing online disk resizing. The two bounds checks provide additional protection, but neither alone covers every case.

5. I'd ask for a test of the proposed lifetime fix across suspend, resume and D3, since the tested implementation differs from the recommendation there. I'd also want confirmation that the final implementation works on master with ordinary reads, writes and online resizing. The proof link still says `PROOF_URL`.

6. I skimmed these sentences:

   > I attached it with qvm-block.

   > My script starts that process only to identify its data.

   > This check fits next to the extent check.

   > On its own it leaves a window.

   > Change 1 closes that window.

   > Models used: finding by Gemini 4 Carbon and Gemini 4 Neon, verification by Claude Opus 5.5 and Gemini 4 Neon, test programs and test setup by Claude Opus 5.5, test build and test runs by Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

   > Written with AI assistance.

7. Yes, but there's no collapsed “Testing and verification” section in this rendering. The results are already visible. I'd open the linked logs to check the difference between the tested implementation and the proposed lifetime fix.
