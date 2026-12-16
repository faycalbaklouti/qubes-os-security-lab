## Screenshots

The only edits cover the persistent qube’s and disposables’ names in window title bars and the disposable’s name in the copy prompt’s Source field.

![Bookmark chooser with planted entries](kvm-guest/screenshots/stock-ascii-chooser.png)

In ASCII mode, the 0.17.5 chooser lists planted browser pages, local files and script addresses alongside the test entries.

![about:config in a fresh disposable](kvm-guest/screenshots/revert-about-config-tab.png)

After reinstalling 0.17.5, picking the planted `about:config` bookmark opens the page without its warning.

![Chooser in UTF-8 mode with three spoofed entries](bare-metal/screenshots/arm1b-stock-utf8-rofi-all4.png)

The 0.17.5 UTF-8 chooser shows three spoofed entries and one normal entry. The carriage-return entry shows a fake address and hides the URL column. The override reverses that column. The wide-space entry puts a fake address in it. At 1024 pixels wide, even the normal entry shows only the start of its URL.

![Firefox showing the hidden address](bare-metal/screenshots/arm1b-stock-utf8-rofi-bidi.png)

Picking the carriage-return entry reveals the hidden address in the address bar. The chooser in front is filtered for the override entry.

![Chooser in UTF-8 mode with the prototype patch](bare-metal/screenshots/arm2b-patched-utf8-rofi-all4.png)

The prototype patch replaces the carriage return and override with `_`, revealing the start of the real address. The wide-space entry still shows the fake address.

![dom0 copy prompt in front of the Log into chooser](kvm-guest/screenshots/patched-ctrl-shift-s-filecopy-prompt.png)

With the prototype patch, Ctrl-Shift-s after a download opens the dom0 copy prompt. The script had stopped waiting for the "Log into" chooser of the login check, and this later screenshot shows that chooser open behind the prompt.
