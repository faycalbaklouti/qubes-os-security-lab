1. A qube can control how its USB device description appears in a desktop notification by including markup. The fix makes the notification display that markup literally.

2. Users see formatting supplied by the qube in the “Device available” notification. In the example, the qube made “FAKE DOM0” appear bold and underlined.

3. The device widget escapes each notification message once. A regression test checks the escaped notification body.

4. Escaping the message prevents the notification renderer from interpreting device descriptions as markup while preserving ordinary device names. The text doesn't explain why the widget is the right place to escape it.

5. I'd check that all device notification paths escape the message exactly once, that names containing literal ampersands display correctly, and that the regression test fails before the fix.

6. “Written with AI assistance (Claude Fable 5.1 wrote the two commits and ran the tests, GPT 6.3 Astra reviewed the commits, Claude Opus 5.5 drafted this comment, GPT 6.3 Astra cut it for length).”

7. There is no “Testing and verification” section in the rendered text. I'd open the linked proof page to compare the screenshots and notification bodies before merging.
