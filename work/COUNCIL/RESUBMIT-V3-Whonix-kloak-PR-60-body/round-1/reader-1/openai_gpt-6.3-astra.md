1. This fixes a way for a Wayland compositor's runtime directory or socket name to introduce extra environment variables when kloak starts. The scanner now accepts a narrower set of paths and socket names.

2. On Wayland, a newline in either value can turn part of it into a separate environment assignment for `kloak.service`. Who can supply those values and what privileges they gain, if any, are not stated.

3. The scanner accepts only absolute runtime paths and `wayland-` socket names that match the specified character sets. It skips rejected entries and continues scanning.

4. An allow-list avoids having to implement systemd's quoting rules. The known compositors use names that fit the restriction.

5. I'd check whether any supported setup uses a custom socket name or runtime path that the new rules reject. I'd also check that the scanner still finds a valid socket after rejecting an invalid one.

6. “Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests, with no step checked by hand.”

7. Yes. I'd want to see that the extra assignment disappears from the service's actual environment and that kloak still starts normally under Wayland.
