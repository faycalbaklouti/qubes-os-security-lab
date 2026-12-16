If one action sets `StreamStdin=true`, the next in the same file inherits it unless it sets its own value. `PrivleapCommon.parse_config_file` doesn't reset `current_stream_stdin` between actions. It also accepts duplicate `StreamStdin` keys.

Expected: `StreamStdin` applies only to its action. Repeating it in one section is a configuration error.

[collapsed: privleap 3:7.2-1 built from f78dcfdd]

Full log: PROOF_URL

Written with AI assistance: AI models found the bug, ran the test on the built package and wrote this text; nobody re-ran the steps by hand.
