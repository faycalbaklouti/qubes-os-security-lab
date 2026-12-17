# Forum courtesy advisories: which guides got a note, and why

skills loaded: qubes-description-quality clear-human-communication qubes-submission-council 2026-12-17T01:27Z

The user posts these notes; agents never post on the forum. Each `FORUM-<id>.md` has the guide's link and title on its first line; the note is everything below that line. Each thread was read on 17 Dec 2026 around 01:30 UTC through the forum's public JSON (`/t/<id>.json` plus `/t/<id>/posts.json` for every post), so "unfixed" and "not reported" below are as of that time.

## The four guides with a live-confirmed leak

| Guide | Live result in the audit | State of the thread on 17 Dec | Decision |
|---|---|---|---|
| [#35168](https://forum.qubes-os.org/t/35168) Wireguard VPN w/ namespace killswitch (1,766 views) | 154 and 116 leaked lines after the VPN qube's net qube was changed to sys-net and back; 0 and 0 with the fix ([Trace 05](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/traces/05-live-vpn-guide-35168-namespace-kill-switch-after-netvm-change.txt)) | First post unchanged since 31 Jul 2025. Posts #13 to #15 suspected a leak after a sys-vpn restart or a Wi-Fi reconnect, #14 guessed the new-eth0 mechanism, and #15 asked for a capture. Nobody confirmed or fixed it. | Note: `FORUM-35168.md`. Post it as a reply to post #15, which asked for a capture. |
| [#19141](https://forum.qubes-os.org/t/19141) Wireguard VPN setup (4.2 and 4.3) (38,441 views) | GUI firewall method only: 37 lines (DNS and ping) with the tunnel stopped; the command-line method leaked nothing (Traces 06 to 08) | Already reported and documented. The first post (last edited 17 Jan 2026) says next to the GUI method "This lets pass DNS requests to internal Qubes OS DNS servers and also ICMP, see the next section if you need to block everything" and gives the `qvm-firewall` three-liner. Post #28 (Sep 2023) said it "may leak ICMP packets (pings) if the advanced part is skipped", and post #132 (Mar 2024) said the GUI method "might end up with DNS or ping leaks". | No note: the leak is already reported in the thread and the guide offers the strict method. |
| [#3354](https://forum.qubes-os.org/t/3354) How to setup OpenVPN + Fedora(AppVM) for OVPN (7,155 views) | Tunnel down: 3 of 4 test DNS queries and a ping left sys-net; 0 with a strict dom0 rule ([Trace 45](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt), section D) | First post unchanged since 7 Sep 2023 and still says the GUI rule lets you "prevent dns-leak". Post #19 (Mar 2024) asked whether the `accept dns` line means a DNS leak; nobody answered. | Note: `FORUM-3354.md`. Post it as a reply to post #19. |
| [#13749](https://forum.qubes-os.org/t/13749) [guide] how-to setup a sys-dns qube (13,020 views) | First post: all 4 test queries left in cleartext. Post #119: 1 of 4 at first, then all 4 after the sys-dns net qube was set to none and back. The drop-in `50-sys-dns-fail-closed`: 0 in every phase (Trace 45, sections A to C) | The first post's 4.2 breakage is known in the thread (for example #52 and #65 from Dec 2023), so the note mentions it in one clause and doesn't present it as new. Post #119 (Sep 2024) asked others to confirm its nftables version and to report bugs; no reply mentions its leak after a net qube change. | Note: `FORUM-13749.md`, mainly answering post #119. Post it as a reply to post #119. |

## Guides in the audit without a live-confirmed leak (no note)

The brief covers live-confirmed leaks only, so these get no note. The ratings are from [the ranked guide audit](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/main/advisories/03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md).

| Guide | Why there is no note |
|---|---|
| #38632 OpenVPN gateway (4.2, 4.3) | LOW, not tested live: source reading only (a lower-case `type=oneshot`). |
| #39005 Amnezia VPN, Amnezia WG, VLESS | LOW: section 1 failed closed in the network-namespace model; the `sys-awg` part was read in the source only. |
| #23804 IVPN app (4.2) | LOW: the kill switch failed closed in the model. |
| #23694 ProtonVPN app (4.2) | LOW: the kill switch failed closed in the model. |
| #20933 nftables firewall guide (4.2) | LOW, informational, source reading only. |
| #25107 Mullvad VPN app | No leak with its kill switch in the model. |
| #4244 PSA: VPN for Dummies (qubes-tunnel) | Not a leak: nothing is forwarded on 4.3 (model). |
| #21172 Mullvad WireGuard (4.2 and 4.1) | Not rated: model and a template check only; on its stated Fedora template it fails closed. |
| #26528 Mullvad VPN setup (privsec.dev) | Not rated: its optional nft layer failed closed in the model. |
| #19061 Configuring a ProxyVM VPN gateway | Retracted: for Qubes 4.1 only; on 4.3 it blocks traffic instead of leaking. |
| #19072 Anonymizing your MAC address | Informational, accurate for 4.3. |
| #20438 VLESS obfuscation VPN | No leak in the model. |
| #19004 Tailscale setup | No leak; direct access is intended. |
| #19902 Transparent proxy qube | Retracted: fails closed in the model. |
| #19014, #31973, #10874, #2522, #8039 | Read in the source only; no leak claim. |

Other items in the same advisory folder are not forum guides: the upstream forwarding issue (already filed as QubesOS/qubes-issues#11320, with QubesOS/qubes-core-agent-linux#705), the GitHub VPN projects in advisories 54 to 56 (model traces only), `James333666999/qubes-core-wg` (a GitHub project; its leak was shown in a namespace lab, it is already reported as qubes-core-wg#1 with PR #2), the forum "Audio qube" guide #20685 (a qrexec policy review, no leak) and the general fast-path behaviour of Qubes described in the four-guide advisory (not a guide).

## How the notes were made

- Facts: one fact sheet per note in `work/facts/`, from the advisories, Trace 05, Trace 45, the current threads and, for two mechanisms, the audited sources (`qubes-manager` `write_firewall_conf` adds the dns and icmp rules in "Limit outgoing" mode; `setup-ip` in `qubes-core-agent-linux` skips the default route when `disable-default-route` is on, and qubesd writes the gateway to `/qubes-gateway`).
- Writer: `/srv/lanes/prose_writer.py --kind reply` with the writer card, the fact sheet and three forum replies as examples. All three texts came from `claude-opus-5-5` (`work/drafts/FORUM-<id>.writer-model.txt`); the writer drafts and the pre-council texts (`.r1.md`) are in `work/drafts/`. Fable was unavailable when the lane started (`family.note`).
- Corrections by this lane before the council, each checked against the trace or the source: #35168 said the tunnel "carried nothing" after the fix, but 4 unanswered DNS queries did reach it, so it now says lookups and connections through the tunnel failed. Its kill-switch step now says it ends with a restart, and an unverified sentence about `/qubes-gateway` became a short scope note: the scripts in later replies read PHYSICAL_ROUTE from `ip route` and resolve the endpoint by name, so they probably won't start with the fix, and they weren't tested. #3354 now names the stand-in tunnel, says "a connection to port 80" in place of "TCP" (one leaked DNS query used TCP), and says to use the server's IP address, because the strict rule also blocks name lookups from the VPN qube and the guide's `remote` is a host name. #13749 now names the disposable template generically and limits the check result to the first post and post #119.
- Council: one cut-only round, `council.py --kind reply` (records in `COUNCIL/FORUM-GUIDE-ADVISORIES-<id>/round-1/` on aws). Cutter and reader were `openai/gpt-6.3-astra`, run with `--no-model-fallback`, so a different family from the writer. RESULT clean for all three; 15, 14 and 15 cuts were applied. No separate plan round was run, because the brief asked for one cut-only round; `work/PLAN.md` holds the plan.
- After the council, from the cut texts: three cut lead-ins were restored ("yes, DNS and ping can leave outside the tunnel" for post #19, and the lead-ins of the #3354 check and the #13749 install step), and so was "the scripts in later replies". Two sentences the reader skimmed were deleted ("The capture confirms the guess in post #14." and "The Firewall rules tab says so too."), as was "They never go upstream in cleartext.", which the reader doubted. The courtesy lines stay even though the reader skimmed them, because the user asked for them. A dangling "After switching..., Qubes rewrote" and an ambiguous "a separate table that Qubes doesn't rewrite and drops forwarded DNS" were fixed. The #3354 check now counts only lines that accept DNS or ICMP. The #35168 command block gained `qvm-features sys-vpn ipv6 ''`, which the tested fix in Trace 05 also ran.
- style-check: `--kind comment --repo forum.qubes-os.org/t/<id>` gives 0 FAIL and 0 WARN for all three (`work/FORUM-<id>.style-check.txt`). Naming the forum as the target leaves out the trailer rule for QubesOS GitHub posts, which the brief says doesn't apply because the note itself says it is AI-run with no human review; without `--repo`, the checker assumes a QubesOS repository and asks for that trailer. The remaining INFO prompts were read: the passives keep the topic as subject, and the "It" in #13749 refers to the drop-in file of the sentence before.
- Links: every GitHub link in the notes returned 200 on 17 Dec, and the three WORKAROUNDS anchors exist on the rendered page.

## Model record

| Step | Model |
|---|---|
| Reading the advisories, traces, threads and sources; fact sheets; the decisions above; corrections; NOTES.md | `claude-opus-5-5` (every assistant message of this lane; no refusal fallback answered) |
| Note texts (`prose_writer.py`, writer card) | `claude-opus-5-5` (all three runs) |
| Council cut pass and reader test | `openai/gpt-6.3-astra` (all three notes) |
| Findings and live captures (earlier lanes) | as recorded in the advisories and Traces 05 and 45 |

## For the user, when posting

Copy everything below the first line of each file. Each note is meant as a reply to the post named above (#15, #19 and #119), which also notifies that post's author; nothing in the notes @-mentions anyone. The links are inline, so the forum shows no previews. Each note has three to five links; with Discourse's default settings, an account at the lowest trust level can post only two links.
