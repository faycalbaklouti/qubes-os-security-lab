A compromised qube can choose which RemoteVM its call reaches when two or more share a relay qube. The caller's choice overrode the user's selection in the dom0 `ask` prompt or the target set by `allow target=`. With the stock `ask` rule for file copies, the file reached the RemoteVM the caller named while dom0 logged the one the user picked. The same happened with `allow target=`, by name and by UUID. An explicit `deny` for the caller's target still blocks the call. The other system's policy still applies. RemoteVMs are opt-in and set up by hand; a default install has none.

The same bug is behind the issue: `qvm-copy <file>` with a RemoteVM picked in the prompt fails with "Request refused", because the relay is told `@default`.

`AllowResolution.execute()` now uses the resolved target's name instead of the caller's target in `TRANSPORT_RPC+<target>+<service>`. A request or policy can specify a UUID, but the relay looks up RemoteVMs by name. The relay now accepts calls that name a RemoteVM by UUID instead of refusing them.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Fixes QubesOS/qubes-issues#10914

Written with AI assistance: AI models found the redirect case, wrote the patch, the tests and this text, and ran all tests, with nothing checked by hand.
