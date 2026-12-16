#!/usr/bin/env python3
# wextract.py <installer.exe> <outdir>: dump RT_RCDATA resources and the appended OVA of an official WhonixInstaller
import sys, os, pefile
exe, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
pe = pefile.PE(exe, fast_load=True)
pe.parse_data_directories(directories=[pefile.DIRECTORY_ENTRY['IMAGE_DIRECTORY_ENTRY_RESOURCE']])
data = open(exe, 'rb')
for t in pe.DIRECTORY_ENTRY_RESOURCE.entries:
    if t.id != 10:
        continue
    for e in t.directory.entries:
        name = str(e.name) if e.name else str(e.id)
        for l in e.directory.entries:
            rva, size = l.data.struct.OffsetToData, l.data.struct.Size
            off = pe.get_offset_from_rva(rva)
            data.seek(off)
            with open(os.path.join(out, name), 'wb') as f:
                left = size
                while left:
                    b = data.read(min(left, 1 << 22)); f.write(b); left -= len(b)
            print(name, size)
end = max(s.PointerToRawData + s.SizeOfRawData for s in pe.sections)
total = os.path.getsize(exe)
print("pe end", end, "file", total, "overlay", total - end)
data.seek(end)
with open(os.path.join(out, 'overlay.ova'), 'wb') as f:
    while True:
        b = data.read(1 << 22)
        if not b: break
        f.write(b)
