# Round 10, part C: answers (07-MEDIUM, 08-MEDIUM, README of folder 01)

Author of the fixes: Claude Opus 5.5, written 15 December 2026, 23:40 UTC. One critic answered: GPT 6.3 Astra, one blocking point. Round 10 was the last round that the orchestrator allowed, so this part is held and is not in the published `docs.patch`. The fixes below are in the held patch `held/docs-held-A-D.patch` of the lane folder (`held/delta-round10-to-held.patch` shows them alone). No critic has reviewed them.

## Blocking point

| # | Point | Outcome |
|---|---|---|
| 1 | 07-MEDIUM: "Flush them in `sys-firewall`" and "Run this read-only check inside `sys-firewall`, or in your template" send a reader whose qube uses another net qube, such as a VPN qube, to the wrong qube. | Valid. The page's own flush command reads the net qube with `qvm-prefs "$VM" netvm`, its lead says that the net qube enforces the rules, and WORKAROUNDS.md section 7 flushes "inside its NetVM". Fixed: "Flush them in the qube's net qube: `sys-firewall` by default, or `sys-net` if the qube connects to it directly. The command below finds that net qube with `qvm-prefs`. Replace `personal` with the name of the qube whose rules you changed:" and "Run this read-only check inside the qube's net qube (`sys-firewall` by default), or in the template of that net qube:". |

## Non-blocking points

- 08-MEDIUM, "To show which binary really ran ...": now "For each run, the trace identifies the `qubes-guid` that served the test qube by its process ID, `/proc/<pid>/exe` and SHA-256."
- 08-MEDIUM, "Two things were measured ...": now "The test recorded the X window state: `framed`, `ovr` (override-redirect) and `wm_state`. In a screenshot of `:0`, it counted the red `0xcc0000` border pixels on each side of the qube's window. It also measured how much of the window manager's 24-pixel title bar the pixels and the border of the qube cover." The meaning of `BAD` follows unchanged.
- 08-MEDIUM, "they lie on top of the fullscreen window. They lie on part of its client area": now one sentence, "they lie on part of the fullscreen window's client area and on the lower 8 rows of the right part of its title bar, at x 942-1263 and y 47-276."
- 08-MEDIUM, file names of the patch variants and the harness: kept, as the critic advises.
- 08-MEDIUM, model names in the file names of the review links: kept, because the targets must not be renamed. SUMMARY.md lists the style-check failure.
- Also changed in this part, from point 2 of part A: the folder README's 04-HIGH section now says "Started again, it leaked outbound HTTP packets (`HTTP=200`)."
