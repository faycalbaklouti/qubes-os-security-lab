WARN models-line: the per-step model list belongs on the proof page, not in the body
INFO title: 58 characters before the tag
INFO words: 1699 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO S2 heavy_subject: [low] line 3: "A compromised Whonix-Workstation, which controls only its own conne..." -> start with a short subject; move the detail after the verb or into its own sentence
INFO W7 unclear_anaphora: [low] line 3: "That" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 3: "is shown" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 3: "is reverted" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 5: "It changes one file, `usr/lib/onion-grater`, on top of `master` `34..." -> name the behaviour in words; keep one identifier
INFO W7 unclear_anaphora: [low] line 21: "It" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 21: "was never published" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 22: "Four more cases ran with this commit and the `--debug` log of onion..." -> start with a short subject; move the detail after the verb or into its own sentence
INFO S2 heavy_subject: [low] line 22: "The private keys in the logged `ADD_ONION` replies" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 22: "are redacted" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 25: "`GETINFO version` gave `250-version=0.4.9.18`, `GETINFO status/circ..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 25: "`SIGNAL NEWNYM` gave `250 OK`, and `SETEVENTS HS_DESC` stayed filte..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 25: "stayed filtered" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 26: "Browsing from A and B through the gateway" -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 30: "A sends `HSFETCH` for the DuckDuckGo onion, gets its own `RECEIVED`..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 34: "was checked" -> name the actor as subject: `qubesd removes the rule`
INFO W3 light_verb: [low] line 36: "has 10.152.152.12, the only change" -> use the verb the noun names (change)
WARN W11 identifier_density: [high] line 38: "onion-grater ran as the systemd service of the image, `/usr/lib/oni..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 39: "The default profile alone, `30_whonix-default.yml`, allows neither ..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 40: "are deleted" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 68: "was never published" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 72: "`dist-ai-tests-all --core --component onion-grater` passed, and `on..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 73: "The harness also covers `FAILED` by reason, `DEL_ONION`, a refused ..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 75: "What the apps wait for, from their source: Bisq 2 (`bisq-network/to..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 75: "Haveno waits for `UPLOADED` (`haveno-dex/netlayer` `bedaba08`)." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 75: "OnionShare waits through stem for `UPLOAD` and `UPLOADED` of its ow..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 75: "Cwtch (`openprivacy/bine` v0.0.5) uses `NoWait` and doesn't wait fo..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 76: "is sent" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 76: "The lookup results `RECEIVED` and `FAILED` and the content event co..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 76: "`CREATED`, `UPLOAD` and `UPLOADED` come only from the periodic serv..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 76: "The only event written together with a command reply" -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 76: "The only event written together with a command reply is `REQUESTED`..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 80: "was shown" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 80: "The code that decides which client gets an event" -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 86: "`runA/` and `runB/` hold, per case, the output of the clients (`*.A..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 86: "The JSON records (`*.A.json`, `*.B.json`) list every `HS_DESC` even..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 87: "`summary.json` holds the counts from `scripts/analyze.py`, and `ver..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 88: "`runX/` holds the four `--debug` cases, and `scripts/drops.py` coun..." -> name the behaviour in words; keep one identifier
WARN S6 long_sentence: [high] line 93: "Models used: finding and first harness check by earlier Claude sess..." -> split after the main clause; one proposition per sentence
WARN S6 long_sentence: [high] line 95: "Written with AI assistance: AI agents found the bug, wrote the patc..." -> split after the main clause; one proposition per sentence
result: 0 failures, 22 warnings
