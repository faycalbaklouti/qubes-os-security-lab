# Round 1 (prose, cut-only) responses, RESUBMIT-V3-desktop-linux-manager-366-notify-body

Writer: Claude Opus 5.5 (prose_writer.py, WRITER-OUT model=claude-opus-5-5; fifth draft, the first four kept as body-draft-1.md to body-draft-4.md: the first opened with a title line, put the Fixes line above the folds and narrated testing in the visible text; the second said usb.ids names the device "Mouse: CHERRY ...", but "Mouse:" is the category Qubes adds; the third gave the menu's red-letters result to the wrong test device; the fourth left the notifications' normal-use result out of the Testing fold; each time the facts were corrected and the writer ran again, and no draft was edited by hand). Critic: GPT 6.3 Astra (body: 12 cuts applied, reader 0 open points; title: 0 cuts). These answers by Claude Opus 5.5.

## Cuts

All twelve body cuts taken as they are. body.md is cut-body.md byte for byte (sha256 equal), including two whitespace leftovers of the DELETE cuts (a double space after "underlined." and a leading space before "Plain-text labels"), which render the same. The title is unchanged (cut-title.txt equals title.txt), so the item carries no title_file.

## After the cut

Nothing restored, nothing changed. The disclosure sentence was added before the round from the lane record and passed the round unchanged.

## Reader points (body)

5. Callers, escaping once, the microphone notification, screenshots: all seven callers of `emit_notification` (`qui/devices/backend.py` 357, 373, 388, 399, 412 and `qui/devices/device_widget.py` 333, 371 at the PR head) pass plain text, and none escapes its message, so nothing is escaped twice (the live run's patched bodies show one level of `&lt;`/`&amp;`). The microphone notification puts a qube name into `<b>`; qube names can't contain markup characters (qubesd validates them), and this PR doesn't touch it. The CHERRY screenshots of both packages are on the proof page (`366n-official-amp-available.png`, `366n-patched-amp-available.png`).
6. The skimmed sentences stay, because the orchestrator's decision of 16 Dec (09:42Z) for this lane is to take the last round's cut text byte for byte. Each is also true and carries something a reviewer uses. "That covers the device row, ..." names the four labels whose behaviour changes (a behaviour change, one of the facts a cut text keeps). "marmarek agreed to both changes." is the maintainer's agreement in this thread (18:21 UTC: "Escaping when displaying them is IMO the correct approach"; 19:59 UTC: "It's okay to add it here"). The disclosure sentence always stays.
7. Before and after on a running desktop: the Testing fold carries two full-screen dom0 screenshot pairs, the menu (nested Qubes OS 4.3.2) and the notification (bare-metal Qubes OS 4.3.2), and the proof page has all 25 screenshots of the notification run.

## Reader points (title)

The title stays: it names the component and the behaviour, both changed places are Pango markup (menu labels, and the notification body that the daemon renders), and the critic cut nothing.
