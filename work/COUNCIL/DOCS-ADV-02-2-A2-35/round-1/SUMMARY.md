# Council DOCS-ADV-02-2-A2-35, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md: openai/gpt-6.3-astra | 22 cuts applied, 0 not found | - | - | 43 s |
| reader 35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-35/round-1/cut-35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md` (22 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When dom0 rejects a desktop notification from a qube, the notification agent in that qube crashes, and the qube shows no more notifications until the agent restarts." WITH "When dom0 rejects a desktop notification, the sending qube's notification agent crashes. Notifications stop until the agent restarts."
- DELETE "To recover, restart the agent in the qube with `systemctl --user restart qubes-notification-agent.service`."
- DELETE "The page also covers smaller bugs in the notification proxy in dom0, the PipeWire module of qubes, and rpm-oxide in dom0."
- REPLACE "The PipeWire fallback to domain `0`, which is dom0, needs a malformed audio-domain setting, and turning audio off in dom0 doesn't trigger it." WITH "PipeWire falls back to dom0 (domain `0`) only with a malformed audio-domain setting. Disabling audio doesn't trigger it."
- REPLACE "They are still worth fixing: all three components are installed by default in Qubes OS 4.3.2, and a crash or leak in them affects normal use." WITH "A crash or leak affects normal use."
- REPLACE "The agent in the qube hit a literal `todo!()` panic whenever dom0 rejected a notification. One example is an app that sends a vendor-prefixed category containing `-` or digits, such as `'x-gnome.music'`." WITH "The agent panicked at `todo!()` when dom0 rejected a notification, including vendor categories containing `-` or digits."
- REPLACE "The final round-2 series, which adds the client mutex split and the host-ID fix, was verified in Fedora 41 and 44 containers." WITH "The final round-2 series was verified in Fedora 41 and 44 containers."
- REPLACE "dom0's notification proxy has no per-qube limit on notifications in flight. In mock-daemon testing, it also panics when a replaced notification gets a reused ID. This was reproduced with a mock host daemon, not with `xfce4-notifyd`." WITH "The proxy doesn't limit notifications in flight per qube. Reusing an ID for a replaced notification triggered a panic with a mock host daemon, not with `xfce4-notifyd`."
- REPLACE "The fix caps notifications in flight to dom0 at `8`, with a semaphore and separate locks for the client's output and map, and no deadlock appeared in a full-stack test of 12 messages of 512 KiB plus a 256 KiB signal." WITH "The fix caps notifications in flight to dom0 at `8`. A full-stack test with 12 messages of 512 KiB and a 256 KiB signal showed no deadlock."
- REPLACE "The PipeWire audio module of Qubes 4.3 ignores its `org.qubes-os.audio-domain-xid` setting, and on a malformed string it falls back to domain `0`, which is dom0." WITH "Qubes 4.3's PipeWire module ignores `org.qubes-os.audio-domain-xid` and falls back to dom0 on malformed strings."
- REPLACE "That confirms that turning audio off in dom0 doesn't trigger the fallback to `0`." WITH "Disabling audio therefore doesn't trigger the fallback."
- REPLACE "The fix frees the signature and digest objects it gets from the C library, and Valgrind then reports `0` bytes lost, against `2.3 MB / 1,000` checks before." WITH "The fix frees the C library's signature and digest objects. Valgrind reports `0` bytes lost, down from `2.3 MB / 1,000` checks."
- REPLACE "If an application crashes `qubes-notification-agent` with a vendor notification category before the fix is installed, run `systemctl --user restart qubes-notification-agent.service` inside the qube. It restores notifications at once." WITH "Before patching, if a vendor category crashes the agent, run `systemctl --user restart qubes-notification-agent.service` inside the qube to restore notifications immediately."
- REPLACE "A separate check asked whether these GUI-agent, audio and notification bugs give cross-qube control of an instruction pointer (`PC`) on Qubes OS 4.3.2." WITH "We checked these GUI-agent, audio and notification bugs for cross-qube instruction pointer (`PC`) control on Qubes OS 4.3.2."
- REPLACE "For this page, `qubes-notification-proxy` uses `#![forbid(unsafe_code)]` with a Rust unwind, and the PipeWire use-after-free on unload is local teardown inside one qube only (Class B)." WITH "`qubes-notification-proxy` uses `#![forbid(unsafe_code)]` with a Rust unwind. The PipeWire unload use-after-free is confined to one qube (Class B)."
- REPLACE "What the check found for each bug, the proof files and the command to re-run it" WITH "Results by bug, proof files and rerun command"
- REPLACE "The proof files its result as Class A1 / B / C: `0` cross-boundary `PC` control before the fixes, under Fedora `-fstack-protector-strong -fcf-protection=full`, and `PC_CONTROLLED = 0` in all cases after them." WITH "The proof records Class A1 / B / C and no cross-boundary `PC` control before the fixes under Fedora `-fstack-protector-strong -fcf-protection=full`."
- DELETE "`qubes-notification-proxy` uses `#![forbid(unsafe_code)]` Rust unwind."
- REPLACE "The `pipewire-qubes` `qdb_watch_source` unload use-after-free is local teardown inside one qube only (`Class B`)." WITH "The PipeWire unload bug affects `qdb_watch_source`."
- REPLACE "To re-run it from a clone of this repository:" WITH "To rerun from a repository clone:"
- REPLACE "Three items were excluded: an unproven D-Bus ordering claim in the notification proxy, a refuted claim that `rpm-sequoia` on Fedora 41 panics (the parser hardening from the same finding is kept), and an unused `sigparse` path, which stays unchanged." WITH "We excluded the unproven notification proxy D-Bus ordering claim, the refuted Fedora 41 `rpm-sequoia` panic claim and the unused `sigparse` path."
- REPLACE "Finding IDs and the hostile reviews (links)" WITH "Finding IDs and hostile reviews"

