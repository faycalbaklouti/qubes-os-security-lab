#!/usr/bin/python3
p = "src/qubes-rpc-services/file-sender/file-sender.c"
s = open(p, newline="").read()
nl = "\r\n" if "\r\n" in s else "\n"
a = '        if (!wcscmp(findData.cFileName, L".") || !wcscmp(findData.cFileName, L".."))' + nl + '            continue;' + nl
assert s.count(a) == 1
b = (a + nl +
     '        // symlinks and junctions are not sent as links (see the TODO in ProcessSingleFile),' + nl +
     '        // and following them would send files from outside the selected directory' + nl +
     '        if ((findData.dwFileAttributes & FILE_ATTRIBUTE_REPARSE_POINT) && IsReparseTagNameSurrogate(findData.dwReserved0))' + nl +
     '        {' + nl +
     '            LogWarning("skipping link \'%s\' in \'%s\'", findData.cFileName, directoryPath);' + nl +
     '            continue;' + nl +
     '        }' + nl)
open(p, "w", newline="").write(s.replace(a, b))
