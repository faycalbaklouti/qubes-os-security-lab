Since the `read` function mutates the buffer it receives, it must
be of type `bytes` rather than `string` (since `string` is now
immutable in OCaml 4.06 and with -safe-string)

Note this is an API change requiring a major version bump.
