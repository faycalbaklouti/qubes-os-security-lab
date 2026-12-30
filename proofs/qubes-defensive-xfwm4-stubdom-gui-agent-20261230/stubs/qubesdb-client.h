#ifndef STUB_QUBESDB_CLIENT_H
#define STUB_QUBESDB_CLIENT_H
typedef struct qdb_handle *qdb_handle_t;
qdb_handle_t qdb_open(char *vmname);
char *qdb_read(qdb_handle_t h, char *path, unsigned int *len);
void qdb_close(qdb_handle_t h);
#endif
