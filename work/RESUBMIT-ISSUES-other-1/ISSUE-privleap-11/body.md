In `PrivleapCommon.parse_config_file` (`f78dcfdd`), `current_stream_stdin` is not reset when starting a new `[action:...]` section (and duplicate `StreamStdin` keys are accepted). So when one config file defines several actions and an earlier one sets `StreamStdin=true`, every later action in that file gets it too unless it sets `StreamStdin` itself.

The `arraybolt3/trixie` branch fixes both: ArrayBolt3/privleap@64790b1 resets the value for each new section, and ArrayBolt3/privleap@b147e2b refuses a second `StreamStdin` key in an action. `master` doesn't have either yet.

Models used: finding by unknown, verification by unknown and Claude Opus 5.5, review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5 and Gemini 4 Neon (the quoted first sentence).

Written with AI assistance.
