I cut this PR down to four commits: the three parsing fixes from #83, and one negative-size check in `Msg_chan.recv` instead of one in each of the three framings. I left out the size caps, the `start_connection` error handling and the checks on dom0-only messages, and asked about them in #85. I retested the branch on bare-metal Qubes OS 4.3.2, and the PR description has the results.

Written with AI assistance (revision and tests by Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2, text review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5).
