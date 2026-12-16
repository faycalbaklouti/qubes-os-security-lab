# Council RESUBMIT-V3-ISSUES-other-6-mirage-qubes-85, round 2 (prose, mirage/mirage-qubes), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-6-mirage-qubes-85/round-2/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Before I write any code for the rest of #83, I'd like to know which checks you want." WITH "Which checks do you want before I tackle the rest of #83?"
- DELETE "The remaining items are design choices, so I'm asking here first."
- REPLACE "Should there be an upper bound on message size?" WITH "Should we cap message size?"
- REPLACE "A qrexec data vchan peer can be another qube: the caller of a service the unikernel provides, or the service qube it called." WITH "A qrexec data vchan peer can be another qube calling the unikernel or providing a service it calls."
- REPLACE "I see three options:" WITH "Options:"
- REPLACE "`with_flow` already catches the server side with `Lwt.try_bind`, and since #45 `RExec` closes the connection on unknown messages instead of raising." WITH "`with_flow` catches server errors with `Lwt.try_bind`. Since #45, `RExec` closes the connection on unknown messages instead of raising."
- REPLACE "This is separate from question 1: if you want a limit, it has to be larger than one data chunk, because #84's live test reads a valid 60,000-byte line split across chunks." WITH "Unlike the message limit, a line limit must exceed one data chunk: #84's live test reads a valid 60,000-byte line across chunks."
- DELETE "Two smaller cases, each on its own."
- REPLACE "For each: leave it as it is, or handle it (for the exit code, return `Eof` with a log)?" WITH "Handle either case or leave both alone? For a short exit code, log it and return `Eof`?"
- REPLACE "I saw 1 and 3 in a live test on bare-metal Qubes OS 4.3.2, with a test unikernel talking over real Xen vchan to a qube playing the other side." WITH "I reproduced 1 and 3 on bare-metal Qubes OS 4.3.2 with a test unikernel and a peer qube over Xen vchan."
- REPLACE "2 and 4 come from reading the code; I didn't reproduce them." WITH "I found 2 and 4 in the code but didn't reproduce them."

### Reader

1. The author wants our guidance on which remaining input checks from #83 to implement after #84. The questions cover message and line length limits, connection failures, and malformed qrexec messages.

2. A peer qube can make a Mirage unikernel wait for a large message or buffer a line indefinitely. A failed connection or malformed handshake could terminate the unikernel, and a short exit code raises an exception. Only the buffering and waiting behavior was reproduced.

3. No new change is proposed for merging yet. The issue presents several options and asks which ones we want implemented.

4. The author distinguishes trusted dom0 and GUI peers from potentially untrusted qrexec peers. That distinction could justify limiting only qrexec messages. A separate line limit would need to accommodate valid lines spanning several messages.

5. I'd check what message sizes the qrexec protocol permits, whether existing callers rely on longer lines, and whether connection failures can be contained without losing error information. I'd also ask whether returning `Eof` for a malformed exit code could make a failed service look successful.

6. I would have skimmed these sentences:

   > #84 proposes fixes for the three parsing bugs from #83 (read_line, clipboard decoding, 64-byte QubesDB paths) and rejects negative body sizes in `Msg_chan.recv`.

   > Since #45, `RExec` closes the connection on unknown messages instead of raising.

   > Written with AI assistance: AI models read the code, ran the tests on bare-metal Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.

7. There is no “Testing and verification” section. I wouldn't open “Decisive lines from the live test” on the first pass. The visible text already tells me which cases were reproduced, at what sizes, and which remain unverified. That's enough to discuss the design.
