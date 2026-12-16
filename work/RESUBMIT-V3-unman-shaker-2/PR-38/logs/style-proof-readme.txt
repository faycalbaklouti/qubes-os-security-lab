INFO title: no --title given; title checks skipped
WARN lead: the first sentence names code: 'On a client qube whose `/bin/sh` is bash (every Fedora template), `git'
INFO words: 1155 visible words; human bug reports: median 144, p75 225 (information, never a gate)
WARN W11 identifier_density: [high] line 3: "On a client qube whose `/bin/sh` is bash (every Fedora template), `..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 3: "`git clone`, `git pull` and `git push` through shaker's sys-git" -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 9: "Upstream base: `https://github.com/unman/shaker` `main` `963a992539..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 21: "three arms of shaker's `git/` directory: main, this patch, and this..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 33: "Files: `test-stock.log`, `test-fixed.log`, `test-reverted.log`, `lo..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 35: "After 30 patched clones, `~/log` has exactly 30 lines, all `git-upl..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 49: "With the patch (`anatomy-fixed.log`), `~/log2` holds only `git-uplo..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 50: "is taken" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 64: "In the logs, the three throwaway qubes carry this run's own names, ..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 66: "Details: `rerun-d516f94/logs/env.log`, `setup.log`, `apply-*.log`." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 75: "For each arm, shaker's `git/` directory was copied to `/srv/salt/gi..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 75: "was copied" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 75: "were applied" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 77: "was removed" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 79: "In the server: bare repositories `big` (5 commits of 20 random 100 ..." -> keep one, move the rest out
WARN W11 identifier_density: [high] line 79: "In the server: bare repositories `big` (5 commits of 20 random 100 ..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 81: "In each client, 5 times each with a 60 s timeout: `git clone -q "ex..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 82: "Then the README's flow for an existing repository on `small` (`git ..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 85: "`loop.sh`: 30 clones of `big` in the Fedora client, 15 s timeout ea..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 85: "30 clones of `big` in the Fedora client, 15 s timeout each," -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 86: "`anatomy.sh`: one clone of `small`, then the process tree and `~/lo..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 90: "runs the real `git-qrexec` of each arm, with `wc -c` in place of `q..." -> name the behaviour in words; keep one identifier
INFO W7 unclear_anaphora: [low] line 92: "It" -> repeat the noun: `this check`, `the timer`
WARN W11 identifier_density: [high] line 102: "The server was a throwaway qube with the prefs of `git/create.sls`,..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 103: "Because `add-remote` hard-codes `sys-git`, the client remotes were ..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 105: "was clicked" -> name the actor as subject: `qubesd removes the rule`
WARN S6 long_sentence: [high] line 108: "During the reverted arm's 30-clone loop, another test on the same h..." -> split after the main clause; one proposition per sentence
INFO S3 agentless_passive: [low] line 109: "was run" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 111: "All test qubes, `/srv/salt/git` and the policy file" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 111: "were removed" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 115: "`logs/`, `scripts/`, `container-matrix/` and" -> name the behaviour in words; keep one identifier
result: 0 failures, 20 warnings
