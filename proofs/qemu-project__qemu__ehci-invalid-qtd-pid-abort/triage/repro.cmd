python3 qtest-lockstep.py repro.qtest qemu-system-i386 -display none -machine accel=qtest -m 512M -machine pc -nodefaults -device usb-ehci,id=ehci -device usb-tablet,bus=ehci.0
