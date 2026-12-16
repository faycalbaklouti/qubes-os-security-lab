# qusal: misspelt tag in the sys-bitcoin policy

Status: tracker note only. It is not a security issue. It is no longer part of ben-grande/qusal#148.

The sys-bitcoin qrexec policy on `main` (`ec65bd82`) has this deny line:

```
qubes.ConnectTCP *     @tag:bitcoin-clinet @anyvm   deny
```

The lines above it use the tag `bitcoin-client`, so this deny line matches no qube. For a `bitcoin-client` qube, `qubes.ConnectTCP` calls to ports other than 8332, 8333 and 8433 fall through to later policy files. Whether a later file allows any of them depends on the user's own policy. We showed no effect.

The fix is one line in `salt/sys-bitcoin/files/admin/policy/default.policy`: `@tag:bitcoin-clinet` becomes `@tag:bitcoin-client`. The 11 Dec version of #148 had it. We took it out on 16 Dec because it is not one of the #147 problems.

Written with AI assistance: an AI model found the typo while reading the policy and wrote this note, and nothing was tested by hand.
