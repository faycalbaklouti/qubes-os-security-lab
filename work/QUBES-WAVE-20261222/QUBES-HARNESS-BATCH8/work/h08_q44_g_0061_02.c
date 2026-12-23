#define PY_SSIZE_T_CLEAN
#include <Python.h>
#include <errno.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <pthread.h>
#include <qubesdb.h>
#include <qubesdb-client.h>

extern PyMODINIT_FUNC PyInit_qubesdb(void);

struct fake_qdb_handle {
    int read_fd;
    int write_fd;
    char *vmname;
};

static int run_python_errno_check(int preset_errno, const char *label, const char *path_str) {
    PyObject *mod = PyImport_ImportModule("qubesdb");
    if (!mod) { PyErr_Print(); return 1; }
    PyObject *cls = PyObject_GetAttrString(mod, "QubesDB");
    PyObject *inst = PyObject_CallMethod(cls, "__new__", "O", cls);

    int sv[2];
    if (socketpair(AF_UNIX, SOCK_STREAM, 0, sv) != 0) return 1;
    struct fake_qdb_handle *qh = calloc(1, sizeof(*qh));
    qh->read_fd = sv[0];
    qh->write_fd = sv[0];
    qh->vmname = strdup("testvm");

    struct {
        PyObject_HEAD
        qdb_handle_t qdb;
    } *obj = (void *)inst;
    obj->qdb = (qdb_handle_t)qh;

    errno = preset_errno;
    PyObject *res = PyObject_CallMethod(inst, "read", "s", path_str);
    if (res != NULL) {
        PyObject *repr = PyObject_Repr(res);
        printf("READ [%s] len=%zu preset_errno=%d -> RETURNED %s (no exception!)\n",
               label, strlen(path_str), preset_errno, PyUnicode_AsUTF8(repr));
        Py_DECREF(repr);
        Py_DECREF(res);
    } else {
        PyObject *et = NULL, *ev = NULL, *etb = NULL;
        PyErr_Fetch(&et, &ev, &etb);
        PyErr_NormalizeException(&et, &ev, &etb);
        PyObject *tn = PyObject_GetAttrString(et, "__name__");
        PyObject *vr = PyObject_Repr(ev);
        printf("READ [%s] len=%zu preset_errno=%d -> RAISED %s: %s\n",
               label, strlen(path_str), preset_errno, PyUnicode_AsUTF8(tn), PyUnicode_AsUTF8(vr));
        Py_XDECREF(tn); Py_XDECREF(vr);
        Py_XDECREF(et); Py_XDECREF(ev); Py_XDECREF(etb);
    }

    errno = preset_errno;
    PyObject *lres = PyObject_CallMethod(inst, "list", "s", path_str);
    if (lres != NULL) {
        PyObject *repr = PyObject_Repr(lres);
        printf("LIST [%s] len=%zu preset_errno=%d -> RETURNED %s\n",
               label, strlen(path_str), preset_errno, PyUnicode_AsUTF8(repr));
        Py_DECREF(repr);
        Py_DECREF(lres);
    } else {
        PyObject *et = NULL, *ev = NULL, *etb = NULL;
        PyErr_Fetch(&et, &ev, &etb);
        PyErr_NormalizeException(&et, &ev, &etb);
        PyObject *tn = PyObject_GetAttrString(et, "__name__");
        PyObject *vr = PyObject_Repr(ev);
        printf("LIST [%s] len=%zu preset_errno=%d -> RAISED %s: %s\n",
               label, strlen(path_str), preset_errno, PyUnicode_AsUTF8(tn), PyUnicode_AsUTF8(vr));
        Py_XDECREF(tn); Py_XDECREF(vr);
        Py_XDECREF(et); Py_XDECREF(ev); Py_XDECREF(etb);
    }

    obj->qdb = NULL;
    close(sv[0]);
    close(sv[1]);
    free(qh->vmname);
    free(qh);
    Py_DECREF(inst);
    Py_DECREF(cls);
    Py_DECREF(mod);
    return 0;
}

int main(void) {
    if (PyImport_AppendInittab("qubesdb", PyInit_qubesdb) == -1) {
        fprintf(stderr, "AppendInittab failed\n");
        return 1;
    }
    Py_Initialize();

    const char *usb_overlong = "/qubes-usb-devices/1-123456789012345678901234567890123456/connected-to";
    printf("Testing real unmodified python/qubesdb.c + client/qdb-client.c (QDB_MAX_PATH=%d)\n", QDB_MAX_PATH);
    printf("usb_overlong=%s (len=%zu)\n", usb_overlong, strlen(usb_overlong));

    run_python_errno_check(0,      "stale_0",      usb_overlong);
    run_python_errno_check(ENOENT, "stale_ENOENT", usb_overlong);
    run_python_errno_check(EPIPE,  "stale_EPIPE",  usb_overlong);
    run_python_errno_check(EINTR,  "stale_EINTR",  usb_overlong);
    run_python_errno_check(EACCES, "stale_EACCES", usb_overlong);

    Py_Finalize();
    return 0;
}
