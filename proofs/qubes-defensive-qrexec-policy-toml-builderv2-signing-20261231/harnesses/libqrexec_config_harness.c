/*
 * Checks of the service config loader in libqrexec.
 *
 * Usage: libqrexec_config_harness DIRECTORY
 * DIRECTORY is a scratch directory for the config files.
 * Exit status 0: all checks passed, 1: some check failed.
 * Build against libqrexec built from the tree under test, preferably with
 * -fsanitize=address,undefined, and run it with ASAN_OPTIONS=detect_leaks=1
 * so that a leaked allocation fails the run as well.
 */
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <sys/wait.h>

#include "libqrexec-utils.h"
#include "private.h"

/* load_service_config() is deprecated, but still exported. */
#pragma GCC diagnostic ignored "-Wdeprecated-declarations"

static int failures;

#define CHECK(cond, ...) do {                       \
    if (cond) {                                     \
        printf("PASS: ");                           \
    } else {                                        \
        printf("FAIL: ");                           \
        failures++;                                 \
    }                                               \
    printf(__VA_ARGS__);                            \
    printf("\n");                                   \
} while (0)

static void write_file(const char *dir, const char *name, const char *text)
{
    char path[4096];
    snprintf(path, sizeof(path), "%s/%s", dir, name);
    FILE *f = fopen(path, "w");
    if (!f || fputs(text, f) == EOF || fclose(f) == EOF) {
        perror(path);
        exit(2);
    }
}

static int parse(const char *dir, const char *name, bool *wait, char **user)
{
    char path[4096];
    bool send_desc = true, eof_service = false, eof_client = false;
    snprintf(path, sizeof(path), "%s/%s", dir, name);
    *wait = false;
    return qubes_toml_config_parse(path, wait, user, &send_desc,
                                   &eof_service, &eof_client);
}

int main(int argc, char **argv)
{
    if (argc != 2)
        return 2;
    const char *dir = argv[1];
    bool wait;
    char *user = NULL;

    write_file(dir, "blank.toml",
               "wait-for-session = true\n  \t \nskip-service-descriptor = false\n");
    int rc = parse(dir, "blank.toml", &wait, &user);
    CHECK(rc == 1 && wait, "whitespace-only line is skipped (rc=%d)", rc);

    write_file(dir, "unknown.toml",
               "wait_for_session = true\nwait-for-session = false\n");
    rc = parse(dir, "unknown.toml", &wait, &user);
    CHECK(rc == -1, "unknown key is rejected (rc=%d)", rc);

    write_file(dir, "user-unknown.toml",
               "force-user = 'alice'\nunknown-key = true\n");
    rc = parse(dir, "user-unknown.toml", &wait, &user);
    CHECK(rc < 0 && user == NULL,
          "failed load leaves no user name (rc=%d, user=%s)", rc,
          user ? user : "(null)");
    free(user);
    user = NULL;

    write_file(dir, "service.toml", "wait-for-session = true\n");
    setenv("QUBES_RPC_CONFIG_PATH", dir, 1);
    pid_t pid = fork();
    if (pid == 0) {
        /* The caller owns "user" and passes the address of a local. */
        struct qrexec_parsed_command *cmd =
            parse_qubes_rpc_command("DEFAULT:QUBESRPC service.toml dom0", true);
        int wait_for_session = 0;
        char *tmp_user = NULL;
        if (cmd == NULL)
            _exit(3);
        int res = load_service_config(cmd, &wait_for_session, &tmp_user);
        free(tmp_user);
        destroy_qrexec_parsed_command(cmd);
        _exit(res >= 0 && wait_for_session == 1 ? 0 : 4);
    }
    int status = 0;
    waitpid(pid, &status, 0);
    CHECK(WIFEXITED(status) && WEXITSTATUS(status) == 0,
          "load_service_config() with a local user pointer (status=0x%x)",
          status);

    return failures ? 1 : 0;
}
