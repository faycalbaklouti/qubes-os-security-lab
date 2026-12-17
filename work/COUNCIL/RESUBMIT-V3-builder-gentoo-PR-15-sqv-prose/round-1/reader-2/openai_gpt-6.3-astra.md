1. The Gentoo builder will use `sqv` to verify stage3 and Portage when preparing the base chroot. The title classifies this as a low-priority security fix.

2. Not stated.

3. It uses `sqv` to verify stage3 and Portage.

4. Not stated.

5. What does the current verification miss? Which signing keys does `sqv` trust, and does the build stop if verification fails? Is `sqv` available in every supported build environment?

6. None. I read the entire title.

7. Yes. I’d want to see a successful build with valid signatures and confirmation that invalid signatures stop the build.
