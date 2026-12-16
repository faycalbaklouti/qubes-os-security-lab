#!/usr/bin/env python3
"""Restore the lanes4 lane transcripts from the last backup that had a lanes4 part (15 Dec 17:30Z) to aws2, so judges can check
who wrote code a lane reused (lanes4 unreachable since 15 Dec ~19:59Z). Streams the archive; nothing is stored locally."""
import hashlib
import json
import re
import subprocess
import sys
import tarfile

ARCHIVE = '/srv/qubes-lab/backups/workstation/workstation-transcripts-2026-12-15T1730Z.tar.zst.gpg'
PASSFILE = '/tmp/opencode/completion-20261212/RESUME-PASSPHRASE.txt'
SSH = ['ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=15', '-o', 'ControlMaster=no', '-o', 'ControlPath=none']
MEMBER = re.compile(r'^(?:\./)?lanes4/srv/lanes/([A-Za-z0-9._-]+)/(out\.jsonl|lane\.conf)$')
MARKER = ('Restored on 16 Dec from the transcript backup of 15 Dec 17:30Z (the last one with a lanes4 part), because lanes4 has been '
          'unreachable since 15 Dec ~19:59Z. A read-only record for authorship checks; this lane never ran on aws2.\n')
MANIFEST = '/home/user/sec/ledger/lanes4-restore-manifest.json'


def main():
    on_aws2 = set(subprocess.run(SSH + ['aws2', 'ls /srv/lanes'], capture_output=True, text=True, timeout=60).stdout.split())
    src = subprocess.Popen(SSH + ['aws', f'cat {ARCHIVE}'], stdout=subprocess.PIPE)
    gpg = subprocess.Popen(['gpg', '--batch', '--quiet', '--pinentry-mode', 'loopback', '--passphrase-file', PASSFILE, '-d'],
                           stdin=src.stdout, stdout=subprocess.PIPE)
    zst = subprocess.Popen(['zstd', '-d', '-q', '-c'], stdin=gpg.stdout, stdout=subprocess.PIPE)
    src.stdout.close()
    gpg.stdout.close()
    manifest, seen = [], 0
    with tarfile.open(fileobj=zst.stdout, mode='r|', ignore_zeros=True) as tar:
        for member in tar:
            seen += 1
            m = MEMBER.match(member.name)
            if not m or not member.isfile():
                continue
            lane, name = m.groups()
            dest_dir = f'/srv/lanes/{lane}'
            dest = f'{dest_dir}/{name}' if lane not in on_aws2 else f'{dest_dir}/{name}.lanes4-backup'
            data = tar.extractfile(member)
            digest = hashlib.sha256()
            put = subprocess.Popen(SSH + ['aws2', f'mkdir -p {dest_dir} && cat > {dest}.part && mv {dest}.part {dest}'
                                          + (f' && printf %s {json.dumps(MARKER)} > {dest_dir}/RESTORED-FROM-BACKUP' if lane not in on_aws2 else '')],
                                   stdin=subprocess.PIPE)
            while chunk := data.read(1 << 20):
                digest.update(chunk)
                put.stdin.write(chunk)
            put.stdin.close()
            rc = put.wait()
            manifest.append({'lane': lane, 'file': name, 'size': member.size, 'sha256': digest.hexdigest(), 'dest': dest, 'rc': rc})
            if len(manifest) % 25 == 0:
                print(f'RESTORE-PROGRESS {len(manifest)} files, {seen} members read', flush=True)
    json.dump(manifest, open(MANIFEST, 'w'), indent=1)
    rcs = [src.wait(), gpg.wait(), zst.wait()]
    bad = [x for x in manifest if x['rc']]
    print(f'RESTORE-DONE {len(manifest)} files for {len({x["lane"] for x in manifest})} lanes, {sum(x["size"] for x in manifest) >> 20} MiB, '
          f'failed uploads {len(bad)}, stream rcs {rcs}, manifest {MANIFEST}', flush=True)
    return 1 if bad or any(rcs) else 0


if __name__ == '__main__':
    sys.exit(main())
