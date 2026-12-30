/*
 * Runs the real receiver/qubes-psu-client.c with a fake qrexec-client-vm and a
 * fake /dev/dummy_psu. One test per process: ./client_harness NAME.
 * Built with AddressSanitizer and UBSan.
 *
 * The client is included below, after the system headers it uses, and its calls
 * to popen(), execv(), open(), ioctl() and close() go to the functions here.
 */
#define _GNU_SOURCE
#include <ctype.h>
#include <errno.h>
#include <fcntl.h>
#include <json.h>
#include <sanitizer/lsan_interface.h>
#include <signal.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

#include "dummy_psu.h"

/* The real functions, for the mocks below. */
static int real_close(int fd) { return close(fd); }
static FILE *real_popen(const char *cmd, const char *mode) { return popen(cmd, mode); }
static int real_execv(const char *path, char *const argv[]) { return execv(path, argv); }

#define main client_main
#define open mock_open
#define ioctl mock_ioctl
#define close mock_close
#define popen mock_popen
#define execv mock_execv

static int closed_stdin;
/* The module copies MAX_KEYLENGTH bytes for IOCTL_PSU_ADD_PSP. Only the test
 * for that reads that much, the others stop at the end of the string. */
static int read_whole_psp;
static char log_path[256];

static void log_line(const char *fmt, ...)
{
	FILE *f = fopen(log_path, "a");
	va_list ap;

	va_start(ap, fmt);
	vfprintf(f, fmt, ap);
	va_end(ap);
	fputc('\n', f);
	fclose(f);
}

static int mock_open(const char *path, int flags)
{
	(void)path;
	return openat(AT_FDCWD, "/dev/null", flags);
}

static int mock_close(int fd)
{
	if (fd == 0) {
		closed_stdin++;
		return 0;
	}
	return real_close(fd);
}

/* Like the module: reads MAX_KEYLENGTH bytes for the string ioctls. */
static int mock_ioctl(int fd, unsigned long req, ...)
{
	char copy[MAX_KEYLENGTH + 1];
	struct ioctl_pspval pv;
	struct ioctl_psu spec;
	va_list ap;
	void *arg;

	(void)fd;
	va_start(ap, req);
	arg = req == IOCTL_PSU_REGISTER ? NULL : va_arg(ap, void *);
	va_end(ap);
	copy[MAX_KEYLENGTH] = '\0';
	switch (req) {
	case IOCTL_PSU_CREATE:
		memcpy(&spec, arg, sizeof(spec));
		spec.dev_name[MAX_KEYLENGTH - 1] = '\0';
		log_line("CREATE %s", spec.dev_name);
		break;
	case IOCTL_PSU_ADD_PSP:
		if (read_whole_psp)
			memcpy(copy, arg, MAX_KEYLENGTH);
		else
			strncpy(copy, arg, MAX_KEYLENGTH);
		copy[MAX_KEYLENGTH - 1] = '\0';
		log_line("ADD_PSP %s", copy);
		break;
	case IOCTL_PSU_ADD_SUPPLIED_TO:
		memcpy(copy, arg, MAX_KEYLENGTH);
		copy[MAX_KEYLENGTH - 1] = '\0';
		log_line("SUPPLIED_TO %s", copy);
		break;
	case IOCTL_PSU_UPDATE_PROPVAL:
		memcpy(&pv, arg, sizeof(pv));
		pv.psp[MAX_KEYLENGTH - 1] = '\0';
		pv.val[MAX_KEYLENGTH - 1] = '\0';
		log_line("UPDATE %s=%s", pv.psp, pv.val);
		break;
	case IOCTL_PSU_REGISTER:
		log_line("REGISTER");
		break;
	}
	return 0;
}

#define QREXEC "/usr/bin/qrexec-client-vm"

/* The command line that the shell version runs, with the fake program. */
__attribute__((unused)) static FILE *mock_popen(const char *cmd, const char *mode)
{
	char line[512];

	if (strncmp(cmd, QREXEC, strlen(QREXEC)))
		return NULL;
	snprintf(line, sizeof(line), "%s%s", getenv("FAKE_QREXEC"), cmd + strlen(QREXEC));
	return real_popen(line, mode);
}

