#!/usr/bin/env python3
"""Upload screenshots or videos as GitHub attachments and print Markdown to embed.

Usage: gh_attach.py FILE [FILE ...]      (FILE may be local or "aws:/abs/path")

Files go to the tracker repository (we have push access there).  The returned
https://github.com/user-attachments/assets/<uuid> URL also renders in upstream
issues, PRs and comments (checked 12 Dec 2026 with the Markdown API in the
contexts of QubesOS/qubes-issues, Whonix/kloak, mirage/qubes-mirage-firewall,
v4l2loopback/v4l2loopback).

Formats (open, royalty-free first):
  video: WebM with VP9 (Chrome, Edge, Firefox, Safari 16+, iOS 17.4+), e.g.
      ffmpeg -framerate 2 -i frames/%05d.png -c:v libvpx-vp9 -crf 32 -b:v 0 \
             -row-mt 1 -pix_fmt yuv420p -an -cues_to_front 1 out.webm
      Not AV1 (Apple devices need a hardware decoder).  H.264 MP4 is accepted
      only as a fallback.
  still: PNG (lossless WebP when large).
  No animated images (GIF, animated WebP, APNG): a real video can be paused
  and seeked, which is better for review, so those are refused.

How GitHub renders them:
  video: a player with controls, ONLY when the bare URL is alone in its own
      paragraph.  `![](url)` gives a broken image, a URL inside a sentence is a
      plain link, <video> tags are stripped, and repository (raw/LFS) video
      links never play inline.  The player shows the file name as its title,
      so name files descriptively.
  image: `![alt](url)`; a bare image URL is only a link.

Limits: 10 MB per video (free-plan, user-owned repository), 10 MB per image.
Every upload is appended to attachments.log (time, name, bytes, sha256, url).
"""
import hashlib
import json
import os
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

TRACKER_REPO_ID = 1477071836  # faycalbaklouti/qubes-os-security-lab
TYPES = {'.mp4': 'video/mp4', '.webm': 'video/webm', '.mov': 'video/quicktime',
         '.png': 'image/png', '.webp': 'image/webp', '.jpg': 'image/jpeg', '.jpeg': 'image/jpeg'}
LIMIT = 10 * 1024 * 1024
HERE = os.path.dirname(os.path.abspath(__file__))
LOG = os.path.join(HERE, 'attachments.log')
AWS = ['ssh', '-o', 'BatchMode=yes', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws']


def die(msg):
    sys.exit(f'gh_attach: {msg}')


def read(path):
    if path.startswith('aws:'):
        p = subprocess.run(AWS + ['cat', '--', path[4:]], capture_output=True, timeout=300)
        if p.returncode:
            die(f'cannot read {path}: {p.stderr.decode(errors="replace").strip()}')
        return p.stdout
    with open(path, 'rb') as f:
        return f.read()


def probe(data):
    if not shutil.which('ffprobe'):
        return {}
    p = subprocess.run(['ffprobe', '-v', 'error', '-select_streams', 'v:0', '-show_entries',
                        'stream=codec_name,pix_fmt,width,height', '-of', 'json', '-'],
                       input=data, capture_output=True, timeout=120)
    try:
        return json.loads(p.stdout)['streams'][0]
    except (ValueError, KeyError, IndexError):
        return {}


def video_checks(data, name, ext):
    """Warn about files that may not play everywhere or start slowly."""
    s = probe(data)
    codec, pix = s.get('codec_name'), s.get('pix_fmt')
    if ext == '.webm':
        if codec == 'av1':
            print(f'warning: {name}: AV1 does not play on Apple devices without a hardware decoder; use VP9',
                  file=sys.stderr)
        elif codec and codec not in ('vp9', 'vp8'):
            print(f'warning: {name}: codec {codec}; use VP9', file=sys.stderr)
    else:
        print(f'note: {name}: prefer WebM/VP9 (open codec); MP4/H.264 is only a fallback', file=sys.stderr)
        off, order = 0, []
        while off + 8 <= len(data) and len(order) < 64:
            size = int.from_bytes(data[off:off + 4], 'big')
            if size == 1 and off + 16 <= len(data):
                size = int.from_bytes(data[off + 8:off + 16], 'big')
            order.append(data[off + 4:off + 8].decode('latin-1'))
            if size < 8:
                break
            off += size
        if 'moov' in order and 'mdat' in order and order.index('moov') > order.index('mdat'):
            print(f'warning: {name}: moov after mdat; re-mux with -movflags +faststart', file=sys.stderr)
        if codec and codec != 'h264':
            print(f'warning: {name}: codec {codec}; an MP4 fallback should be H.264', file=sys.stderr)
    if pix and pix != 'yuv420p':
        print(f'warning: {name}: pixel format {pix}; use -pix_fmt yuv420p', file=sys.stderr)


def upload(data, name, ctype, token):
    url = ('https://uploads.github.com/user-attachments/assets?'
           + urllib.parse.urlencode({'name': name, 'content_type': ctype, 'repository_id': TRACKER_REPO_ID}))
    req = urllib.request.Request(url, data=data, method='POST', headers={
        'Authorization': f'Bearer {token}', 'Accept': 'application/json', 'Content-Type': ctype})
    try:
        with urllib.request.urlopen(req, timeout=300) as r:
            return json.loads(r.read())['url']
    except urllib.error.HTTPError as e:
        die(f'upload of {name} failed: HTTP {e.code} {e.read().decode(errors="replace")[:300]}')


def main():
    if len(sys.argv) < 2:
        die(__doc__.split('\n\n')[0])
    token = open('/home/user/ghub').read().strip()
    for path in sys.argv[1:]:
        name = os.path.basename(path.split(':', 1)[1] if path.startswith('aws:') else path)
        ext = os.path.splitext(name)[1].lower()
        if ext == '.gif':
            die(f'{name}: no GIF; use a WebM/VP9 video')
        ctype = TYPES.get(ext) or die(f'{name}: unsupported type {ext}')
        data = read(path)
        head = data[:65536]
        if (ext == '.webp' and b'ANIM' in head) or (ext == '.png' and -1 < head.find(b'acTL') < head.find(b'IDAT')):
            die(f'{name}: animated image; use a WebM/VP9 video, which reviewers can pause and seek')
        if len(data) > LIMIT:
            die(f'{name}: {len(data)} bytes is over the 10 MB limit; lower fps/CRF or trim it')
        if ctype.startswith('video/'):
            video_checks(data, name, ext)
        link = upload(data, name, ctype, token)
        sha = hashlib.sha256(data).hexdigest()
        with open(LOG, 'a') as f:
            f.write(f'{time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())}\t{name}\t{len(data)}\t{sha}\t{link}\n')
        if ctype.startswith('video/'):
            print(f'{name}: put this URL alone in its own paragraph (blank line before and after):\n\n{link}\n')
        else:
            print(f'{name}:\n\n![{os.path.splitext(name)[0]}]({link})\n')


if __name__ == '__main__':
    main()
