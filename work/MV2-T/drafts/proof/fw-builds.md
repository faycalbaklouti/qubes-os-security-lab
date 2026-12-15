## What was built

Each image was built on a build host with the project's own `Dockerfile`, using the same steps as `build-with.sh` (`podman build`, then `podman run --rm -i -v $PWD:/tmp/orb-build:Z`), from a `git archive` of the commit. Each build's hash was compared with the `qubes-firewall.sha256` committed at that commit.

| Image | Commit | sha256 of `dist/qubes-firewall.xen` | Matches the committed `qubes-firewall.sha256` |
|---|---|---|---|
| current main | `80bdb88499771ed74fbeae001f24b58643a2acbb` | `0c3a2aa731024a1c3c4000b2819cc31c182c55ef6192b40dca660e54a2c055c4` | yes |
| #243 head | `9a2b99edc16e6eb73f38539a0f5c1574d671e48d` | `f6105eb7035b26859347b0bc32d8b648574d66dfa64ad377c4137771565377a8` | yes |
| #244 head | `60482a73b4b182bbca73ad3e4e2f82dfae0b685e` | `25498b1b6413d7423514979889f296fc355f8abe7e7b2254fc374c8cfca87110` | yes |
| base of both PRs (= each PR reverted) | `1c582c82f6da3516e430b543b884df1d60598baa` | `a2be6be545412daf4af794e1ca6ac4f4a93d4eaf9e41f9429ed438e59762d350` | yes |
| main + #243 + #244, merged locally (only `qubes-firewall.sha256` conflicts; main's file kept) | `b9cb190b` (local test merge, not pushed) | `73b397616415024a4fb93b2b7ab1d5c612914acf3a0376795c655e0d045cf4cd` | not applicable |

Build logs: `build/logs/`, lock files: `build/kernels/*.opam.locked`.
