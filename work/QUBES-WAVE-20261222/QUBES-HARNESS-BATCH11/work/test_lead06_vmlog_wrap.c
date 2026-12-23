#include <stdio.h>
#include <stdarg.h>
#include <syslog.h>
#include <stdlib.h>
#include <string.h>
#include <qubesdb-client.h>
qdb_handle_t qdb_open(char *vmname) { (void)vmname; return (qdb_handle_t)1; }
void qdb_close(qdb_handle_t h) { (void)h; }
char *qdb_read(qdb_handle_t h, char *path, unsigned int *len) {
    (void)h; (void)path; if (len) *len = 0; return NULL;
}
void __wrap_openlog(const char *ident, int option, int facility) {
    fprintf(stderr, "WRAP_OPENLOG ident=\"%s\" option=0x%x (LOG_PID=%d LOG_CONS=%d) facility=%d\n",
            ident ? ident : "(null)", option, (option & LOG_PID) != 0, (option & LOG_CONS) != 0, facility);
}
void __wrap_syslog(int priority, const char *format, ...) {
    char buf[1024];
    va_list ap;
    va_start(ap, format);
    vsnprintf(buf, sizeof(buf), format, ap);
    va_end(ap);
    fprintf(stderr, "WRAP_SYSLOG prio=%d (IS_LOG_EMERG=%d IS_LOG_ALERT=%d) msg=\"%s\"\n",
            priority, priority == LOG_EMERG, priority == LOG_ALERT, buf);
}
void __wrap_closelog(void) { fprintf(stderr, "WRAP_CLOSELOG\n"); }
