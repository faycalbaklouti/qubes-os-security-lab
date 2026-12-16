1. This fixes four parsing bugs in mirage-qubes, one per commit. Two affect ordinary line reads and clipboard messages; the other two concern malformed message headers.

2. Callers of `Flow.read_line` get empty strings after the first line. Mirage unikernels using `Qubes.GUI` reject every clipboard message from dom0. A malformed QubesDB path raises `Not_found`, and large body lengths cause `Invalid_argument` in all three protocols. The QubesDB failure stops the unikernel.

3. The line reader consumes the newline. The GUI decoder accepts the entire clipboard body and logs only its length. The QubesDB decoder uses all 64 bytes when there's no NUL. The shared message reader rejects negative lengths before reading the body, with a more specific exception.

4. The newline was left in the buffer, and the clipboard decoder expected a structure that gui-daemon doesn't send. Why accept an unterminated QubesDB path rather than reject it, or change the exception while leaving the unikernel shutdown in place, is not stated.

5. I'd check whether successive reads preserve the next line, whether clipboard data arrives intact, and whether accepting a malformed path is appropriate. Is `-1` just an example of the decoded length? I'd also check whether `Fixes #83` should close the issue when #85 still covers outstanding questions.

6. I skimmed only the disclosure: “Written with AI assistance: AI models found the bugs, wrote and reviewed the patch and this text, and ran the builds and tests on bare-metal Qubes OS 4.3.2, with no step done by hand.”

7. Yes. I'd want to know which fixes were exercised with real peers, how the malformed inputs were tested, and whether the firewall was run or merely built against the branch.
