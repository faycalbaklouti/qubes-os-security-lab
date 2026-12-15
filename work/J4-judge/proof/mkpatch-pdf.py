import pathlib
def sub(path, old, new):
    p = pathlib.Path(path); s = p.read_text(); assert s.count(old) == 1, path; p.write_text(s.replace(old, new))
sub('rpm_spec/qpdf-converter.spec.in', 'Requires:\tpoppler-utils GraphicsMagick\n', 'Requires:\tpoppler-utils GraphicsMagick\nRequires:\tqpdf\n')
sub('debian/control', ' graphicsmagick,\n', ' graphicsmagick,\n qpdf,\n')
sub('archlinux/PKGBUILD.in', '    poppler\n', '    poppler\n    qpdf\n')
