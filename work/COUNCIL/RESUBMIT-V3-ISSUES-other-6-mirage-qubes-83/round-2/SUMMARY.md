# Council RESUBMIT-V3-ISSUES-other-6-mirage-qubes-83, round 2 (prose, mirage/mirage-qubes), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 41 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 26 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-6-mirage-qubes-83/round-2/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These four bugs are in `main` (9196ab92). The first two hit normal use. The other two need a malformed message, so I think they are low priority." WITH "On `main` (9196ab92), 1 and 2 affect normal use. I'd rate 3 and 4 low priority because they require malformed messages."
- REPLACE "A single read, as in `qubes.SetDateTime`, works, so this only hits callers that read more than one line." WITH "Single reads, as in `qubes.SetDateTime`, work."
- DELETE " and logs `Got invalid CLIPBOARD_DATA msg from dom0`"
- REPLACE "The QubesDB client raises `Not_found` on an entry whose path fills all 64 bytes of the header with no NUL." WITH "The QubesDB client raises `Not_found` if the header's 64-byte path contains no NUL."
- REPLACE "qubesdb-daemon NUL-terminates paths, so only a malformed message hits this." WITH "qubesdb-daemon NUL-terminates paths."
- REPLACE "A length field that decodes as negative makes `Msg_chan.recv` call `String.sub` with a negative size, which raises" WITH "If the decoded length is negative, `Msg_chan.recv` passes it to `String.sub`, raising"
- REPLACE "I have a proposed fix in #84: three small fixes plus one length check." WITH "I propose three small fixes and a length check in #84."
- REPLACE "Size limits, error handling in `start_connection` and checks on dom0-only messages are open questions I put in #85." WITH "#85 covers open questions about size limits, error handling in `start_connection` and checks on dom0-only messages."
- REPLACE "The unikernel talked over real Xen vchan to a qube playing the other side." WITH "The unikernel used a real Xen vchan to a peer qube."
- REPLACE "Lines are in the order of the list above; the negative lengths were -1 for QubesDB and qrexec and -5 for GUI." WITH "Lines follow the list order. Lengths were -1 for QubesDB and qrexec and -5 for GUI."

### Reader

1. This reports four bugs in mirage-qubes. Two break ordinary line reads and clipboard pastes, while the other two raise exceptions on malformed messages.

2. Unikernels that read multiple lines get empty strings after the first line. GUI unikernels lose every paste from dom0. A malformed QubesDB path or negative message length can raise an exception, potentially terminating a connection or the unikernel.

3. The author proposes three fixes and a length check in #84. The specific changes are not stated.

4. Not stated. The text explains why the author considers the malformed-message bugs lower priority, but not why they chose particular fixes.

5. I'd check that successive reads preserve legitimate empty lines, clipboard decoding matches the wire format, and malformed messages produce predictable errors across all three protocols. I'd also ask whether a remote qrexec peer can terminate the whole unikernel rather than just its connection.

6. “On `main` (9196ab92), 1 and 2 affect normal use.”

   “There is no workaround.”

   “Written with AI assistance: AI models found the bugs, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open the test unikernel fold to see which failures were reproduced with ordinary peers and which required deliberately malformed input.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-6-mirage-qubes-83/round-2/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This reports several parsing bugs in mirage-qubes. They concern `read_line`, clipboard data, QubesDB paths and message lengths.

2. Not stated.

3. Not stated.

4. Not stated.

5. What input triggers each bug, what happens as a result, and do the four bugs share a cause? I'd want a regression test for each case.

6. None. I read the entire title.

7. Yes, if available. I'd look for examples showing how each parser behaves before and after the fix. No testing section is visible.
