INFO title: no --title given; title checks skipped
INFO words: 517 visible words; human bug reports: median 144, p75 225 (information, never a gate)
WARN W11 identifier_density: [high] line 3: "The tested branch is one commit on `main` 4d8c2519 in `gui-daemon/x..." -> name the behaviour in words; keep one identifier
INFO W8 vague_quantifier: [low] line 7: "several" -> give the number if it is known
WARN W11 identifier_density: [high] line 11: "Root properties of a nested X server: `_NET_WORKAREA` = `0,0,800,56..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 22: "It made no dom0 package change: `qubes-guid` came from the RPMs `qu..." -> name the behaviour in words; keep one identifier
INFO W7 unclear_anaphora: [low] line 22: "It" -> repeat the noun: `this check`, `the timer`
INFO W3 light_verb: [low] line 22: "made no dom0 package change" -> use the verb the noun names (change)
INFO S2 heavy_subject: [low] line 22: "`qubes-guid` came from the RPMs `qubes-gui-daemon-4.4.0-1.main.fc41..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 22: "The installed `qubes-gui-daemon` stayed 4.3.20-1 (`rpm -V` clean), ..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 23: "were set" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 24: "`qubes-guid` for a throwaway qube (fedora-44-xfce, no network) ran ..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 24: ";" -> end the sentence at the semicolon
INFO S3 agentless_passive: [low] line 25: "were removed" -> name the actor as subject: `qubesd removes the rule`
WARN S6 dash_semicolon: [high] line 27: ";" -> end the sentence at the semicolon
INFO S3 agentless_passive: [low] line 27: "isn't printed" -> name the actor as subject: `qubesd removes the rule`
WARN S6 dash_semicolon: [high] line 35: ";" -> end the sentence at the semicolon
WARN S6 dash_semicolon: [high] line 35: ";" -> end the sentence at the semicolon
WARN W11 identifier_density: [high] line 40: "`logs/196b-guid-<build>.log` and `logs/196b-xephyr-<build>.log`: th..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 40: ";" -> end the sentence at the semicolon
result: 0 failures, 11 warnings