__attribute__((unused)) static int mock_execv(const char *path, char *const argv[])
{
	if (strcmp(path, QREXEC))
		return -1;
	return real_execv(getenv("FAKE_QREXEC"), argv);
}

#include "qubes-psu-client.c"

#undef main
#undef open
#undef ioctl
#undef close
#undef popen
#undef execv

static char tmpdir[128];

static void remove_tmpdir(void)
{
	char cmd[512];

	snprintf(cmd, sizeof(cmd), "rm -rf %s", tmpdir);
	if (system(cmd))
		fputs("cannot remove the temporary directory\n", stderr);
}
static char input_path[256];

static void fail(const char *what)
{
	fprintf(stderr, "FAIL: %s\n", what);
	exit(1);
}
#define CHECK(cond) do { if (!(cond)) fail(#cond); } while (0)

static void write_file(const char *path, const char *text)
{
	FILE *f = fopen(path, "w");

	fputs(text, f);
	fclose(f);
}

static int count_lines(const char *prefix)
{
	char line[1024];
	int n = 0;
	FILE *f = fopen(log_path, "r");

	if (!f)
		return 0;
	while (fgets(line, sizeof(line), f))
		n += !strncmp(line, prefix, strlen(prefix));
	fclose(f);
	return n;
}

static int has_line(const char *wanted)
{
	char line[1024];
	int found = 0;
	FILE *f = fopen(log_path, "r");

	if (!f)
		return 0;
	while (fgets(line, sizeof(line), f)) {
		line[strcspn(line, "\n")] = '\0';
		found |= !strcmp(line, wanted);
	}
	fclose(f);
	return found;
}

/* Runs the client with the messages in input and the given argument. */
static int run(const char *input, const char *arg)
{
	char *argv[3] = { "qubes-psu-client", (char *)arg, NULL };

	write_file(input_path, input);
	return client_main(arg ? 2 : 1, argv);
}

#define VALID \
	"{\"NAME\":\"BAT0\",\"TYPE\":\"POWER_SUPPLY_TYPE_BATTERY\"," \
	"\"POWER_SUPPLY_PROP_STATUS\":\"Charging\",\"POWER_SUPPLY_PROP_CAPACITY\":\"88\"}\n"

static void t_injection(void)
{
	CHECK(run(VALID, "x;touch m") != 0);
	CHECK(access("m", F_OK) != 0);
}

static void t_target_names(void)
{
	CHECK(run(VALID, "work-vm.1") == 0);
	CHECK(has_line("TARGET work-vm.1"));
	CHECK(run(VALID, "default") == 0);
	CHECK(has_line("TARGET @default"));
	CHECK(run(VALID, NULL) == 0);
	CHECK(count_lines("TARGET @default") == 2);
	CHECK(run(VALID, "1work") != 0);
	CHECK(run(VALID, "a b") != 0);
	CHECK(run(VALID, "") != 0);
}

static void t_valid_message(void)
{
	CHECK(run(VALID, "work") == 0);
	CHECK(has_line("CREATE BAT0"));
	CHECK(has_line("ADD_PSP POWER_SUPPLY_PROP_STATUS"));
	CHECK(has_line("ADD_PSP POWER_SUPPLY_PROP_CAPACITY"));
	CHECK(count_lines("REGISTER") == 1);
	CHECK(has_line("UPDATE POWER_SUPPLY_PROP_STATUS=Charging"));
	CHECK(has_line("UPDATE POWER_SUPPLY_PROP_CAPACITY=88"));
	CHECK(count_lines("UPDATE") == 2);
}

static void t_psp_buffer(void)
{
	read_whole_psp = 1;
	CHECK(run(VALID, "work") == 0);
	CHECK(has_line("ADD_PSP POWER_SUPPLY_PROP_STATUS"));
}

