1. Dom0 interprets device names supplied by another qube as markup in the devices menu and notifications. That lets the providing qube change how the text looks, and even an ordinary device name containing `&` can leave a menu row blank.

2. Users can see misleading formatting or empty entries in dom0’s devices menu. A qube such as sys-usb can also control the formatting of device names in notifications.

3. The menu escapes device data before inserting it into markup. The shared notification function escapes plain-text messages once. The widget retains its own formatting, including the microphone notification’s bold qube name.

4. Plain-text labels would lose intentional formatting. Escaping names in the device object would give other callers escaped text they don’t need.

5. I’d check that every caller of the shared notification function passes plain text, that no caller already escapes its message, and that the microphone notification escapes the qube name separately. I’d also check the screenshots for the CHERRY device and the widget’s own formatting.

6. I would have skimmed these sentences:

   > That covers the device row, the submenu header, the "This device is a child of ..." line and the "Detach from ... with ..." row.

   > marmarek agreed to both changes.

   > Written with AI assistance: AI models found the bug, Claude Opus 5.5 and Claude Fable 5.1 wrote the patch and the tests and ran them on Qubes OS 4.3.2, Claude Opus 5.5 wrote this text, GPT 6.3 Astra and Gemini 4 Neon reviewed the code, and GPT 6.3 Astra reviewed the text, with nothing checked by hand.

7. Yes. I’d want to see the menu and notifications before and after the change on a running Qubes desktop. The notification daemon’s input alone wouldn’t tell me what users actually saw.
