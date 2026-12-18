INFO title: no --title given; title checks skipped
INFO words: 1362 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO S2 heavy_subject: [low] line 3: "The Xen build of the VirtIO-GPU device server" -> start with a short subject; move the detail after the verb or into its own sentence
INFO W7 unclear_anaphora: [low] line 3: "This" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 3: "was shown" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 14: "With the `xen` feature of vm-memory, dropping the guard unmaps the ..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 22: "is NOT used" -> name the actor as subject: `qubesd removes the rule`
INFO W7 unclear_anaphora: [low] line 22: "That" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 22: "be judged" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 49: "Qubes OS 4.3.2 with Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), `q..." -> name the behaviour in words; keep one identifier
INFO W7 unclear_anaphora: [low] line 51: "It" -> repeat the noun: `this check`, `the timer`
INFO W7 unclear_anaphora: [low] line 57: "It" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 61: "weren't rerun" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 63: "Check out qubes-virtgpu-host at `b81683f9b12d` as `src/qubes-virtgp..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 64: "It takes `poc/Cargo.toml.stock` or `poc/Cargo.toml.fixed` as its `C..." -> name the behaviour in words; keep one identifier
INFO W7 unclear_anaphora: [low] line 64: "It" -> repeat the noun: `this check`, `the timer`
WARN W11 identifier_density: [high] line 65: "Build `poc/granter.c` with `cc -O2 -o granter granter.c` on a syste..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 66: "Pack the three binaries, `granter` and the shared libraries that `l..." -> name the behaviour in words; keep one identifier
INFO W7 unclear_anaphora: [low] line 66: "It" -> repeat the noun: `this check`, `the timer`
INFO W3 light_verb: [low] line 66: "makes the nine runs" -> use the verb the noun names (run)
WARN W11 identifier_density: [high] line 68: "Build `poc/xen-iovec-gntshim.rs` the same way and `poc/gntshim.c` a..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 74: "A first attempt with one qube that granted a page to itself and map..." -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 74: "wasn't looked" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 82: "were gone" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 87: "The two qubes of each run are named `granter` and `mapper` by their..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 87: "The dom0 script of the bare-metal run, `poc/dom0-run-bare-metal.sh`," -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 87: "was removed" -> name the actor as subject: `qubesd removes the rule`
WARN S6 long_sentence: [high] line 94: "Models used: finding and harness runs by Claude Fable 5.2 and Claud..." -> split after the main clause; one proposition per sentence
result: 0 failures, 9 warnings
