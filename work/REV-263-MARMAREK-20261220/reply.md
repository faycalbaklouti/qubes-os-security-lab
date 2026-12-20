No, the relay needs the name here: it finds a RemoteVM only [by its name](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/ext/relay.py#L38-L42), and `self.target` stays a UUID after an `allow target=uuid:...` rule. With it, that call would fail at the relay, and the UUID redirect test in this PR fails, so I kept the name.

Written with AI assistance (test runs by Claude Opus 5.5, reply drafted by Claude Opus 5.5, checked by GPT 6.3 Astra).
