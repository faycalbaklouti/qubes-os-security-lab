# Council XEN-QI-55-edit, round 3 (issue, QubesOS/qubes-issues), author ai-gateway-anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/XEN-QI-55-edit/round-3/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- DELETE "I didn't test that version, so "
- REPLACE "Since 4.3.0-1 is still in `current-testing`, a fixed driver could go into the package before it reaches `current`." WITH "4.3.0-1 could still include a fixed driver before it reaches `current`."
- REPLACE "I checked the affected functions at that commit but didn't run it." WITH "I checked the affected functions but didn't run that version."
- REPLACE "Verbatim excerpt from the full log, " WITH "Full log: "

### Reader

1. A compromised qube providing a block device can obtain unrelated memory from a Windows qube using that device. The Windows disk driver accepts a sector size change without telling Windows, so it can transfer more memory than Windows requested.

2. Windows qubes using xenvbd with disks attached from another qube are affected. A successful 4 KiB write landed at the wrong offset and exposed seven extra pages, including one from another process. This was demonstrated with Qubes Windows Tools 4.3.0-1 in `current-testing`, not the version in `current`.

3. Not stated in full. The upstream report proposes a three-part fix, but only the first part is described. A test build stopped the observed leak.

4. Not stated. I understand why the driver and Windows must agree on sector size, but not why the proposed fix needs three parts or what makes the first part weaker.

5. Does the version in `current` also leak memory? Which parts of the proposed fix were in the tested build? Does that build also restore correct read and write offsets and handle disk reconnection correctly?

6. I would have skimmed these sentences:

   > The R4.4 development branch pins `db1af4dede92` too.

   > 4.3.0-1 could still include a fixed driver before it reaches `current`.

   > On 21 Dec, xenvbd master was still at `df4cd2c55715` (11 Nov).

   > I found no public reply by 21 Dec.

   > Written with AI assistance: AI models found, tested and described the bug with no step done by hand, and Claude Opus 5.5 wrote the update, reviewed by GPT 6.3 Astra.

7. There is no “Testing and verification” section. I’d open the driver log excerpt to check the original observation, then follow the proof link for the fixed-build results. The visible scan already makes the memory disclosure clear.
