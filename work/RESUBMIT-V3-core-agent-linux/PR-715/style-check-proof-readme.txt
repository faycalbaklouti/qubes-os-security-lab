WARN models-line: the per-step model list belongs on the proof page, not in the body
WARN title: issue titles carry no component prefix; maintainers set the C: label
INFO title: 42 characters before the tag
WARN lead: the first sentence names code: 'A compromised qube that the policy lets call `qubes.OpenInVM` on anoth'
INFO words: 733 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO S2 heavy_subject: [low] line 3: "A compromised qube that the policy lets call `qubes.OpenInVM` on an..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 3: "A compromised qube that the policy lets call `qubes.OpenInVM` on an..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 5: "On Xfce, `xdg-open` hands the file to `exo-open`, which runs its `E..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 6: "The change (`fix01-main.patch`, in `qubes-rpc/qubes-open`) refuses ..." -> name the behaviour in words; keep one identifier
WARN S11 parenthetical: [high] line 14: "The calling qube (here: work) is based on `fedora-44-xfce` (stock)." -> keep one, move the rest out
WARN S11 parenthetical: [high] line 14: "The target qube (here: target) is based on `fedora-44-xfce` or `deb..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 14: "The target qube (here: target) is based on `fedora-44-xfce` or `deb..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 17: "Target packages: Fedora `qubes-core-agent-4.3.48-1.fc44`, `exo-4.20..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 17: "Debian `qubes-core-agent 4.3.48-1+deb13u1`, `exo-utils 4.20.0-1`, `..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 20: "The Debian target's template is a clone of `debian-13-xfce` with th..." -> name the behaviour in words; keep one identifier
WARN S6 dash_semicolon: [high] line 24: ";" -> end the sentence at the semicolon
WARN S6 long_sentence: [high] line 28: "From the calling qube it runs `qvm-open-in-vm [--view-only] target ..." -> split after the main clause; one proposition per sentence
WARN W11 identifier_density: [high] line 28: "From the calling qube it runs `qvm-open-in-vm [--view-only] target ..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 30: "Then it opens a `.txt`, `.html`, `.pdf` and `.png` file the same wa..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 43: "`REPORT.DESKTOP` and `report.kdelnk` did not run `Exec=` on stock e..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 44: "are refused" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 46: "Logs: `logs/stock-fc44.log`, `logs/fixed-fc44.log`, `logs/stock-deb..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 50: "were not run" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 50: "There `xdg-open` doesn't use `exo-open`, and the only change is tha..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 51: "is refused" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 52: "were not run" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 58: "All throwaway qubes, cloned templates and the policy file" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 58: "were removed" -> name the actor as subject: `qubesd removes the rule`
WARN S6 long_sentence: [high] line 60: "Models used: finding by Gemini 4 Carbon, patch by Claude Opus 5.5 (..." -> split after the main clause; one proposition per sentence
INFO W3 light_verb: [low] line 62: "did every step" -> use the verb the noun names (step)
result: 0 failures, 20 warnings
