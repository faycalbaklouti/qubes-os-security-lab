If an untrusted pull request author controls the repo archive, they can make the API publish openQA server files across the published build directory boundary. I expect they do, because in the three projects I checked GitLab takes the CI configuration from a merge of the pull request. They need no write access, only an `openQArun` comment from an allow-listed user. The API can unpack the archive of a commit pushed after the requester's review.

The API uses `unzip`, which restores archived symlinks. The loop moving `repo/`'s contents into the build follows a symlink named `repo`. On a test openQA instance I showed that the API moved a server directory's contents into the build and the web server served them. The API published symlinks to `/etc` and openQA's configuration files unchanged.

The API now unpacks with `zipfile` into a temporary directory and renames only `repo/` into place. It re-creates only a symlink whose target is the bare name of a regular file beside it, as `repo-add` makes in an Arch repository. For any other symlink the API returns 500 and publishes nothing.

This code used `zipfile` until 500709b. That commit switched to `unzip` because `zipfile` creates no symlinks. After `unzip`, a walk over the unpacked tree misses a symlink below a directory that the archive stores with mode 0311.

Modes now come from the service umask and stored times are lost, because `zipfile` restores neither. With the default umask 0022, a 0755 executable becomes 0644.

[collapsed: Testing and verification]

[collapsed: Before: main]

[collapsed: After: the fix]

[collapsed: Regression check: a real archive]

[collapsed: After reverting the fix]

[collapsed: Function-level check]

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on a test openQA instance, with nothing checked by hand.
