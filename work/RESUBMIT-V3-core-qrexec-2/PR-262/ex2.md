Title: policy: make policy_path arg to FilePolicy optional

It already handles the case of `None` to use default path. Make it
actually optional.

Fixes QubesOS/qubes-issues#10329
