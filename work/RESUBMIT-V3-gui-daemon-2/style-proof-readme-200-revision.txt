INFO title: no --title given; title checks skipped
INFO words: 1027 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO S2 heavy_subject: [low] line 5: "A qube's audio daemon in dom0, `pacat-simple-vchan`," -> start with a short subject; move the detail after the verb or into its own sentence
INFO W7 unclear_anaphora: [low] line 5: "It" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 17: "was read" -> name the actor as subject: `qubesd removes the rule`
WARN S6 dash_semicolon: [high] line 30: ";" -> end the sentence at the semicolon
INFO S3 agentless_passive: [low] line 35: "were built" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 35: "The tested RPM, `qubes-audio-daemon-4.4.0-1.w2b200.fc41`, was still..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 35: "The tested RPM, `qubes-audio-daemon-4.4.0-1.w2b200.fc41`, was still..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 35: "The tested RPM, `qubes-audio-daemon-4.4.0-1.w2b200.fc41`, was still..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 44: ";" -> end the sentence at the semicolon
WARN W11 identifier_density: [high] line 48: "Every commit of the revision builds with the Makefile's `-Werror` a..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 52: "`kit/t200w.sh`](kit/t200w.sh) runs the abort and flood cases for `m..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 54: "Builds: [`kit/rpmb.sh`](kit/rpmb.sh), in the container from [`kit/C..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 56: ";" -> end the sentence at the semicolon
WARN S6 long_sentence: [high] line 56: "In the revision's UNCORK case the qube-side test program blocked in..." -> split after the main clause; one proposition per sentence
WARN W12 possessive: [high] line 56: "In the revision's UNCORK case the qube-side test program blocked in..." -> keep one; turn the rest into `of` phrases or compounds
INFO S2 heavy_subject: [low] line 56: "the qube-side test program blocked in a vchan send" -> start with a short subject; move the detail after the verb or into its own sentence
WARN S6 dash_semicolon: [high] line 56: ";" -> end the sentence at the semicolon
INFO S2 heavy_subject: [low] line 56: "The normal-use step at the end of `" -> start with a short subject; move the detail after the verb or into its own sentence
WARN S6 long_sentence: [high] line 56: "The normal-use step at the end of `t200w.sh` didn't get to run for ..." -> split after the main clause; one proposition per sentence
INFO S3 agentless_passive: [low] line 56: "been started" -> name the actor as subject: `qubesd removes the rule`
WARN S6 dash_semicolon: [high] line 65: ";" -> end the sentence at the semicolon
INFO S3 agentless_passive: [low] line 70: "are cut" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 70: "Build logs are in `build/`, scripts in `kit/`, checksums in `SHA256..." -> name the behaviour in words; keep one identifier
result: 0 failures, 15 warnings