static void t_bad_messages(void)
{
	CHECK(run("{}\nnot json\n{\"NAME\":\"BAT1\"}\n{\"NAME\":null,\"TYPE\":\"x\"}\n"
		  "{\"NAME\":\"BAT1\",\"TYPE\":null}\n" VALID, "work") == 0);
	CHECK(count_lines("CREATE") == 1);
	CHECK(has_line("CREATE BAT0"));
}

static void t_null_values(void)
{
	CHECK(run("{\"NAME\":\"BAT0\",\"TYPE\":\"POWER_SUPPLY_TYPE_BATTERY\","
		  "\"POWER_SUPPLY_PROP_STATUS\":null,\"SUPPLIED_TO\":null,"
		  "\"POWER_SUPPLY_PROP_CAPACITY\":\"5\"}\n", "work") == 0);
	CHECK(has_line("UPDATE POWER_SUPPLY_PROP_CAPACITY=5"));
	CHECK(count_lines("UPDATE") == 1);
}

static void t_no_leak(void)
{
	char many[16384] = "";
	int i;

	for (i = 0; i < 100; i++)
		strcat(many, VALID);
	CHECK(run(many, "work") == 0);
	CHECK(!__lsan_do_recoverable_leak_check());
}

static void t_keeps_stdin(void)
{
	CHECK(run(VALID, "work") == 0);
	CHECK(closed_stdin == 0);
}

static void t_signal_handler(void)
{
	char errfile[256];
	int saved = dup(2);
	struct stat st;

	snprintf(errfile, sizeof(errfile), "%s/stderr", tmpdir);
	CHECK(freopen(errfile, "w", stderr) != NULL);
	sig_handler(SIGTERM);
	sig_handler(SIGINT);
	fflush(stderr);
	dup2(saved, 2);
	CHECK(stat(errfile, &st) == 0 && st.st_size == 0);
	CHECK(sigterm_received && sigint_received);
	CHECK(__builtin_types_compatible_p(__typeof__(sigterm_received), volatile sig_atomic_t));
	CHECK(__builtin_types_compatible_p(__typeof__(sigint_received), volatile sig_atomic_t));
}

static const struct {
	const char *name;
	void (*fn)(void);
} tests[] = {
	{ "injection", t_injection },
	{ "target_names", t_target_names },
	{ "valid_message", t_valid_message },
	{ "psp_buffer", t_psp_buffer },
	{ "bad_messages", t_bad_messages },
	{ "null_values", t_null_values },
	{ "no_leak", t_no_leak },
	{ "keeps_stdin", t_keeps_stdin },
	{ "signal_handler", t_signal_handler },
};

int main(int argc, char **argv)
{
	size_t i;
	char path[512];

	if (argc != 2)
		return 2;
	if (!strcmp(argv[1], "--list")) {
		for (i = 0; i < sizeof(tests) / sizeof(tests[0]); i++)
			puts(tests[i].name);
		return 0;
	}
	snprintf(tmpdir, sizeof(tmpdir), "%s/psu-client-XXXXXX", getenv("TMPDIR") ? getenv("TMPDIR") : "/tmp");
	if (!mkdtemp(tmpdir))
		return 2;
	atexit(remove_tmpdir);
	if (chdir(tmpdir))
		return 2;
	snprintf(log_path, sizeof(log_path), "%s/log", tmpdir);
	snprintf(input_path, sizeof(input_path), "%s/input", tmpdir);
	/* the fake qrexec-client-vm: logs its target and prints the input */
	snprintf(path, sizeof(path), "%s/fake-qrexec", tmpdir);
	{
		char script[1024];

		snprintf(script, sizeof(script),
			 "#!/bin/sh\necho \"TARGET $1\" >> %s\ncat %s\n", log_path, input_path);
		write_file(path, script);
		chmod(path, 0755);
	}
	setenv("FAKE_QREXEC", path, 1);
	for (i = 0; i < sizeof(tests) / sizeof(tests[0]); i++) {
		if (!strcmp(argv[1], tests[i].name)) {
			tests[i].fn();
			puts("ok");
			return 0;
		}
	}
	return 2;
}
