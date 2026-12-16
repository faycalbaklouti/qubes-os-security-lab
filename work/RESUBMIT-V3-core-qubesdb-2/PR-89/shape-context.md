# Shape round context

Final branch rv3-qdb-89, one commit on main ec6e829, tree 45e5eb1ecf3ff3a283d5b2a85af6dfe5893da33e.
The published PR head 26bc7ef (9 files, +581/-64) is replaced by this commit.

## Live run (bare-metal Qubes OS 4.3.2, throwaway Fedora 44 qube)

```
== setup 2026-12-16T07:28:29Z
dom0: qubes-db-dom0-4.3.3-1.fc41.x86_64 xen 4.19.6 ksm run=0

== base: qube packages from base/
qubes-db-4.3.4-1.fc44.base.x86_64
qubes-db-vm-4.3.4-1.fc44.base.x86_64
7be2a70f5f1b1ad6
active
-- normal use
qube reads dom0 write: hello-base
dom0 reads qube write: vm-base, empty value: ''
watch fired in qube: /rv3-w
after qube rm: qube 0 entries, dom0 0 entries
after restarting the qube's qubes-db (resync from dom0): /name=e2e-rv3q89 /rv3/dom0=again-base
-- value allocation fails in the qube's daemon
active
Failed to write /rv3/big
qubesdb-write exit=1
ActiveState=failed ExecMainCode=3 ExecMainStatus=11 
failmalloc: malloc(2999) returns NULL
Process 1612 (qubesdb-daemon) of user 0 dumped core.
qubes-db.service: Main process exited, code=dumped, status=11/SEGV
active
recovered: /name=e2e-rv3q89

== fix: qube packages from fix/
qubes-db-4.3.4-1.fc44.fix.x86_64
qubes-db-vm-4.3.4-1.fc44.fix.x86_64
cb253f0ee4f55cb5
active
-- normal use
qube reads dom0 write: hello-fix
dom0 reads qube write: vm-fix, empty value: ''
watch fired in qube: /rv3-w
after qube rm: qube 0 entries, dom0 0 entries
after restarting the qube's qubes-db (resync from dom0): /name=e2e-rv3q89 /rv3/dom0=again-fix
-- value allocation fails in the qube's daemon
active
qubesdb-write exit=1
Failed to write /rv3/big
ActiveState=failed ExecMainCode=1 ExecMainStatus=1 
failmalloc: malloc(2999) returns NULL
malloc(3) failed
qubes-db.service: Main process exited, code=exited, status=1/FAILURE
active
recovered: /name=e2e-rv3q89

== base-again: qube packages from base/
qubes-db-4.3.4-1.fc44.base.x86_64
qubes-db-vm-4.3.4-1.fc44.base.x86_64
7be2a70f5f1b1ad6
active
-- normal use
qube reads dom0 write: hello-base-again
dom0 reads qube write: vm-base-again, empty value: ''
watch fired in qube: /rv3-w
after qube rm: qube 0 entries, dom0 0 entries
after restarting the qube's qubes-db (resync from dom0): /name=e2e-rv3q89 /rv3/dom0=again-base-again
-- value allocation fails in the qube's daemon
active
Failed to write /rv3/big
qubesdb-write exit=1
ActiveState=failed ExecMainCode=3 ExecMainStatus=11 
failmalloc: malloc(2999) returns NULL
Process 3306 (qubesdb-daemon) of user 0 dumped core.
qubes-db.service: Main process exited, code=dumped, status=11/SEGV
active
recovered: /name=e2e-rv3q89

== cleanup
shutdown exit=0
removed exit=0
== done 2026-12-16T07:29:46Z
```

## Scratch check

```
== base: ec6e829 (gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0)
  normal write: stored value_len=10
normal write (10 bytes): exit status 0
  empty write: stored value_len=0
empty write (0 bytes): exit status 0
  injected: malloc(2999) returns NULL
write whose value allocation fails (2999 bytes): killed by signal 11 (Segmentation fault)

== fix: 683d2ee (gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0)
  normal write: stored value_len=10
normal write (10 bytes): exit status 0
  empty write: stored value_len=0
empty write (0 bytes): exit status 0
  injected: malloc(2999) returns NULL
malloc(3) failed
write whose value allocation fails (2999 bytes): exit status 1

== fix reverted: 6b663b4 (gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0)
  normal write: stored value_len=10
normal write (10 bytes): exit status 0
  empty write: stored value_len=0
empty write (0 bytes): exit status 0
  injected: malloc(2999) returns NULL
write whose value allocation fails (2999 bytes): killed by signal 11 (Segmentation fault)

== base: ec6e829 (Ubuntu clang version 18.1.3 (1ubuntu1))
  normal write: stored value_len=10
normal write (10 bytes): exit status 0
  empty write: stored value_len=0
empty write (0 bytes): exit status 0
  injected: malloc(2999) returns NULL
write whose value allocation fails (2999 bytes): killed by signal 11 (Segmentation fault)

== fix: 683d2ee (Ubuntu clang version 18.1.3 (1ubuntu1))
  normal write: stored value_len=10
normal write (10 bytes): exit status 0
  empty write: stored value_len=0
empty write (0 bytes): exit status 0
  injected: malloc(2999) returns NULL
malloc(3) failed
write whose value allocation fails (2999 bytes): exit status 1

== fix reverted: 6b663b4 (Ubuntu clang version 18.1.3 (1ubuntu1))
  normal write: stored value_len=10
normal write (10 bytes): exit status 0
  empty write: stored value_len=0
empty write (0 bytes): exit status 0
  injected: malloc(2999) returns NULL
write whose value allocation fails (2999 bytes): killed by signal 11 (Segmentation fault)

```

## qubesdb_write() after the patch

```c
int qubesdb_write(struct qubesdb *db, char *path, char *data, int data_len) {
    struct qubesdb_entry *db_entry;

    db_entry = qubesdb_insert(db, path);
    if (!db_entry) {
        return 0;
    }
    if (db_entry->value) {
        buffer_secure_zero(db_entry->value, db_entry->value_len);
        free(db_entry->value);
    }
    if (data_len) {
        db_entry->value = malloc(data_len);
    } else {
        db_entry->value = strdup("");
    }
    if (!db_entry->value) {
        fputs("malloc(3) failed\n", stderr);
        _exit(1);
    }
    memcpy(db_entry->value, data, data_len);
    db_entry->value_len = data_len;
    return 1;
}
```
