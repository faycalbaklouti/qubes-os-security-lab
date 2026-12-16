# Facts for a reply on QubesOS/qubes-desktop-linux-manager#366, addressed to ben-grande and marmarek

## The thread

- ben-grande (18:09 UTC): wants a stricter safe set than all printable ASCII, "Note that if things are passed to a shell, some symbols shouldn't be interpret differently also, so `&` should be sanitized also".
- marmarek (18:21 UTC): "Excluding `<` and `>` from device descriptions globally is probably too far, those are valid characters to use there. Escaping when displaying them is IMO the correct approach."
- Our previous reply (17:56 UTC) already covered usb.ids names with `&` and Pango. Don't repeat it, and don't restate marmarek's point back to him.

## New facts (upstream main, 16 Dec)

1. We searched the device code in qubes-core-admin, qubes-app-linux-usb-proxy, qubes-core-admin-client, qubes-desktop-linux-manager, qubes-manager, qubes-linux-utils, qubes-gui-daemon (microphone) and qubes-video-companion (webcam), and didn't find any code that passes a device name or description to a shell. Attach and detach don't send the description to the qube's service. For USB they send the backend qube name and the port id: https://github.com/QubesOS/qubes-app-linux-usb-proxy/blob/9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2/qubesusbproxy/core3ext.py#L714-L719
2. The devices widget's notifications ("Device X is available.", "Attaching X to Y" and five more) include the description unescaped. They all go through `emit_notification`, which passes the text to `Gio.Notification.set_body()`: https://github.com/QubesOS/qubes-desktop-linux-manager/blob/364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2/qui/devices/device_widget.py#L860-L870 . dom0's notification daemon advertises body markup. This PR doesn't touch those calls. Don't list the notification strings.

Say only what the source shows. Don't predict how a notification renders (not observed).

## The question

Should this PR also escape the description in the widget's notifications, or would you rather have that in a separate PR? Name the PR and the notifications in the question itself; don't refer back with "it" or "them".

GLib passes the body to the notification daemon unchanged (gio/gfdonotificationbackend.c), so escaping in the widget wouldn't double-escape. Mention this only if it fits in a clause.

## Rules for the text

- Sentence 1 answers ben's shell point.
- 3 to 5 sentences, plain developer prose, `@ben-grande @marmarek` at the start is fine.
- The two links as given (full permalinks), no others.
- No security framing; the PR is [bug:low].
- No disclosure line: the lane adds it.
