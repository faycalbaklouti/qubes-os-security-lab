1. This adds `sequoia-sqv` to the build container. The title doesn’t say which build needs it.
2. Not stated.
3. It installs the `sequoia-sqv` package in the build container.
4. Not stated.
5. Which build step needs `sqv`? Does it belong in the shared build container or only in a distribution-specific image?
6. None.
7. Yes, if available. I’d look for a build that needs `sqv` and see whether it succeeds with the package installed.
