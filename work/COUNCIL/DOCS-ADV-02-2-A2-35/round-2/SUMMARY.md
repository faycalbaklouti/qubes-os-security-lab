# Council DOCS-ADV-02-2-A2-35, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 36 s |
| reader 35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-35/round-2/cut-35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md` (13 cuts applied, 0 not found in the text).

### Cuts

- DELETE "To recover, restart the agent in the qube with `systemctl --user restart qubes-notification-agent.service`."
- DELETE "They are still worth fixing: all three components are installed by default in Qubes OS 4.3.2, and a single rejected notification is enough to stop a qube's notifications."
- REPLACE "The agent hit a literal `todo!()` panic whenever dom0 rejected a notification, for example a vendor category containing `-` or digits, such as `'x-gnome.music'`." WITH "The agent panicked at `todo!()` when dom0 rejected a notification, including vendor categories containing `-` or digits."
- DELETE "The proxy in dom0 doesn't limit notifications in flight per qube."
- REPLACE "A replaced notification that gets a reused ID made it panic with a mock host daemon. This was not shown with `xfce4-notifyd`." WITH "Reusing an ID for a replaced notification crashed the proxy with a mock host daemon. This wasn't shown with `xfce4-notifyd`."
- REPLACE "The fix lets each qube have at most `8` notifications waiting for dom0's notification daemon, and the proxy reads no more from that qube until one is answered." WITH "The proxy stops reading from a qube with `8` notifications pending until dom0's notification daemon answers one."
- DELETE "So turning audio off in dom0 doesn't trigger the fallback."
- REPLACE "It also leaves a dangling QubesDB watch pointer when the module unloads, a heap use-after-free under ASan." WITH "Unloading the module leaves a dangling QubesDB watch pointer. ASan reports a heap use-after-free."
- REPLACE "Notification agent: `notification-proxy-client.rs` hit a literal `todo!()` panic on `ReplyMessage::UnknownError`." WITH "Notification agent: `notification-proxy-client.rs` panicked on `ReplyMessage::UnknownError`."
- REPLACE "The tested packages were" WITH "Packages tested:"
- REPLACE "A separate check tested these GUI-agent, audio and notification bugs for cross-qube control of an instruction pointer (`PC`) on Qubes OS 4.3.2." WITH "We tested the GUI-agent, audio and notification bugs for cross-qube instruction pointer (`PC`) control on Qubes OS 4.3.2."
- REPLACE "To re-run it from a clone of this repository:" WITH "Rerun from a repository clone:"
- REPLACE "Three items were excluded: an unproven D-Bus ordering claim in the notification proxy, a refuted claim that `rpm-sequoia` on Fedora 41 panics, and an unused `sigparse` path." WITH "Excluded: the notification proxy's unproven D-Bus ordering claim, the refuted Fedora 41 `rpm-sequoia` panic claim and the unused `sigparse` path."

### Reader

1. This advisory covers a notification crash, several notification proxy bugs, PipeWire audio configuration and memory safety bugs, and two RPM signature verification bugs. It describes fixes and their test results. None of the findings demonstrated a security breach under the Qubes threat model.

2. A rejected notification stops all subsequent notifications from the sending qube until its agent restarts. The dom0 proxy lacks per-qube backpressure and crashed on a reused notification ID with a mock daemon. In a qube, PipeWire can select dom0 on malformed input and access freed memory when unloaded. In dom0, rpm-oxide leaks memory on each signature check and misinterprets expiry times. The practical effect of the expiry error is not stated.

3. The notification patches accept more vendor categories, return errors instead of crashing, limit pending notifications and fix ID tracking. The patched PipeWire parser rejects malformed input instead of returning domain 0. The rpm-oxide patch frees the signature and digest objects. How the PipeWire watch and signature expiry fixes work is not stated in the visible text.

4. Returning an error keeps the agent running. Limiting outstanding requests prevents one qube from building an unchecked backlog, and updating the ID map prevents crashes when IDs are recycled. The rationale for the specific limits of eight notifications and sixteen buttons is not stated.

5. I'd check whether the final notification series was tested live, since the live success cited is for an earlier version. I'd also check whether the PipeWire tests cover valid domain overrides and module unloading, and whether the RPM tests distinguish expired signatures from valid ones. I'd ask why the rpm-oxide entry cites a maintainer's request on an unrelated Xen repository.

6. I would have skimmed these sentences:

   - “They are availability, robustness, memory-leak or non-default configuration bugs, and three hostile reviews placed them below the QSB bar.”
   - “The patches are `qubes-notification-proxy-main.patch` with `r43`, `qubes-gui-agent-linux-pipewire-main.patch` with `r43`, and `qubes-rpm-oxide-main.patch`.”
   - “Packages tested: `qubes-notification-daemon-1.1.2-1.fc41`, `qubes-notification-agent-1.1.2-1.fc44`, `pipewire-qubes-4.3.21-1.fc44` and `qubes-rpm-oxide-0.2.9-1.fc41`.”
   - “`qubes-notification-proxy` uses `#![forbid(unsafe_code)]` with a Rust unwind.”
   - “Excluded: the notification proxy's unproven D-Bus ordering claim, the refuted Fedora 41 `rpm-sequoia` panic claim and the unused `sigparse` path.”
   - “Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon and Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5.”

7. There is no collapsed “Testing and verification” section. The test summary is already visible under “Fix and how it was tested.” I'd open “Files, functions and exact changes” and follow the test links to check the gaps above.
