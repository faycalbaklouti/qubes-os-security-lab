# QubesOS/qubes-issues#11408

Initial setup ignores unticking "Automatically accept USB keyboard" [sec:mid]

Decision: changed (security grounds added to the first lines).

Inserted text:

Keystrokes from sys-usb reach dom0 as if the user typed them, so a compromised sys-usb (for example one taken over through a malicious USB device) could run commands in dom0. Unticking the box is how the user turns this off. The stock run below shows the `allow` policy and dom0 allowing sys-usb's keyboard after the box was unticked.
