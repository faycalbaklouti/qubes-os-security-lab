1. The Qubes devices tray interprets device names as markup. This can leave ordinary device names blank or let a qube control how its device name appears in dom0.

2. Users opening the devices menu see blank rows and submenu headers for names containing `&`. A qube can also make its device name appear in large red letters, as demonstrated with “FAKE DOM0”.

3. QubesOS/qubes-desktop-linux-manager#366 escapes device names before inserting them into markup.

4. The widget passes device names directly to `set_markup()`. Escaping them preserves the widget’s formatting while displaying the names literally.

5. I’d check that the fix covers both menu rows and submenu headers, preserves intentional formatting, and displays ordinary USB device names correctly without double escaping. I’d also check which name in `usb.ids` supplies the `&`, since it isn’t visible in the reproduction command.

6. “Written with AI assistance: an AI agent ran the test, checked the screenshot and wrote this text, and no person checked them by hand.”

7. There’s no “Testing and verification” section. I’d open “qvm-device output and widget log” to confirm the resolved Mouse name and the markup error, then follow the proof link for the results after the fix.