### Reader

1. This advisory covers a notification agent crash, several notification proxy bugs, PipeWire audio configuration and memory handling problems, and two RPM signature verification bugs. The authors found no security impact under the Qubes threat model. Only the notification agent crash has an upstream issue and PR.

2. A rejected notification stops all subsequent notifications from the sending qube until its agent restarts. The dom0 proxy has no per-qube limit on pending notifications. PipeWire can select dom0 when its audio domain setting is malformed and can access freed memory on unload. In dom0, rpm-oxide leaks memory on every signature check and misinterprets signature expiration times. The practical consequences of the expiration bug are not stated.

3. The notification fixes accept more valid categories, return errors instead of crashing, limit pending notifications and correct notification ID handling. PipeWire rejects malformed domain IDs instead of returning zero. The rpm-oxide fix frees allocated objects. The exact fixes for the PipeWire watch lifetime and signature expiration calculation aren't stated in the visible text.

4. Returning an error keeps the notification agent running, and rejecting malformed domain IDs prevents an unintended fallback to dom0. The reasons for choosing eight pending notifications and sixteen action buttons are not stated.

5. I'd check whether the final notification patches were tested live, since the live result covers an earlier revision. I'd also ask how the expiration fix was tested, whether the notification limit is per qube, and why the page says a leak affects normal use while the upstream table says rpm-oxide has no demonstrated user impact.

6. I skimmed or would have skipped these sentences:

   - “They are availability, robustness, memory-leak or non-default configuration bugs, and three hostile reviews placed them below the QSB bar.”
   - “A crash or leak affects normal use.”
   - “The patches are `qubes-notification-proxy-main.patch` with `r43`, `qubes-gui-agent-linux-pipewire-main.patch` with `r43`, and `qubes-rpm-oxide-main.patch`.”
   - “`qubes-notification-proxy` uses `#![forbid(unsafe_code)]` with a Rust unwind.”
   - “Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon and Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5.”

7. There is no collapsed “Testing and verification” section. I read the visible “Fix and how it was tested” section and would open “Files, functions and exact changes” to check the two fixes whose mechanisms weren't explained above.
