import stat, sys, zipfile, collections
for path in sys.argv[1:]:
    with zipfile.ZipFile(path) as z:
        infos = z.infolist()
        kinds = collections.Counter()
        tops = collections.Counter()
        print(path, 'entries:', len(infos))
        for zi in infos:
            mode = zi.external_attr >> 16
            kind = ('link' if stat.S_ISLNK(mode) else 'dir' if zi.is_dir() else 'file' if stat.S_ISREG(mode) or mode == 0 else 'other:%o' % mode)
            kinds[(kind, zi.create_system)] += 1
            tops[zi.filename.split('/')[0]] += 1
            if kind == 'link':
                print('  LINK %s -> %r (mode %o)' % (zi.filename, z.read(zi), mode))
            elif kind.startswith('other'):
                print('  OTHER', zi.filename, kind)
        print('  kinds (kind, create_system):', dict(kinds))
        print('  top-level names:', dict(tops))
        modes = collections.Counter(oct((zi.external_attr >> 16) & 0o7777) for zi in infos if not stat.S_ISLNK(zi.external_attr >> 16))
        print('  modes:', dict(modes))
