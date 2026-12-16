# Council RESUBMIT-V3-desktop-linux-manager-PR-366-reply-shell, round 2 (reply, QubesOS/qubes-desktop-linux-manager), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-r2.txt: ai-gateway/gemini/gemini-4-neon | 2 cuts applied, 0 not found | - | - | 171 s |
| reader reply-r2.txt: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 110 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-r2.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-manager-PR-366-reply-shell/round-2/cut-reply-r2.txt` (2 cuts applied, 0 not found in the text).

### Cuts

- DELETE "("Device X is available.", "Attaching X to Y" and five more)"
- DELETE "This PR doesn't touch those calls."

### Reader

1. This is a follow-up PR comment to `@ben-grande` and `@marmarek` reporting that a search across eight Qubes repositories found no code passing device names or descriptions to a shell, noting that USB attach and detach send only the backend qube name and port ID. It also flags one additional place in `qui/devices/device_widget.py` where device descriptions go unescaped through `emit_notification` into `Gio.Notification.set_body()` while dom0's notification daemon advertises body markup. It ends by asking whether notification escaping should be added to the current PR or handled in a separate PR.

2. Partly not stated. The text does not state the underlying bug in the PR itself or who is affected by it, and for the shell question it reports finding nothing wrong. For the newly mentioned notification path, it states only the mechanism (unescaped descriptions passed through `emit_notification` to `Gio.Notification.set_body()` while dom0's notification daemon advertises body markup), without stating what actually goes wrong visually or functionally for dom0 users or confirming that markup is actually interpreted.

3. Not stated. The text is a review reply reporting a code search and asking a scope question, not a description of what the PR changes.

4. Not stated.

5. Before answering the scope question or merging, I would check or ask:
- Whether `Gio.Notification.set_body()` actually results in rendered markup in dom0's notification daemon, or whether GLib's FreeDesktop notification backend already escapes plain-text bodies when `body-markup` is advertised (since escaping in Python on top of that would cause double-escaped text in normal notifications).
- What every caller of `emit_notification` passes in `qui/devices/device_widget.py` (whether any caller passes intentional markup or already-escaped strings, and whether descriptions are sanitized earlier), to know whether escaping belongs inside `emit_notification` or at specific call sites.
- Whether the cross-repo check for shell usage actually covered non-USB device classes (block, PCI, mic, etc.) and other device code paths, since the only evidence linked is USB attach and detach in `qubes-app-linux-usb-proxy`.
- Clarification of what "it" and "them" refer to in the final question (this PR vs. `emit_notification`, and device descriptions vs. whole notification bodies), and if notification escaping is genuinely needed, whether it is better kept out of this PR and done separately to keep review scope small.

6. Would have skipped:
> Written with AI assistance (Claude Opus 5.5 searched the code, Claude Fable 5.1 drafted the reply, GPT 6.3 Astra reviewed the plan and cut the text).

Skimmed (read the conclusion, skimmed the list of eight repositories in the middle):
> @ben-grande @marmarek I searched the device code in core-admin, the USB proxy, core-admin-client, this repo, qubes-manager, linux-utils, gui-daemon and video-companion, and didn't find any code that passes a device name or description to a shell.

(I also visually skimmed over the full-SHA GitHub URLs in the second and third sentences, though I read the prose around them; the comment is short enough that I would not skip the other sentences.)

7. There is no "Testing and verification" section in this text. If there were one attached to this reply, I would open it only to check whether a live dom0 test actually reproduced markup rendering through `Gio.Notification.set_body()` rather than inferring it from the daemon's advertised `body-markup` capability.
