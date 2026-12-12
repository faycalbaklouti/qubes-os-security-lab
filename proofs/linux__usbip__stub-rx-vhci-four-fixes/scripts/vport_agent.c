// Minimal command agent running on /dev/vport0p1 inside each KVM test VM.
// Protocol: host sends one line "<cmd>\n", agent runs /bin/sh -c "<cmd>",
// streams output prefixed or terminated by "\n__EXIT_CODE__=<rc>\n".
#define _GNU_SOURCE
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

static int write_all(int fd, const char *buf, size_t len)
{
	while (len > 0) {
		ssize_t n = write(fd, buf, len);
		if (n < 0) {
			if (errno == EINTR || errno == EAGAIN) {
				usleep(1000);
				continue;
			}
			return -1;
		}
		buf += n;
		len -= (size_t)n;
	}
	return 0;
}

int main(int argc, char **argv)
{
	const char *dev = argc > 1 ? argv[1] : "/dev/vport0p1";
	int fd = -1;

	for (int tries = 0; tries < 200; tries++) {
		fd = open(dev, O_RDWR);
		if (fd >= 0)
			break;
		usleep(50000);
	}
	if (fd < 0) {
		perror("open vport");
		return 1;
	}

	char line[8192];
	size_t used = 0;
	for (;;) {
		char ch;
		ssize_t n = read(fd, &ch, 1);
		if (n < 0) {
			if (errno == EINTR || errno == EAGAIN) {
				usleep(5000);
				continue;
			}
			break;
		}
		if (n == 0) {
			usleep(10000);
			continue;
		}
		if (ch != '\n') {
			if (used + 1 < sizeof(line))
				line[used++] = ch;
			continue;
		}
		line[used] = '\0';
		used = 0;
		if (line[0] == '\0')
			continue;
		if (strcmp(line, "__PING__") == 0) {
			write_all(fd, "__PONG__\n__EXIT_CODE__=0\n", 25);
			continue;
		}

		int pfd[2];
		if (pipe(pfd) < 0)
			continue;
		pid_t pid = fork();
		if (pid == 0) {
			close(pfd[0]);
			dup2(pfd[1], STDOUT_FILENO);
			dup2(pfd[1], STDERR_FILENO);
			close(pfd[1]);
			if (fd > 2)
				close(fd);
			execl("/bin/sh", "sh", "-c", line, (char *)NULL);
			_exit(127);
		}
		close(pfd[1]);
		char buf[4096];
		for (;;) {
			ssize_t r = read(pfd[0], buf, sizeof(buf));
			if (r < 0) {
				if (errno == EINTR)
					continue;
				break;
			}
			if (r == 0)
				break;
			write_all(fd, buf, (size_t)r);
		}
		close(pfd[0]);
		int st = 0;
		waitpid(pid, &st, 0);
		int rc = WIFEXITED(st) ? WEXITSTATUS(st) : 128 + WTERMSIG(st);
		char tail[64];
		int tlen = snprintf(tail, sizeof(tail), "\n__EXIT_CODE__=%d\n", rc);
		write_all(fd, tail, (size_t)tlen);
	}
	close(fd);
	return 0;
}
