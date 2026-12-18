"""Runs on the lab host: work_sync.py sends this file over ssh as `python3 -c`, with its input as JSON on stdin. It
mirrors the text files the lanes wrote into the staging copy and, run again under the tracker lock with "frozen" in its
input, gives the copies of the export that work/ already holds the current scrub rules in place."""
import bisect, json, os, re, stat, sys
args = json.load(sys.stdin)
ROOT = '/srv/qubes-lab/runs/completion-20261212'
DEST, PUBLISHED = args['dest'], args['published']
# ops_sync.py stages the export in OPS_STAGE; a folder named like it, or one holding the export's manifest, is a copy.
OPS_STAGE, STAGE_MARK = args['ops_stage'], args['stage_mark']
TEXT = {'.md', '.txt', '.log', '.json', '.jsonl', '.patch', '.diff', '.cast', '.csv', '.tsv', '.yaml', '.yml', '.sh',
        '.py', '.conf', '.nft', '.out', '.err', '.sls', '.toml', '.spec', '.cfg', '.ini', '.html', '.xml', ''}
PRUNE = {'.git', 'node_modules', '__pycache__', '.venv', 'venv', '.cache', 'cache', 'rpmbuild', 'chroot', 'inputs',
         'secrets', 'secret', 'keys', 'credentials', 'creds'}
# A directory holding one of these is an upstream or build tree, not something a lane wrote.
TREE_MARKS = {'.git', 'Makefile', 'Makefile.in', 'configure', 'configure.ac', 'meson.build', 'CMakeLists.txt',
              'Cargo.toml', 'setup.py', 'pyproject.toml', 'Kconfig', '.gitignore', '.github', 'debian', 'COPYING'}
CAP = 1_000_000
# The tracker's own secret_scan.py patterns, so the gate never sees a match.
PATTERNS = {
    "aws-access-key": r"(?:AKIA|ASIA)[0-9A-Z]{16}",
    "github-pat": r"(?:github_pat_|gh[pousr]_)[A-Za-z0-9_]{20,}",
    "private-key-pem": r"-----BEGIN (?:OPENSSH|RSA|EC|DSA|[A-Z0-9 ]+) PRIVATE KEY-----",
    "authorization-header": r"(?i)Authorization:\s*(?:Bearer|Basic)\s+[A-Za-z0-9_+./=-]{20,}",
    "aws-secret-key": r"(?i)aws_secret_access_key\s*[:=]\s*[\"']?[A-Za-z0-9/+]{35,}",
    "vm-machine-id": r"systemd\.machine_id=[0-9a-f]{32}",
    "aws-ec2-resource-id": r"\b(?:i|sg|vol|eni|snap)-0[0-9a-f]{8,17}\b",
    "aws-vpc-subnet-id": r"\b(?:vpc|subnet)-[0-9a-f]{8,17}\b",
    "aws-internal-hostname": r"\bip-172-(?:1[6-9]|2[0-9]|3[0-1])-[0-9-]+\b",
    "aws-ec2-public-dns": r"ec2-[0-9-]+\.[a-z0-9-]+\.compute\.amazonaws\.com",
}
PATTERNS = {k: re.compile(v) for k, v in PATTERNS.items()}
scrub = [(re.compile(p), r) for p, r in args['scrub']]
scrub.append((re.compile(r'(arn:aws[a-z-]*:[a-z0-9-]*:[a-z0-9-]*:)\d{12}'), r'\1<aws-account>'))
scrub.append((re.compile(r'("OwnerId"\s*:\s*")\d{12}'), r'\1<aws-account>'))
scrub.append((re.compile(r'(?i)(\b(?:password|passwd|passphrase|rootpw|luks\w*)"?\s*[=:]\s*"?)[^\s"\'`,;)]{4,}'), r'\1<redacted>'))
scrub.append((re.compile(r'(?i)(\brootpw\s+(?:--plaintext\s+)?)\S+'), r'\1<redacted>'))
scrub.append((re.compile(r'(?i)(echo\s+[\'"]?[\w.-]+:)[^\'"\s|]+(?=[\'"]?\s*\|\s*(?:sudo\s+)?chpasswd)'), r'\1<redacted>'))
# Our exact addresses go first, before another rule can rewrite part of one. They come over stdin with the
# secrets, never from a file here.
scrub.insert(0, (re.compile(args['own']), '<host-ip>'))
SECRET_NAME = re.compile(r'(?i)secret|token|passw|credential|key$|\.pem$|^id_|authorized_keys|known_hosts|\.pass$|shadow$')
secrets = [s for s in args['secrets'] if s]
# Who we wrote to by private mail, and the wording that says so: patterns from work_sync.py over stdin, never stored
# here. A file that names one of them within two lines of that wording stays out, and HIDE takes their names out of
# every path and error this script prints.
NAMES, HIDE, MAIL_WORDS = (re.compile(args[key]) for key in ('name_rx', 'name_mask', 'mail_words'))
keep, skipped, stages = set(), [], []
size = written = removed = 0


