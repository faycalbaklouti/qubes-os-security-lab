/*
 * qrexec-fuzz replacement for qubes-core-qrexec fuzz/fuzz.h (same include guard,
 * superset of the upstream declarations).  Pulls in every system header the
 * mocks rename BEFORE mock-fuzz.h defines its macros, so libc declarations
 * keep their real names.
 */
#ifndef _FUZZ_H
#define _FUZZ_H

#include <stdint.h>
#include <stddef.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <signal.h>
#include <poll.h>
#include <time.h>
#include <fcntl.h>
#include <unistd.h>
#include <setjmp.h>
#include <sys/types.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <sys/wait.h>
#include <sys/stat.h>
#include <sys/syscall.h>

struct fuzz_file {
    bool allocated;

    const void *input_data;
    size_t input_size;

    int fd;
    bool open_read, open_write;
};

typedef struct fuzz_file fuzz_file_t;

fuzz_file_t *fuzz_file_create(int fd, const void *input_data, size_t input_size);
void fuzz_file_destroy(fuzz_file_t *file);

int fuzz_libvchan_write(fuzz_file_t *file, const void *data, size_t size);
int fuzz_libvchan_send(fuzz_file_t *file, const void *data, size_t size);
int fuzz_libvchan_read(fuzz_file_t *file, void *data, size_t size);
int fuzz_libvchan_recv(fuzz_file_t *file, void *data, size_t size);
int fuzz_libvchan_wait(fuzz_file_t *file);
void fuzz_libvchan_close(fuzz_file_t *file);
int fuzz_libvchan_fd_for_select(fuzz_file_t *file);
int fuzz_libvchan_is_open(fuzz_file_t *file);
int fuzz_libvchan_data_ready(fuzz_file_t *file);
int fuzz_libvchan_buffer_space(fuzz_file_t *file);
fuzz_file_t *fuzz_libvchan_client_init(int domain, int port);
fuzz_file_t *fuzz_libvchan_client_init_async(int domain, int port, int *fd);
int fuzz_libvchan_client_init_async_finish(fuzz_file_t *file, bool blocking);

ssize_t fuzz_read(int fd, void *buf, size_t count);
ssize_t fuzz_write(int fd, const void *buf, size_t count);
void _Noreturn fuzz_exit(int status);
int fuzz_fork(void);
int fuzz_close(int fd);
int fuzz_ppoll(struct pollfd *fds, nfds_t nfds, const struct timespec *tmo,
               const sigset_t *sigmask);
pid_t fuzz_waitpid(pid_t pid, int *status, int options);
int fuzz_shutdown(int fd, int how);
int fuzz_socket(int domain, int type, int protocol);
int fuzz_connect(int fd, const void *addr, socklen_t len);
ssize_t fuzz_send(int fd, const void *buf, size_t len, int flags);
int fuzz_atexit(void (*fn)(void));
long fuzz_syscall(long nr, ...);
int fuzz_fcntl(int fd, int cmd, ...);
int fuzz_pipe(int fds[2]);

extern fuzz_file_t *vchan;
extern int protocol_version;
void handle_message_from_agent(void);

/* ---- qrexec-fuzz mock control (u21fuzz.c) ---- */
void u21_dec_init(const uint8_t *p, size_t n);
size_t u21_dec_left(void);
uint8_t u21_dec_u8(uint8_t dflt);
uint16_t u21_dec_u16(uint16_t dflt);
uint32_t u21_dec_u32(uint32_t dflt);

void u21_lfd_reset(void);
void u21_lfd_add(int fd, bool is_socket, const uint8_t *data, size_t len);
void _Noreturn u21_fail(const char *msg);

extern jmp_buf u21_exit_jmp;
extern bool u21_exit_armed;
extern int u21_exit_status;
extern int u21_vchan_mode;          /* 0: upstream semantics, 1: scheduled peer */
extern bool u21_vchan_open;
extern volatile sig_atomic_t *u21_sigchld, *u21_sigusr1;
extern pid_t u21_local_pid;
extern bool u21_local_alive;
extern int u21_fork_result;
extern int u21_socket_mode;         /* 0: socket() fails, 1: policy daemon */
extern const char *u21_policy_response;
extern char u21_req_buf[1 << 17];
extern size_t u21_req_len;
extern void (*u21_policy_req_hook)(void);
extern unsigned long u21_poll_calls;
extern bool u21_is_service;
extern unsigned long u21_k1_hits;
extern bool u21_close_hits_fuzz_files;
void u21_policy_close(void);
void u21_free_all_tracked(void);

#define U21_POLICY_FD 9

#endif
