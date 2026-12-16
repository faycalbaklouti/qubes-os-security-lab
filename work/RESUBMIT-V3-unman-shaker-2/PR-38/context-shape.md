# Context for the shape round: unman/shaker#38, revision after shape round 2

Repository: unman/shaker (Salt formulas for Qubes OS by unman). No test framework, no CI. Base main 963a992539822518245dfb40533f909e33cac51e.
New head: one commit d516f941fb5a1e09fbf183cc61d4d27ee1374057, tree 3ba53389a23e0e600bc0a2d3478c5cec0d2cb3c7. This tree is what ships.

Round 2 (Gemini 4 Neon) said shrink on the posted tree 2e22e0cf, whose line 5 was
`( echo $GIT_EXT_SERVICE $2 $3; exec cat) </dev/null | tee -a  /home/user/log > /home/user/log2 &`:
with /dev/null as stdin, `exec cat` and its subshell were dead code. Only that removal was applied: the redirection, `; exec cat` and the parentheses are gone. The commit message was rewritten for the deletion and the subject now uses the repository's `<Component> - <summary>` form.

The whole file after the change (git/git-qrexec, the client-side git ext:: helper installed by git.install_client):

```sh
#!/bin/sh

VMNAME=$1

echo $GIT_EXT_SERVICE $2 $3 | tee -a  /home/user/log > /home/user/log2 &
(echo $GIT_EXT_SERVICE $2 $3; exec cat) | qrexec-client-vm $VMNAME qubes.Git+$3
```

Line 5 was added by unman in f67aea1 as a copy of line 6 with tee, in the commit that put the repository name into the call (qubes.Git+$3). Under dash (Debian clients), its cat read /dev/null, so it logged only the request line; under bash (Fedora clients) it read git's input, and part of that never reached the server.

Checks on the new tree: sh -n, dash -n, bash -n pass; shellcheck -s sh gives the same eight SC2086 notes as main and nothing new.
Reproducer with the real file content and wc -c in place of qrexec-client-vm, 20 runs per shell on 108,917 bytes: main bash 0/20, bash --posix 3/20, dash 20/20; this tree 20/20 on all three; reverted (byte-identical to main) 1/20, 0/20, 20/20. A live run of the three trees on Qubes OS 4.3.2 bare metal with the formula's states is in progress.
