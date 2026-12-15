# QubesOS/qubes-anaconda-addon#30

Save the USB keyboard choice in initial setup [sec:mid]

Decision: changed (security grounds added to the first lines).

Inserted text:

Keystrokes from sys-usb reach dom0 as if the user typed them, so a compromised sys-usb (for example one taken over through a malicious USB device) could run commands in dom0; unticking the box is how the user turns that off. The tests below show the stock addon still writing the `allow` policy and dom0 allowing sys-usb's keyboard with the box unticked.
