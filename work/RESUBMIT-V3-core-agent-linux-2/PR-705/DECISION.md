# QubesOS/qubes-core-agent-linux#705: decision

**Rewrite.** The posted commit 64d6fd7d (3 files, +76 -3) was written by Gemini 4 Carbon (RESUBMIT-ATTRIB), carried a
tool Co-authored-by trailer, `Fixes:` with a colon and bare `#3644`/`#8222` references. Every changed line is written
again in this lane by Claude Opus 5.5: commit f752f1b4, tree 9ffd21e4246d72d95de82e6e9f77e62d01372dad, 3 files, +36 -2.

Decided by Claude Opus 5.5 (this lane), 16 Dec 2026.

## Owner and the change

The forward chain of table ip/ip6 qubes owns the default verdict for traffic that qubes-firewall lets through
(`iifname != "vif*" accept`), as HW42 explained on QubesOS/qubes-issues#11320. Behaviour kept from the posted commit:
`policy drop`, then accept new connections from group 2 (vifs, vif-route-qubes), group 3 (NetworkManager shared
interfaces) and bridges in group 0. qubes-nmhook sets group 3 from the applied connection read over D-Bus (the plan
round asked to keep the applied connection rather than the profile; `nmcli device modify` changes it without the
profile) and only moves an interface between groups 0 and 3. Dropped from the posted hook: the PATH change, the
interface-name check and the `|| :` that hid `ip` errors; the D-Bus program shrank from 30 lines to 12.

`ip link set ... group` places: 2 on base (setup-ip, vif-route-qubes), 3 on head, a different group. C3.1: 38 changed
non-test lines; each family file needs the same 5 lines and the hook the D-Bus lookup; the posted head had 79.

## Tests

No unit fixture exists for the rule files or the dispatcher hook, and the posted PR had none; one commit, nothing to
split. Live on bare-metal Qubes OS 4.3.2 (official, control rebuild, patched): unsolicited uplink -> inner interface,
second NIC and bridge 4/4 replies without the commit and 0/4 with it; bridge -> uplink, downstream qube -> uplink, a
custom-forward rule and a NetworkManager shared connection keep working; the hotspot group follows up, `nmcli device
modify` and down. `./run-tests` 35 OK, shellcheck clean. Not run: Debian, real Docker, IPv6 traffic.

## Council

RESUBMIT-V3-core-agent-linux-2-PR-705: round 1 plan (GPT 6.3 Astra, blocking, answered), round 2 patch (blocking,
answered: exact match, message), round 3 shape on tree 9ffd21e4 (GPT 6.3 Astra: ship, clean). Body:
RESUBMIT-V3-core-agent-linux-2-PR-705-body round 1 (clean).

## Size

`git diff --shortstat` against main: posted 3 files changed, 76 insertions(+), 3 deletions(-); final 3 files changed,
36 insertions(+), 2 deletions(-).

## Notes for the judge

- openQA ran on the posted head (comment updated 16 Dec 05:00 UTC, `openqa-pending` label); the new failures it lists
  (PDF converter, USB proxy) are outside networking. The pushed revision will trigger a new run.
- Title unchanged: `network: drop unsolicited forwarding from uplinks by default [bug:mid]`.
