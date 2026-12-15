Not for every restore; that line overstates it. A normal restore keeping `default_dispvm` on an existing disposable template is fine, and QubesOS/qubes-core-admin#1033 leaves it alone. It only refuses values set by the paranoid-mode restore DisposableVM. There the backup is untrusted, yet this lets it give the restored qube unprompted disposables of any existing disposable template, private data included. If that's intended in paranoid mode too, I'll close this and the PR.

Written with AI assistance.
