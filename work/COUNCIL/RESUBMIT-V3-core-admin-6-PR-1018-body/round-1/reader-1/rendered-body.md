The 4.3 API docs lost the qube power state table. get_power_state() lists four of the nine states as plain text, and its "See also" box is gone. Cherry-picking #1008 onto release4.3 removed nine docstring lines: the table header and five rows. Restoring those lines returns the file to its pre-cherry-pick state. main is unaffected, so no cherry-pick is needed.

[collapsed: Testing and verification]

[collapsed: Sphinx output for get_power_state]

Written with AI assistance: AI models found the problem, wrote the commit and this text, and ran the docs builds in a container, with no check by hand.
