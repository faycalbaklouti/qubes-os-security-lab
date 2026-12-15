In `PrivleapCommon.parse_config_file` (`f78dcfdd`), `current_stream_stdin` is not reset when starting a new `[action:...]` section (and duplicate `StreamStdin` keys are accepted). So once an action in a config file sets `StreamStdin=true`, every later action in that file gets it too. Those actions will then pass the caller's input to their command unless they set `StreamStdin` themselves.

Models used: finding by unknown, verification by unknown and Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5 and Gemini 4 Neon (the quoted first sentence).

Written with AI assistance.
