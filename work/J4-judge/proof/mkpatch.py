import pathlib
p = pathlib.Path('src/start-agent')
s = p.read_text()
old = '''    opts=""
    if [ -r "${key}.ssh-add-option" ]; then
        opts=$(cat -- "${key}.ssh-add-option")
    fi
'''
new = '''    # No "[ -r ]" test here: under SELinux this script runs as init_t, which
    # is denied access to files in ~/.ssh, while the commands it runs are not.
    opts=$(cat -- "${key}.ssh-add-option" 2>/dev/null || true)
'''
assert s.count(old) == 1
p.write_text(s.replace(old, new))
