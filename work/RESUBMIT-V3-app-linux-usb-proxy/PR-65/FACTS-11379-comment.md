# Facts: closing comment on QubesOS/qubes-issues#11379 (our own issue; the judge closes it as completed right after posting)

Audience: Qubes maintainers triaging qubes-issues. The issue reports that the attachment cache change on qubes-app-linux-usb-proxy main reported attached USB devices with the frontend qube as backend, so `qvm-usb detach` failed. Nobody commented on the issue.

V, sentence 1: the decision in the first person and its reason: I'm closing this as completed because marmarek's revert removed the faulty cache lookup from qubes-app-linux-usb-proxy `main`. Link the revert by its full URL (a bare hash doesn't link across repositories): https://github.com/QubesOS/qubes-app-linux-usb-proxy/commit/9d4e53d72a82f9a7f2f65bea5c2ec9037e78d6c2
V, sentence 2: The cache change never reached `release4.3`, so no backport is needed. Link "`release4.3`" to its public history (https://github.com/QubesOS/qubes-app-linux-usb-proxy/commits/release4.3): its newest commit is "version 4.3.8" from 8 Dec, and the cache change was merged on 10 Dec. Don't mention version tags.

X (leave out): labels (only the Qubes team changes them), our closed PR #65 (GitHub links it), test details, #58, anything else.

Disclosure, last line, exactly:
Written with AI assistance (decision and evidence check by Claude Opus 5.5, reviewed by GPT 6.3 Astra, text by Claude Fable 5.1, checked by GPT 6.3 Astra).
