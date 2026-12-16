INFO title: no --title given; title checks skipped
WARN lead: the first sentence names code: 'With `main`, an X server that can't open `/dev/xen/privcmd` shows no q'
INFO words: 895 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO S2 heavy_subject: [low] line 3: "an X server that can't open `" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 3: "is shown" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 3: "isn't affected" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 3: "An interface qube whose X server has no privcmd access" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 3: "is made" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 5: "Its commit is `c7ffe6dabef357deacb2e8c7f51cbba9716e4148`, with tree..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 9: "`qubes-guid` for a throwaway qube runs on it, and" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S2 heavy_subject: [low] line 23: "MFN request: a probe program ([`kit/mfnprobe.c`](kit/mfnprobe.c)) p..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 42: "For `main` and for the commit above, built in the Qubes `host-fc41`..." -> name the behaviour in words; keep one identifier
INFO W7 unclear_anaphora: [low] line 50: "It" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 62: "was installed" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 62: "was removed" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 68: "With privcmd, `mmap_mfns()` runs as on `main`, and the stub test's ..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 69: "`qubes-guid` on the real `:0` session: in that dom0 session `qvm-st..." -> name the behaviour in words; keep one identifier
result: 0 failures, 5 warnings
