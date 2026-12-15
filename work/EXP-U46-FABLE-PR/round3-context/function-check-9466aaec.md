# Function-level check of commit 39210fbc (tree 9466aaec): harness/unpack_check.py, 59 archives, run as an unprivileged user
# stderr: 59 archives, 0 not as expected with the patched code

| archive | main 75ca7bdb | patched | as expected |
|---|---|---|---|
| real archive qubes-app-linux-usb-proxy-18913734141.zip | published (62 entries) | published (61 entries) (0 differences from main) | yes |
| real archive qubes-continuous-integration-18933142895.zip | published (144 entries) | published (143 entries) (0 differences from main) | yes |
| real archive qubes-core-admin-18945262303.zip | published (12 entries) | published (11 entries) (0 differences from main) | yes |
| real archive qubes-core-qrexec-18935130851.zip | published (106 entries) | published (105 entries) (0 differences from main) | yes |
| real archive qubes-gui-agent-linux-18855561589.zip | published (122 entries) | published (121 entries) (0 differences from main) | yes |
| real archive qubes-linux-kernel-18907677430.zip | published (14 entries) | published (13 entries) (0 differences from main) | yes |
| benign: Arch repo-add links, entry without mode, nested zip | published (14 entries) | published (13 entries) (1 differences from main) | yes |
| benign, service umask 077 | published (14 entries) | published (13 entries) (6 differences from main) | yes |
| benign with an executable file (stored mode 0755) | published (3 entries) | published (2 entries) (1 differences from main) | yes |
| link to a file in the same directory, two levels down | published (5 entries) | published (4 entries) (0 differences from main) | yes |
| entries outside repo/ next to a good repo/ | published (4 entries) | published (1 entries) (2 differences from main) | yes |
| names ../x, /abs/x, repo/../repo/x, C:/x and a backslash name | error: unzip exit status 1; build dir left: dir, 10 entries | published (3 entries) (12 differences from main) | yes |
| fifo entry | published (3 entries) | published (2 entries) (0 differences from main) | yes |
| only an empty repo/ directory | published (1 entries) | published (0 entries) (0 differences from main) | yes |
| top-level repo -> outside directory (absolute) | published (2 entries); OUTSIDE FILES MOVED; links: repo -> /tmp/unpack-check-o4r17vr2/outside/db | error: ValueError: unexpected symlink in repo artifact: 'repo' -> '/outside/db' | yes |
| top-level repo -> outside directory (relative) | published (2 entries); OUTSIDE FILES MOVED; links: repo -> ../../outside/db | error: ValueError: unexpected symlink in repo artifact: 'repo' -> '../../outside/db' | yes |
| top-level repo -> file next to it | error: NotADirectoryError: [Errno 20] Not a directory: '/target-main/202612141200-devel/repo'; build dir left: dir, 2 entries | error: ValueError: unexpected symlink in repo artifact: 'repo' -> 'x' | yes |
| link -> outside file (absolute) | published (3 entries); links: leak -> /tmp/unpack-check-o4r17vr2/outside/secret.txt | error: ValueError: unexpected symlink in repo artifact: 'repo/leak' -> '/outside/secret.txt' | yes |
| link -> outside file (relative) | published (3 entries); links: leak -> ../../../outside/secret.txt | error: ValueError: unexpected symlink in repo artifact: 'repo/leak' -> '../../../outside/secret.txt' | yes |
| link below a directory stored with mode 0311 | published (4 entries); links: x/leak -> /tmp/unpack-check-o4r17vr2/outside/secret.txt | error: ValueError: unexpected symlink in repo artifact: 'repo/x/leak' -> '/outside/secret.txt' | yes |
| link below a directory stored with mode 0444 | error: PermissionError: [Errno 13] Permission denied: '/target-main/202612141200-devel/repo/x' -> '/target-main/20; build dir left: dir, 4 entries; links: repo/x/leak -> /tmp/unpack-check-o4r17vr2/outside/secret.txt | error: ValueError: unexpected symlink in repo artifact: 'repo/x/leak' -> '/outside/secret.txt' | yes |
| link inside before the move, outside after (repo/a/l -> ../../repo/key.pub) | published (4 entries); links: a/l -> ../../repo/key.pub | error: ValueError: unexpected symlink in repo artifact: 'repo/a/l' -> '../../repo/key.pub' | yes |
| link to a file in the parent directory (../key.pub) | published (5 entries); links: vm/up -> ../key.pub | error: ValueError: unexpected symlink in repo artifact: 'repo/vm/up' -> '../key.pub' | yes |
| link with ./ in the target (./key.pub) | published (3 entries); links: dot -> ./key.pub | error: ValueError: unexpected symlink in repo artifact: 'repo/dot' -> './key.pub' | yes |
| link to a directory in the same directory | published (4 entries); links: sub -> host | error: ValueError: unexpected symlink in repo artifact: 'repo/sub' -> 'host' | yes |
| link chain, link first (a -> b, b -> key.pub) | published (4 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/a' -> 'b' | yes |
| link chain, target first (b -> key.pub, a -> b) | published (4 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/a' -> 'b' | yes |
| file, then a link with the same name | error: unzip exit status 1; build dir left: dir, 3 entries | error: FileExistsError: [Errno 17] File exists: 'key.pub' -> '/target-patched/tmppgwvymed/repo/k' | yes |
| link, then a file with the same name | error: unzip exit status 1; build dir left: dir, 3 entries | error: FileExistsError: [Errno 17] File exists: 'key.pub' -> '/target-patched/tmpuxwq3rws/repo/k' | yes |
| two links with the same name | error: unzip exit status 1; build dir left: dir, 4 entries | error: FileExistsError: [Errno 17] File exists: 'other' -> '/target-patched/tmp4p32nkx_/repo/k' | yes |
| link name ../../evil (a file key.pub is next to where it would go) | published (3 entries) | error: ValueError: unexpected symlink in repo artifact: '../../evil' -> 'key.pub' | yes |
| link name /abs/evil | error: unzip exit status 1; build dir left: dir, 5 entries | error: ValueError: unexpected symlink in repo artifact: '/abs/evil' -> 'key.pub' | yes |
| link name repo/../x | published (3 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/../x' -> 'key.pub' | yes |
| link name repo/./y | published (3 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/./y' -> 'key.pub' | yes |
| link name repo//z | published (3 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo//z' -> 'key.pub' | yes |
| link outside repo/ to a file next to it (other/l -> f) | published (5 entries) | error: ValueError: unexpected symlink in repo artifact: 'other/l' -> 'f' | yes |
| link to itself | published (3 entries); links: a -> a | error: ValueError: unexpected symlink in repo artifact: 'repo/a' -> 'a' | yes |
| link loop a -> b, b -> a | published (4 entries); links: a -> b, b -> a | error: ValueError: unexpected symlink in repo artifact: 'repo/a' -> 'b' | yes |
| link to a missing file | published (3 entries); links: a -> nothing | error: ValueError: unexpected symlink in repo artifact: 'repo/a' -> 'nothing' | yes |
| link target .. | published (3 entries); links: p -> .. | error: ValueError: unexpected symlink in repo artifact: 'repo/p' -> '..' | yes |
| link target . | published (3 entries); links: q -> . | error: ValueError: unexpected symlink in repo artifact: 'repo/q' -> '.' | yes |
| link with an empty target | published (3 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/r' -> '' | yes |
| link target of 300 bytes | published (3 entries); links: long -> aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa | error: ValueError: unexpected symlink in repo artifact: 'repo/long' -> 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa | yes |
| link target of 64 MiB | published (2 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/huge' -> 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa | yes |
| link target with a NUL byte | published (3 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/a' -> 'key.pub\x00x' | yes |
| link target that is not UTF-8 | published (3 entries); links: a -> \udcff\udcfe | error: UnicodeDecodeError: 'utf-8' codec can't decode byte 0xff in position 0: invalid start byte | yes |
| link target with a trailing slash (key.pub/) | published (3 entries); links: x -> key.pub/ | error: ValueError: unexpected symlink in repo artifact: 'repo/x' -> 'key.pub/' | yes |
| link name with a trailing slash | published (3 entries) | error: ValueError: unexpected symlink in repo artifact: 'repo/w/' -> 'key.pub' | yes |
| link, then a file below it | error: unzip exit status 2; build dir left: dir, 3 entries | error: FileExistsError: [Errno 17] File exists: 'key.pub' -> '/target-patched/tmp61ogw4yf/repo/l' | yes |
| unzip error after a link (leak -> outside file, then leak/x) | error: unzip exit status 2; build dir left: dir, 3 entries; links: leak -> /tmp/unpack-check-o4r17vr2/outside/secret.txt | error: ValueError: unexpected symlink in repo artifact: 'leak' -> '/outside/secret.txt' | yes |
| file and directory with the same name | error: unzip exit status 2; build dir left: dir, 2 entries | error: NotADirectoryError: [Errno 20] Not a directory: '/target-patched/tmpiyya6b9e/repo/k/f' | yes |
| no repo/ in the archive | error: FileNotFoundError: [Errno 2] No such file or directory: '/target-main/202612141200-devel/repo'; build dir left: dir, 2 entries | error: FileNotFoundError: [Errno 2] No such file or directory: '/target-patched/tmpkzka_32y/repo/' -> '/target-patch | yes |
| top-level repo -> another build (file with that name in the archive) | error: NotADirectoryError: [Errno 20] Not a directory: '/target-main/202612141200-devel/repo'; build dir left: dir, 2 entries | error: ValueError: unexpected symlink in repo artifact: 'repo' -> '202612131200-devel' | yes |
| corrupted member data | error: unzip exit status 2; build dir left: dir, 3 entries | error: BadZipFile: Bad CRC-32 for file 'repo/key.pub' | yes |
| member flagged as encrypted | error: unzip exit status 2; build dir left: dir, 2 entries | error: RuntimeError: File <ZipInfo filename='repo/enc' filemode='-rw-r--r--' file_size=2> is encrypted, passwor | yes |
| not a zip file | error: unzip exit status 9; build dir left: dir, 0 entries | error: BadZipFile: File is not a zip file | yes |
| build directory already exists and is not empty (same minute) | error: FileExistsError: [Errno 17] File exists: '/target-main/202612141200-devel'; build dir left: dir, 1 entries | error: OSError: [Errno 39] Directory not empty: '/target-patched/tmpjrg8debe/repo/' -> '/target-patched/20; build dir left: dir, 1 entries | yes |
| build directory already exists and is empty | error: FileExistsError: [Errno 17] File exists: '/target-main/202612141200-devel'; build dir left: dir, 0 entries | published (1 entries) (1 differences from main) | yes |
| repo is a regular file | error: NotADirectoryError: [Errno 20] Not a directory: '/target-main/202612141200-devel/repo'; build dir left: dir, 1 entries | error: NotADirectoryError: [Errno 20] Not a directory: '/target-patched/tmpc4fqnxcj/repo/' -> '/target-patched/202612 | yes |
