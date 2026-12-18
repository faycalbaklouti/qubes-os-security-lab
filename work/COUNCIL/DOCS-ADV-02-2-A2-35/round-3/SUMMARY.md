# Council DOCS-ADV-02-2-A2-35, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md: openai/gpt-6.3-astra | 20 cuts applied, 0 not found | - | - | 46 s |
| reader 35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-35/round-3/cut-35-LOW-notification-proxy-panic-pipewire-domid-and-rpm-oxide-leaks.md` (20 cuts applied, 0 not found in the text).

### Cuts

- DELETE "To recover, restart the agent in the qube with `systemctl --user restart qubes-notification-agent.service`."
- REPLACE "They are availability, robustness, memory-leak or non-default configuration bugs, and three hostile reviews placed them below the QSB bar." WITH "These are availability, robustness, memory-leak or non-default configuration bugs."
- DELETE "They are still worth fixing: all three components are installed by default in Qubes OS 4.3.2, and a single rejected notification is enough to stop a qube's notifications."
- REPLACE "The agent hit a literal `todo!()` panic whenever dom0 rejected a notification, for example a vendor category containing `-` or digits, such as `'x-gnome.music'`." WITH "The agent panicked at `todo!()` when dom0 rejected a notification, including vendor categories containing `-` or digits."
- REPLACE "Standard `[a-z.]` categories like `'im.received'` already pass dom0's check." WITH "Standard `[a-z.]` categories already pass dom0's check."
- REPLACE "The fix allows `-` and digits, and returns a clean D-Bus error instead of panicking." WITH "The fix allows `-` and digits and returns a D-Bus error instead of panicking."
- REPLACE "The final round-2 series was verified in Fedora 41 and 44 containers." WITH "The final series was tested in Fedora 41 and 44 containers."
- REPLACE "The proxy stops reading from a qube with `8` notifications pending until dom0's notification daemon answers one." WITH "At `8` pending notifications, the proxy stops reading from that qube until dom0's daemon answers one."
- REPLACE "and updates the ID map on replaced and new notifications alike, so recycled host IDs don't cause a panic." WITH "and updates the ID map for both replaced and new notifications to prevent panics on reused host IDs."
- DELETE "So turning audio off in dom0 doesn't trigger the fallback."
- REPLACE "A lab-assisted live check with `ctypes` and QubesDB saw `get_domid_from_qdb` in the final `libpipewire-module-qubes.so` return `-22` instead of `0`." WITH "In a lab-assisted live `ctypes` and QubesDB check, the final module's `get_domid_from_qdb` returned `-22` instead of `0`."
- REPLACE "In the tests, the misread expiry made a genuine GnuPG 2.4 signature valid for one day fail as `SignatureExpired` one hour after it was made, and a signature that never expires (`0`) failed too." WITH "In tests, a genuine one-day GnuPG 2.4 signature failed with `SignatureExpired` after one hour. A signature with no expiry (`0`) also failed."
- REPLACE "With the fix, that signature is accepted until one day after its creation" WITH "The fix accepts the one-day signature until it expires"
- REPLACE "Notification proxy: the semaphore caps in-flight dom0 notifications at `8`, with split client `out` / `map` locks." WITH "Notification proxy: a semaphore enforces the limit of `8`. The client has separate `out` and `map` locks."
- REPLACE "rpm-oxide: the fix corrects the FFI ownership in `RpmKeyring::validate_sig()`, so `RawSignature` and `DigestCtx` are freed." WITH "rpm-oxide: `RpmKeyring::validate_sig()` now frees `RawSignature` and `DigestCtx`."
- REPLACE "If a vendor category crashes the agent, run `systemctl --user restart qubes-notification-agent.service` inside the qube to restore notifications at once." WITH "If a vendor category crashes the agent, restore notifications immediately in the qube with `systemctl --user restart qubes-notification-agent.service`."
- REPLACE "A separate check tested these GUI-agent, audio and notification bugs for cross-qube control of an instruction pointer (`PC`) on Qubes OS 4.3.2." WITH "The check covered cross-qube instruction pointer (`PC`) control in GUI-agent, audio and notification bugs on Qubes OS 4.3.2."
- REPLACE "To re-run it from a clone of this repository:" WITH "To rerun from a repository clone:"
- DELETE "Three items were excluded: an unproven D-Bus ordering claim in the notification proxy, a refuted claim that `rpm-sequoia` on Fedora 41 panics, and an unused `sigparse` path."
- DELETE "## Corrections to this page"

### Reader

1. **What is this about?**

   A desktop notification with a vendor category such as `x-gnome.music` can crash a qube's notification agent. The advisory also covers separate bugs in the notification proxy, PipeWire and RPM signature verification. None demonstrated a security vulnerability under the Qubes threat model.

2. **What goes wrong today, and for whom?**

   - Users lose notifications from the affected qube until its agent restarts.
   - The dom0 notification proxy has no per-qube limit on pending notifications. A reused notification ID caused a panic with a mock daemon, but this wasn't reproduced with `xfce4-notifyd`.
   - PipeWire can select dom0 when given a malformed audio-domain setting. Unloading the module also causes a use-after-free within the qube. Disabling audio normally doesn't trigger the fallback.
   - `qubes-rpm-oxide` leaks memory on every signature check and can reject valid signatures prematurely. No resulting user impact was demonstrated.

3. **What does the change do?**

   The patches accept vendor notification categories, return errors instead of crashing, limit outstanding notifications per qube and correct notification ID handling. PipeWire rejects invalid domain settings. The RPM patches free allocated objects and correct signature expiry handling. The visible text doesn't explain how the PipeWire unload bug is fixed.

4. **Why this approach?**

   A rejected notification shouldn't prevent subsequent notifications from reaching the user. Per-qube limits bound outstanding work, and rejecting malformed audio settings avoids silently selecting dom0. The text doesn't explain why the limits are eight pending notifications and sixteen action buttons.

5. **What would you check or ask before merging?**

   - Was the final notification patch tested in a live qube, including a rejected notification followed by a valid one? The live result covers an earlier version.
   - Does the PipeWire fix preserve valid audio-domain settings and normal audio disabling, and does it eliminate the unload use-after-free?
   - Does the expiry fix accept signatures with no expiry and reject genuinely expired signatures?
   - Which patches are actually included in the open notification PR? I'd also ask why these independent findings share one advisory.

6. **Which sentences did I skim or would I skip?**

   > These are availability, robustness, memory-leak or non-default configuration bugs.

   > Smaller fixes send the category as a D-Bus string (`"s"`) instead of a byte array (`"ay"`), keep `false` boolean hints, and strip newlines from single-line titles and button labels.

   > The patches are `qubes-notification-proxy-main.patch` with `r43`, `qubes-gui-agent-linux-pipewire-main.patch` with `r43`, and `qubes-rpm-oxide-main.patch`.

   > The tested packages were `qubes-notification-daemon-1.1.2-1.fc41`, `qubes-notification-agent-1.1.2-1.fc44`, `pipewire-qubes-4.3.21-1.fc44` and `qubes-rpm-oxide-0.2.9-1.fc41`.

   > `qubes-notification-proxy` uses `#![forbid(unsafe_code)]` with a Rust unwind.

   > Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon and Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5.

7. **Would I open “Testing and verification”? Why or why not?**

   There is no collapsed section with that title. “Fix and how it was tested” is already visible. I'd follow the linked Rust and PipeWire summaries to check which tests covered the final patches, particularly where the live evidence covers an earlier version or an assisted test.
