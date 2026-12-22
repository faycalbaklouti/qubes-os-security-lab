One of six leads showed a wrong value in a stock command with normal inputs. In R4, `qvm-ls` showed zero instead of 512 MiB until the cached sample expired. The client ran against real API method output with simulated VM state and transport. This was not a live boot.

R1, R2, R3, R5 and R6 are tracker-only on this evidence. No whole lead was refuted. Several parts were: offline CPU lookup already failed, an unnamed ID can recover after eviction, and zero-delay polling predates the merge. A skip hides a checksum diagnostic in the library, but the stock agent stops at an existing file.

`VERDICT.md` gives the exact revisions, caller inventory, before/after results, source lines and reproduction commands. `evidence/` holds only the five harness sources. No upstream changes, submissions, queue items, posts, pushes or subagents.

No fallback appeared in either transcript at the provenance check. All 36 assistant messages in the original report used the same model.

Python 3.13.9 ran in the Fedora container `localhost/oqu-f41-coredom0-test:latest`. Image: `d689f8600bc82e5d58fdc939f88958dc6c7c5b4338135885eaab802af8f95933`. Boot: `e8ad5338-df7d-4ce8-b79d-67546ebeb636`, KSM on. Tests use fixed inputs, not elapsed time or memory measurements.

File copy: lab boot `843bd23c-1911-4b25-977e-80b053fa9928`, KSM off, GCC 13.3.0, Python 3.12.3. Ten compiled library cases passed with ASan and UBSan. The host lacks pkg-config and ICU headers. Direct compilation used the checked-in Unicode table, not the optional validator suite.

skills loaded: clear-human-communication, qubes-maintainer-review, qubes-code-quality, qubes-description-quality, programming, git, coding-agent-sessions, bun, 2026-12-22 19:55:54 UTC

Style check: the models-line warning applies to public issues. This internal summary keeps the per-step model record as required for independent verification.

Models used: Gemini 4 Neon (ai-gateway/gemini/gemini-4-neon) found the leads. OpenAI GPT 6.3 Astra (openai/gpt-6.3-astra) reviewed the sources and callers, wrote and ran the harnesses, assessed impact and wrote both reports for this verification.
Written with AI assistance: the verifier checked source and ran automated tests without human testing.
