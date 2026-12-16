<!-- source: https://github.com/robur-coop/qubes-miragevpn/issues/13 -->
# No release on GitHub

There seems to be artifacts published on each action, e.g. this latest one: [https://github.com/robur-coop/qubes-miragevpn/actions/runs/10033371815](https://github.com/robur-coop/qubes-miragevpn/actions/runs/10033371815)
We should maybe publish them as releases. Maybe [@dinosaure](https://github.com/dinosaure) has an opinion on this. In either case we should probably make it more clear in the handbook where to find the binary releases from GitHub.

About what sha256 checksum to check against is a good question. The builds on builds.robur.coop use the latest system packages and opam (OCaml package manager) packages. Furthermore, we are building of different platforms: FreeBSD 14 and now debian 11 and debian 12 too. It is expected that different platforms will not reproduce the same binary. Updates in dependencies or system packages can also break reproducibility. However, enough information should be recorded that you should be able to reproduce the build (using orb). I was hoping the debian 12 build would reproduce the GitHub action / docker build, but unfortunately not.

The docker build (see the [Dockerfile](https://github.com/robur-coop/qubes-miragevpn/blob/main/Dockerfile)) pins the debian repository to a fixed snapshot. It also uses a fixed snapshot of the opam repository (the OCaml packages). Thus the builds are more stable and should consistently reproduce the same build.

So most likely you are interested in the GitHub build as it is most reproducible. On the other hand the builds.robur.coop builds will have the latest versions of dependencies including the latest fixes (and latest bugs).
