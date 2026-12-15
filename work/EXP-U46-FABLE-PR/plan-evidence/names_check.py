import os, stat, sys, zipfile
for path in sys.argv[1:]:
    with zipfile.ZipFile(path) as z:
        odd = [i.filename for i in z.infolist() if not i.filename.startswith('repo/') or os.path.normpath(i.filename) != i.filename.rstrip('/')]
        links = [(i.filename, i.file_size) for i in z.infolist() if stat.S_ISLNK(i.external_attr >> 16)]
        print(os.path.basename(path), 'members:', len(z.infolist()), 'names not of the form repo/<clean path>:', odd, 'link entries (name, size):', links)
