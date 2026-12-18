# The salt state for sys-usb mandates preloaded sys-usb

### Qubes OS release

Qubes OS 4.3

### Brief summary

Applying the salt state to create a sys-usb also turns on preloaded qubes. This is even if I turn preloaded qubes off.

### Steps to reproduce

1. Go to Qubes global config.
2. Go to the Disposables menu.
3. Go to the Preloading section.
4. Turn off the option "Preload disposables from default disposable template".
5. In dom0, open a terminal.
6. Run `sudo qubesctl --show-output state.apply qvm.sys-usb`


### Expected behavior

Applying the salt state doesn't turn on preloading disposables.

### Actual behavior

The command's output shows it turns on preloading disposables. As part of the salt state, it also tries to preload a disposable. The menu item also shows it's on. And on system restart, it also preloads a disposable.

### Additional information

This bug means: if you depend on a USB keyboard or mouse and need to not preload disposables, then bugs that interfer with sys-usb, like #11042, are showstoppers, especially if they’re like me and preloaded disposables create more friction than is solves.

In my case, I keep preloaded disposables off since they often fail to load. My hardware is old, so it has issues loading more than one qubes at once. Preloading does just that.

I offer to stop having named disposables, especially system named disposables, depend on preloading unnamed disposables in salt policies.
