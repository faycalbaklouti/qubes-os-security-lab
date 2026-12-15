# style-check, 2026-12-14T20:14:15Z, proof README.md sha256 b990de23d2dbd4a2, --repo faycalbaklouti/qubes-os-security-lab (the README is published in our tracker, not on QubesOS; without --repo the checker assumes a QubesOS target and asks for 'Written with AI assistance.' last, which 3 of 304 published tracker proof READMEs have)
INFO title: no --title given; title checks skipped
INFO words: 1489 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO S3 agentless_passive: [low] line 3: "been inserted" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 3: "A card with an unencrypted `qubes_dom0` volume group" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 3: "was booted" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 3: "was ignored" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 7: "was typed" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 43: "was still loaded" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 55: "wasn't set" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 57: "was typed" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 57: "was detected" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 61: "were written" -> name the actor as subject: `qubesd removes the rule`
INFO W7 unclear_anaphora: [low] line 65: "It" -> repeat the noun: `this check`, `the timer`
INFO S2 heavy_subject: [low] line 85: "The copy in the image of the running kernel" -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 97: "The reader is QEMU 8.2 `sdhci-pci` (PCI class 0805, ID `1b36:0007`)..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 112: "`scripts/u32-p255.sh`: checks that the stock file matches upstream," -> start with a short subject; move the detail after the verb or into its own sentence
INFO W7 unclear_anaphora: [low] line 118: "It" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 118: "was typed" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 132: "Lab paths are replaced by `/lab`, `/work` and `/root/test` in the l..." -> name the behaviour in words; keep one identifier
result: 0 failures, 2 warnings
exit=0
