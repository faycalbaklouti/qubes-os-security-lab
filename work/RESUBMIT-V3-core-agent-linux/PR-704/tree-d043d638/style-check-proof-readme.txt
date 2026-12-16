WARN models-line: the per-step model list belongs on the proof page, not in the body
WARN title: issue titles carry no component prefix; maintainers set the C: label
INFO title: 58 characters before the tag
INFO words: 991 visible words; human bug reports: median 144, p75 225 (information, never a gate)
WARN S6 long_sentence: [high] line 3: "A compromised qube controls its own network traffic and can keep us..." -> split after the main clause; one proposition per sentence
INFO W2 nominalization: [low] line 3: "A compromised qube controls its own network traffic and can keep us..." -> turn the main action back into a verb
INFO W7 unclear_anaphora: [low] line 9: "It" -> repeat the noun: `this check`, `the timer`
WARN S6 long_sentence: [high] line 29: "With the PR, the conntrack listing in the firewall qube after step ..." -> split after the main clause; one proposition per sentence
INFO S2 heavy_subject: [low] line 29: "the conntrack listing in the firewall qube after step 1" -> start with a short subject; move the detail after the verb or into its own sentence
INFO W3 light_verb: [low] line 30: "has the 30000 connection" -> use the verb the noun names (connection)
INFO S3 agentless_passive: [low] line 31: "is gone" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 33: "With the PR, a ping doesn't come back once the firewall rejects it ..." -> keep one, move the rest out
WARN S11 parenthetical: [high] line 42: "Fedora: RPMs built with the repository's spec from v4.3.48 plus the..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 42: "Fedora: RPMs built with the repository's spec from v4.3.48 plus the..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 42: "Fedora: RPMs built with the repository's spec from v4.3.48 plus the..." -> name the behaviour in words; keep one identifier
WARN W12 possessive: [high] line 42: "Fedora: RPMs built with the repository's spec from v4.3.48 plus the..." -> keep one; turn the rest into `of` phrases or compounds
WARN W11 identifier_density: [high] line 45: "Debian: clones of `debian-13-xfce` with the PR's `firewall.py`, or ..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 45: ";" -> end the sentence at the semicolon
INFO S3 agentless_passive: [low] line 46: "was built" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 47: "Each arm prints the sha256 of the firewall qube's `firewall.py` and..." -> name the behaviour in words; keep one identifier
WARN S11 parenthetical: [high] line 48: "The conntrack-tools versions are 1.4.9 (Fedora) and 1.4.8 (Debian)." -> keep one, move the rest out
WARN S6 dash_semicolon: [high] line 49: ";" -> end the sentence at the semicolon
WARN S11 parenthetical: [high] line 50: "Scripts: `scripts/rv3-704.sh` (one arm), `scripts/mktpl.sh` (one te..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 50: "Scripts: `scripts/rv3-704.sh` (one arm), `scripts/mktpl.sh` (one te..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 51: ";" -> end the sentence at the semicolon
WARN W12 possessive: [high] line 57: "In a Fedora 44 image with CI's test job (`./run-tests`, then CI's s..." -> keep one; turn the rest into `of` phrases or compounds
WARN S6 dash_semicolon: [high] line 57: ";" -> end the sentence at the semicolon
WARN S6 dash_semicolon: [high] line 57: ";" -> end the sentence at the semicolon
WARN S6 dash_semicolon: [high] line 58: ";" -> end the sentence at the semicolon
WARN W11 identifier_density: [high] line 58: "With only the new tests on main, and with the fix commit reverted o..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 69: "`logs/live/`: the six arms and the template logs; `logs/build/`: th..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 69: ";" -> end the sentence at the semicolon
WARN S6 dash_semicolon: [high] line 69: ";" -> end the sentence at the semicolon
WARN S6 dash_semicolon: [high] line 69: ";" -> end the sentence at the semicolon
WARN S6 long_sentence: [high] line 73: "Models used: finding by Gemini 4 Carbon, first patch (replaced) by ..." -> split after the main clause; one proposition per sentence
INFO W3 light_verb: [low] line 75: "did every step" -> use the verb the noun names (step)
result: 0 failures, 27 warnings
