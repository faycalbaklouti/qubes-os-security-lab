# Facts for the reply: QubesOS/qubes-core-agent-windows#21

A top-level comment that answers omeg's comment of 14 Dec 17:14 UTC (https://github.com/QubesOS/qubes-core-agent-windows/pull/21#issuecomment-7707470649). Nobody has answered it yet. The reply asks one design question before the next revision; no code is pushed with it.

## His request (for context; don't restate it)

Keep opening documents with the OS handlers so PDF and DOCX stay usable. Store approved handler associations (executable and fixed arguments) in the Qubes registry config. Build that list "either during QWT setup or on the first run of `vm-file-editor`" from the OS handlers, blocking dangerous ones there. The list stays unchanged until a QWT update or the user changes it. Other files open in the text editor. Run handlers with `CreateProcess`. Support a handler that starts children and exits.

## What I found (observed)

- I wrote a prototype that builds the list on the first run of vm-file-editor. With UAC on, the Windows default, it couldn't save the list: vm-file-editor runs as the logged-on user with a Medium-integrity token, and creating the key under `HKLM\SOFTWARE\Invisible Things Lab\Qubes Tools` failed with error 0x5 (Access is denied). A PDF sent with `qvm-open-in-vm` then opened in Notepad.
- With UAC off, as `qvm-create-windows-qube` sets it, the same prototype stored the list.

## Proposals (not tested; say so)

- QWT setup could build the machine-wide list, since it runs elevated. It would need to see the user's handlers, not only have the right to write the key, and it means a change in the installer as well.
- Or the list could be per user, built on first use under `HKCU`. Each user would get their own list, outside the Qubes registry config he named.
- Either way, a new file association takes effect only when the user or a QWT update changes the list.

## The question (last sentence before the disclosure)

Which one does he prefer: building the machine-wide list in QWT setup, or a per-user list built on first use? Setup first, because it keeps the configuration place he named.

## Don't include

The other five points of his design (they need no answer), our review history, test harness problems, numbers of lines or commits, lab names, and any promise of a date.

## Disclosure (added by the lane after the text; don't write it)