def unreadable(err):
    sys.exit(hide(f'cannot read {err.filename} ({err.strerror}); stopped so that no copy of the export is mirrored or lost'))


def is_stage(dp):
    """Whether dp holds a copy of the export. A marker that is there but can't be read stops the run."""
    if os.path.basename(dp) == os.path.basename(OPS_STAGE):
        return True
    try:
        with open(os.path.join(dp, 'ops', 'FILES.md'), encoding='utf-8', errors='replace') as fh:
            return fh.readline().rstrip('\n') == STAGE_MARK
    except (FileNotFoundError, NotADirectoryError):
        return False
    except OSError as err:
        unreadable(err)


def read_text(p):
    """The text of a regular UTF-8 file of at most CAP bytes without NUL bytes; None for any other file."""
    try:
        st = os.lstat(p)
        if not stat.S_ISREG(st.st_mode) or st.st_size > CAP:
            return None
        data = open(p, 'rb').read()
        return None if b'\0' in data else data.decode('utf-8')
    except (OSError, UnicodeDecodeError):
        return None


def clean(text):
    """text after every scrub rule in order, and the credential pattern or secret value it still holds, or None."""
    for rx, rep in scrub:
        text = rx.sub(rep, text)
    hit = next((name for name, rx in PATTERNS.items() if rx.search(text)), None)
    if hit is None and any(s in text for s in secrets):
        hit = 'exact secret value'
    return text, hit


def mail_name(name):
    """Whether a folder or file name says mail, in any case: no path through one is mirrored."""
    return 'mail' in name.lower()


def private_mail(text):
    """Whether a correspondent's name and wording about private mail are within two lines of each other, counting
    every line that a name or a phrase wrapped over several lines spans."""
    if not (NAMES.search(text) and MAIL_WORDS.search(text)):
        return False
    starts = [0] + [m.end() for m in re.finditer('\n', text)]

    def lines(m):
        return range(bisect.bisect_right(starts, m.start()) - 1, bisect.bisect_right(starts, m.end() - 1))
    near = {n + d for m in MAIL_WORDS.finditer(text) for n in lines(m) for d in range(-2, 3)}
    return any(n in near for m in NAMES.finditer(text) for n in lines(m))


def hide(text):
    """text with every correspondent's name in it replaced, for anything this script prints."""
    return HIDE.sub('<name>', text)


def frozen_root(rel):
    """work/<rel> if it is still a copy of the export after the fast-forward, else None. An entry that isn't a plain
    path inside work/, or one that passes through a symlink, stops the run."""
    parts = rel.split(os.sep)
    if os.path.isabs(rel) or any(part in ('', '.', '..') for part in parts):
        sys.exit(hide(f'refused the frozen copy {rel!r}: not a plain path inside work/'))
    root = PUBLISHED
    for part in parts:
        root = os.path.join(root, part)
        try:
            mode = os.lstat(root).st_mode
        except FileNotFoundError:  # the fast-forward took it away
            return None
        if stat.S_ISLNK(mode):
            sys.exit(hide(f'refused the frozen copy {rel!r}: {os.path.relpath(root, PUBLISHED)} is a symlink'))
        if not stat.S_ISDIR(mode):
            return None
    real = os.path.realpath(root)
    if real == pub or os.path.commonpath([real, pub]) != pub:
        sys.exit(hide(f'refused the frozen copy {rel!r}: it resolves outside work/'))
    return root if is_stage(root) else None


