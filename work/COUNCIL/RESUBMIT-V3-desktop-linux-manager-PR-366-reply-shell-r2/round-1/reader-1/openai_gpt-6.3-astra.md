1. The author found no device names or descriptions passed to a shell in the eight repositories checked. They ask whether escaping device descriptions in desktop notifications belongs in this PR or a separate one.

2. Device descriptions reach a notification daemon that supports markup without being escaped. What users actually see when a description contains markup is not stated.

3. Not stated. The reply says this PR leaves notification descriptions unescaped.

4. Not stated. The author is asking maintainers to decide the scope.

5. I'd check whether a description containing harmless markup renders literally in a real dom0 notification, and whether escaping it would cause double escaping. I'd also want to know which display paths this PR already covers.

6. “Written with AI assistance (Claude Opus 5.5 searched the code, Claude Fable 5.1 drafted the reply, GPT 6.3 Astra reviewed the plan and Gemini 4 Neon cut the text).”

7. There's no “Testing and verification” section in this reply. I'd open one if it showed how the notification actually renders.
