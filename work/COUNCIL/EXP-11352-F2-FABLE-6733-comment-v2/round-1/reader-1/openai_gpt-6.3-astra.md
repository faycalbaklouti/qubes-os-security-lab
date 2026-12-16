1. A net qube can briefly enforce old firewall rules when a qube reconnects or another qube takes over its IP address. The comment confirms this race on Qubes OS 4.3.2 and shows how a slow DNS lookup can prolong it.

2. Users who tighten firewall rules while a qube is stopped or connected elsewhere, or who reuse an IP address for a more restricted qube, can have traffic pass that their current rules block. Software in the sending qube needs no special privileges beyond control of its own traffic.

3. Not stated. The comment points to QubesOS/qubes-core-admin#1042 for the proposed fix.

4. Not stated.

5. Does the fix prevent traffic from passing before the current rules take effect, including when DNS resolution stalls or fails? I'd check the results for both reconnection and IP address reuse, and confirm that permitted traffic still works.

6. “Affects 4.3.”

   “Written with AI assistance (reproduction by Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).”

7. There’s no “Testing and verification” section in this comment. I’d open it on the linked PR to see whether the fix prevents the leak under the same slow DNS conditions.