def overwrite(p, data):
    """Write data over p in place: never through a symlink, and only into a regular file that has no other link."""
    with open(os.open(p, os.O_WRONLY | os.O_NOFOLLOW), 'wb') as fh:
        st = os.fstat(fh.fileno())
        if not stat.S_ISREG(st.st_mode) or st.st_nlink != 1:
            sys.exit(hide(f'refused to write {os.path.relpath(p, PUBLISHED)}: not a regular file with a single link'))
        fh.truncate()
        fh.write(data)


if 'frozen' in args:
    # work_sync.py runs this under the tracker lock, after the fast-forward and the rsync, on the copies of the export
    # that work/ already holds: their text gets today's rules in place, and what the mirror leaves out as mail goes.
    # Nothing is read from ROOT or added, and nothing outside those copies is touched. Python sources are never
    # rewritten, as newer rules could change an older copy's rule definitions or test data.
    pub = os.path.realpath(PUBLISHED)
    for entry in args['frozen']:
        root = frozen_root(entry)
        if root is None:
            continue
        for dp, dns, fns in os.walk(root, onerror=unreadable):
            for f in fns:
                p = os.path.join(dp, f)
                rel = os.path.relpath(p, PUBLISHED)
                if any(mail_name(part) for part in rel.split(os.sep)):
                    os.unlink(p)
                    continue
                text = read_text(p)
                if text is not None and private_mail(text):
                    os.unlink(p)
                    skipped.append([hide(rel), 'private mail'])
                    continue
                if text is None or f.lower().endswith('.py'):
                    continue
                new, hit = clean(text)
                if hit:
                    skipped.append([hide(rel), hit])
                elif new != text:
                    overwrite(p, new.encode())
    print(json.dumps({'skipped': skipped}))
    sys.exit()

for dp, dns, fns in os.walk(ROOT):
    top = os.path.relpath(dp, ROOT).split(os.sep)[0]
    if TREE_MARKS & (set(dns) | set(fns)) or top.startswith('INFRA'):
        dns[:] = []
        continue
    if dp != ROOT and is_stage(dp):
        stages.append(os.path.relpath(dp, ROOT))
        dns[:] = []
        continue
    dns[:] = [d for d in dns if d not in PRUNE and not d.startswith(('work-', '.')) and not mail_name(d)]
    for f in fns:
        if f.startswith('.') or SECRET_NAME.search(f) or mail_name(f):
            continue
        p = os.path.join(dp, f)
        if os.path.splitext(f)[1].lower() not in TEXT:
            continue
        text = read_text(p)
        if text is None:
            continue
        rel = os.path.relpath(p, ROOT)
        if private_mail(text):
            skipped.append([hide(rel), 'private mail'])
            continue
        text, hit = clean(text)
        if hit:
            skipped.append([hide(rel), hit])
            continue
        out = text.encode()
        keep.add(rel)
        size += len(out)
        if args['dry']:
            continue
        dest = os.path.join(DEST, rel)
        try:
            same = open(dest, 'rb').read() == out
        except OSError:  # not in the staging copy yet
            same = False
        if same:
            continue
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        with open(dest, 'wb') as fh:
            fh.write(out)
        written += 1
# Copies of the export that work/ already holds, found there whatever ROOT holds now: work_sync.py keeps them.
published = []
if os.path.isdir(PUBLISHED):
    for dp, dns, fns in os.walk(PUBLISHED, onerror=unreadable):
        if dp != PUBLISHED and is_stage(dp):
            published.append(os.path.relpath(dp, PUBLISHED))
            dns[:] = []
if not args['dry']:
    for dp, dns, fns in os.walk(DEST):
        for f in fns:
            rel = os.path.relpath(os.path.join(dp, f), DEST)
            if rel != 'README.md' and rel not in keep:
                os.unlink(os.path.join(dp, f))
                removed += 1
    with open(os.path.join(DEST, 'README.md'), 'w') as fh:
        fh.write(args['readme'])
print(json.dumps({'files': len(keep), 'bytes': size, 'written': written, 'removed': removed,
                  'skipped': skipped[:100], 'skipped_count': len(skipped), 'stages': stages,
                  'published_stages': published}))
