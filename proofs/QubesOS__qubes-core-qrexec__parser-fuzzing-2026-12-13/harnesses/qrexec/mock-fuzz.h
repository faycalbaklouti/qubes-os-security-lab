/*
 * qrexec-fuzz replacement for qubes-core-qrexec fuzz/mock-fuzz.h.
 * Included by libqrexec-utils.h when FUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION
 * is defined.  fuzz.h has already included the libc headers, so these macros
 * only rename uses in the qrexec sources, never libc's own declarations.
 */
#ifndef _MOCK_FUZZ_H
#define _MOCK_FUZZ_H

#include "fuzz.h"

#define libvchan_t fuzz_file_t

#define libvchan_write fuzz_libvchan_write
#define libvchan_send fuzz_libvchan_send
#define libvchan_read fuzz_libvchan_read
#define libvchan_recv fuzz_libvchan_recv
#define libvchan_wait fuzz_libvchan_wait
#define libvchan_close fuzz_libvchan_close
#define libvchan_fd_for_select fuzz_libvchan_fd_for_select
#define libvchan_is_open fuzz_libvchan_is_open
#define libvchan_data_ready fuzz_libvchan_data_ready
#define libvchan_buffer_space fuzz_libvchan_buffer_space
#define libvchan_client_init fuzz_libvchan_client_init
#define libvchan_client_init_async fuzz_libvchan_client_init_async
#define libvchan_client_init_async_finish fuzz_libvchan_client_init_async_finish

#define read fuzz_read
#define write fuzz_write
#define fork() fuzz_fork()
#define main fuzz_main
#define exit fuzz_exit
#define _exit fuzz_exit
#define close fuzz_close
#define ppoll fuzz_ppoll
#define waitpid fuzz_waitpid
#define shutdown fuzz_shutdown
#define socket fuzz_socket
#define connect fuzz_connect
#define send fuzz_send
#define atexit fuzz_atexit
#define syscall fuzz_syscall
#define fcntl fuzz_fcntl
#define pipe fuzz_pipe

#endif
