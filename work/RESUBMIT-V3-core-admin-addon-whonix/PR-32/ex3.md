# Enable GUI event buffering for new Whonix-Workstation qubes

Pretty much as straightforward as it gets. Tested by installing in dom0 on Qubes R4.3, then rebooting, then creating a new qube based on the whonix-workstation-17 template. `gui-events-max-delay` feature was set to `100` as expected and keyboard input into apps within the qube had noticeable jitter as desired.

Fixes https://github.com/QubesOS/qubes-issues/issues/9771
