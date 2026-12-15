BLOCKING: none

NON-BLOCKING:
- “The folder path is now decoded as ASCII with your two checks” (W10, S3, T1) | Lead with the behavior rather than the decoding mechanism: “I used your checks to reject folder paths containing non-ASCII or control characters.” This answers [deeplow’s follow-up](https://github.com/freedomofpress/securedrop-workstation/pull/2071#discussion_r4935089453) directly. The style checker flagged the passive as informational, with no failures or warnings.
- “The UTF-8 decoding is gone, the check on the unquoted path stays, and new tests cover a label with a space and both errors.” (S6, T2, T3) | Drop the redundant UTF-8 clause and name the specific check: “I kept the prefix check on the unquoted path and added tests for spaces and both rejection cases.” This preserves [deeplow’s original request](https://github.com/freedomofpress/securedrop-workstation/pull/2071#discussion_r4934868978) without repeating the first sentence.
- Scope and placement | Keep the reply inline after the revision. Leave the unmount message, documentation, commit history, proof links and trace folds out. The [review thread](https://github.com/freedomofpress/securedrop-workstation/pull/2071#discussion_r4934868978) concerns path handling. The tests substantiate coverage of both rejected inputs, not their exact error messages. D2.6 applies to PR descriptions, not inline replies.
- Disclosure | Keep the final parenthesized attribution under AGENTS.md and D5.1. The supplied `PRS.md` describes QubesOS repositories, so it establishes no separate SecureDrop preference for disclosure wording.

CHOICE: n/a. The reply offers no alternatives. Strict printable ASCII with immediate failure follows deeplow’s proposed behavior rather than broadening accepted input or prompting again.

VERDICT: ready after the non-blocking changes
