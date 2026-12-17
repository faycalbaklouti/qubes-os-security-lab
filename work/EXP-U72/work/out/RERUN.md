# Re-running EXP-U72

All scripts are in this lane directory (`lab/`, `fuzz/`, `live/`, `obs/`). Paths below are on the aws lab host.

## Obsoletes and same-name check (about 5 minutes)

    sudo podman run --rm --network=host -v /srv/e2e/EXP-U72:/w registry.fedoraproject.org/fedora:41 bash /w/obs/dump.sh

`obs/dump.sh` writes `obs/dump/*.obs` and `*.pkgs` for Fedora 41 `fedora`, `updates`, `updates-testing` and the Qubes
R4.3 host repositories, then `obs/match.py` matches them against `obs/work-dom0-rpmqa-perf2bm.txt` (the installed
list of a stock R4.3.2 dom0). `obs/control.sh` adds Fedora's `updates-archive` and the positive control,
`obs/tplobs.sh` the template repositories. Replace the installed list with `rpm -qa --qf
'%{name}|%{epochnum}|%{version}|%{release}|%{arch}|%{vendor}|%{rsaheader:pgpsig}\n'` from any other dom0 to check
that one.

## Fuzz campaign

    W=/srv/e2e/EXP-U72/fuzzwork            # cfg/ holds the fuzz crate, setup.sh, make_corpus.py, oracle.py
    sudo podman run -d --name exp-u72-fuzz --cpus 10 --network=host -e CARGO_BUILD_JOBS=8 -v $W:/fuzz \
        registry.fedoraproject.org/fedora:41 sleep infinity
    sudo podman exec exp-u72-fuzz bash /fuzz/cfg/setup.sh          # toolchain, key database, seeds, build, corpus
    sudo podman exec exp-u72-fuzz bash /fuzz/cfg/controls2.sh      # positive control
    sudo podman exec -d exp-u72-fuzz bash -c 'DURATION=10800 bash /fuzz/cfg/run_campaign.sh'
    sudo podman exec exp-u72-fuzz python3 /fuzz/cfg/oracle.py 5000  # after the run
    sudo podman exec exp-u72-fuzz python3 /fuzz/cfg/variants.py

## Private lab and live cases

1. `lab/inst-u72.sh` installs Qubes OS 4.3.2 from the signed ISO (`iso/`, download and check as in
   `NOTES.md`), `lab/boot-u72.sh` boots it, `lab/hvc.py wait|run|put` drives dom0 over the hvc1 console,
   `lab/ui.py` takes screenshots and sends keys over QMP.
2. Initial setup stalls at the template's first boot in this nested setup; boot once with
   `systemd.mask=initial-setup.service` and finish by hand as `NOTES.md` describes (`lab/labfix` steps).
3. Serve the test files: `cd $W/serve && python3 -m http.server --bind 127.0.0.1 18472` (the lab reaches it as
   10.0.2.2:18472 through QEMU's user network). `live/prep-serve.sh` and `live/checks.sh` rebuild that directory.
4. Copy `live/e2e-u72.sh` and `live/standin/` to `/root/exp-u72/` in dom0, then run as root, in this order:
   `e2e-u72.sh real`, `standin`, `hostile`, `template`, `restore`. Each phase logs to `/root/exp-u72/<phase>.log`.
