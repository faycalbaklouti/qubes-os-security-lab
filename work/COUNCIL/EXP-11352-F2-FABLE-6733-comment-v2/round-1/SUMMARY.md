# Council EXP-11352-F2-FABLE-6733-comment-v2, round 1 (reply, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut comment-6733-v2.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 30 s |
| reader comment-6733-v2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## comment-6733-v2.md

Cut text: `/srv/lanes/council/EXP-11352-F2-FABLE-6733-comment-v2/round-1/cut-comment-6733-v2.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "the qube with that address" WITH "the qube using it"
- REPLACE "Those rules then apply to the next qube that connects with that address, until qubes-firewall replaces them. That replacement is atomic, but it can come after that qube's interface is up." WITH "Those rules apply to the next qube to connect with that address until qubes-firewall replaces them. The atomic replacement can come after that qube's interface is up."
- DELETE "The old rules can be less strict than the current ones."
- REPLACE "Packets that the current rules block can then pass through the net qube, and the software in the qube that sends them, malicious or not, needs to control only its own traffic." WITH "Packets the current rules block can then pass through the net qube. Software in the sending qube, malicious or not, need only control its own traffic."
- REPLACE "In one of my tests," WITH "In one test,"

### Reader

1. A net qube can briefly enforce old firewall rules when a qube reconnects or another qube takes over its IP address. The comment confirms this race on Qubes OS 4.3.2 and shows how a slow DNS lookup can prolong it.

2. Users who tighten firewall rules while a qube is stopped or connected elsewhere, or who reuse an IP address for a more restricted qube, can have traffic pass that their current rules block. Software in the sending qube needs no special privileges beyond control of its own traffic.

3. Not stated. The comment points to QubesOS/qubes-core-admin#1042 for the proposed fix.

4. Not stated.

5. Does the fix prevent traffic from passing before the current rules take effect, including when DNS resolution stalls or fails? I'd check the results for both reconnection and IP address reuse, and confirm that permitted traffic still works.

6. “Affects 4.3.”

   “Written with AI assistance (reproduction by Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).”

7. There’s no “Testing and verification” section in this comment. I’d open it on the linked PR to see whether the fix prevents the leak under the same slow DNS conditions.
