# RESUBMIT-V3-core-agent-linux-2-PR-705 round 2 (patch): answers

Author: Claude Opus 5.5 (this lane), 16 Dec 2026. One valid critique (GPT 6.3 Astra, blocks submission, 3 blocking
points). `git diff --shortstat` against main: before 3 files changed, 39 insertions(+), 2 deletions(-); after 3 files
changed, 36 insertions(+), 2 deletions(-). The diff shrank (the hook lets Python decide and exit with the answer).

## BLOCKING

1. The bridge exception matches every bridge in group 0. **Rejected for this PR, stated in the body as a limit.**
   The rule is the posted behaviour (QubesOS/qubes-issues#8222 is the Docker case it keeps working). nftables has no
   property that tells a container bridge from a bridge the user made over a NIC; the alternatives are a list of
   runtime bridge names (a denylist the guide warns against) or a new group that every runtime would have to set.
   A bridge over an uplink in group 0 keeps today's behaviour (forwarded), so nothing gets worse for that setup. A
   bridge that NetworkManager shared and then stopped sharing returns to group 0 and keeps being accepted as a
   bridge; that is the same case. The body says that forwarding from a bridge stays accepted.
2. Sharing either family puts the interface in group 3 for both. **Rejected for this PR, stated as a limit.** Groups
   are per interface, not per family; keeping the families apart needs a second group and a different rule per file,
   more state for a case (an IPv6-only or IPv4-only hotspot in a qube with Qubes IPv6 on) that nobody has reported.
   The posted commit behaves the same way. The commit message says "shares IPv4 or IPv6".
3. Evidence for compatibility. **Partly accepted.** Run in this lane on bare-metal Qubes OS 4.3.2 on RPMs built from
   v4.3.48 plus this commit (runtime files have the same blobs as on main), official package, control rebuild and
   patched: uplink to inner interface, second NIC and bridge (forwarded on official and control, dropped with the
   fix); still forwarded with the fix: bridge to uplink, downstream qube to uplink, a custom-forward rule, a
   NetworkManager shared connection, with the hotspot's group through up, `nmcli device modify` to a non-shared
   method and back, and down. Not run: Debian, a real Docker daemon, IPv6 traffic. Rejected: an integration test in
   qubes-core-admin in this PR (another repository; openQA already runs its network suites on Debian and Fedora
   templates for this PR: the run of 16 Dec 05:00 UTC on the posted head, whose two forward rules are the same as
   here, has no new failure in them).

## NON-BLOCKING

- Chain order kept; trailing counter kept.
- Dispatcher: `/bin/sh`, `GetAppliedConnection(0)` on up and reapply, `down` without D-Bus, groups 1 and 2 untouched,
  DNS and proxy part unchanged.
- Exact match: Python compares each method with `"shared"` and exits 0 only then. A failed lookup prints Python's
  traceback to the dispatcher's journal and counts as not shared (the restrictive default). A failed `ip link set`
  prints its error; DNS handling still runs.
- Commit message wording: taken ("A net qube forwards new connections from its uplink ...", the two issues with what
  each one is about, the published-port consequence).
