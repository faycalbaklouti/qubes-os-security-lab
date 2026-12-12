# google-chrome.repo checks behind qubes-issues#11385

Fedora 44 container using the repo file from the official fedora-44-xfce template and the patched one; dnf talks to the real Google repository.

The files are copied verbatim from the test run's working directory (only lab host names, addresses and instance IDs would be replaced; paths like `/srv/qubes-lab/runs/...` are the lab's scratch directories).

| File | Bytes |
|---|---|
| [`f5-official-fedora-44-xfce-202609140233.txt`](f5-official-fedora-44-xfce-202609140233.txt) | 2921 |
| [`f5-dnf-pre.txt`](f5-dnf-pre.txt) | 1231 |
| [`f5-dnf-post.txt`](f5-dnf-post.txt) | 1192 |
| [`f5-install-pre.txt`](f5-install-pre.txt) | 695 |
| [`f5-install-post.txt`](f5-install-post.txt) | 695 |
| [`f5-override-effective.txt`](f5-override-effective.txt) | 91 |
