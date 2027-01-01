/*
 * Checks for gptfixer/gpt.c. The program includes the real source file, so
 * the static functions can be called directly. Each case runs in a child
 * process, because the code under test may call exit() or abort().
 */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <sys/types.h>
#include <sys/wait.h>

ssize_t harness_pread64(int fd, void *buf, size_t count, off_t offset);

#define main gpt_main
#define pread64 harness_pread64
#include GPT_SOURCE
#undef pread64
#undef main

#include <sys/mman.h>

const char *__asan_default_options(void);
const char *__asan_default_options(void) { return "detect_leaks=0"; }

enum read_mode { READ_NORMAL, READ_EIO, READ_EOF };
static enum read_mode g_mode = READ_NORMAL;
static int g_reads_before_fault;

/* gpt.c reads the partition table with pread64(), which it now reaches
 * through this function. The first g_reads_before_fault reads are real. */
ssize_t harness_pread64(int fd, void *buf, size_t count, off_t offset)
{
    if (g_mode != READ_NORMAL && g_reads_before_fault-- <= 0) {
        if (g_mode == READ_EIO) {
            errno = EIO;
            return -1;
        }
        return 0;
    }
    return pread(fd, buf, count, offset);
}

#define SECTOR 512
#define SECTORS 64
#define ENTRIES 4

struct image_spec {
    uint64_t my_lba;
    uint64_t entry_start;
    uint64_t entry_end;
};

static void put(int fd, const void *data, size_t len, off_t off)
{
    if (pwrite(fd, data, len, off) != (ssize_t)len) {
        perror("pwrite");
        _exit(2);
    }
}

/* Primary GPT at LBA 1, partition table at LBA 2, one partition. */
static int make_image(const struct image_spec *spec)
{
    char path[] = "/tmp/gpt-check-XXXXXX";
    int fd = mkstemp(path);
    if (fd < 0) {
        perror("mkstemp");
        _exit(2);
    }
    unlink(path);
    if (ftruncate(fd, (off_t)SECTOR * SECTORS) != 0) {
        perror("ftruncate");
        _exit(2);
    }

    struct GPTPartitionEntry entries[ENTRIES];
    memset(entries, 0, sizeof(entries));
    memset(&entries[0].PartitionTypeGUID, 0x11, sizeof(entries[0].PartitionTypeGUID));
    memset(&entries[0].UniquePartitionGUID, 0x22, sizeof(entries[0].UniquePartitionGUID));
    entries[0].StartingLBA = spec->entry_start;
    entries[0].EndingLBA = spec->entry_end;
    put(fd, entries, sizeof(entries), (off_t)2 * SECTOR);

    struct GPTHeader header;
    memset(&header, 0, sizeof(header));
    memcpy(header.Signature, "EFI PART", 8);
    header.Revision = 0x00010000;
    header.HeaderSize = sizeof(header);
    header.MyLBA = spec->my_lba;
    header.AlternateLBA = SECTORS - 1;
    header.FirstUsableLBA = 3;
    header.LastUsableLBA = SECTORS - 3;
    header.PartitionEntryLBA = 2;
    header.NumberOfPartitionEntries = ENTRIES;
    header.SizeOfPartitionEntry = sizeof(struct GPTPartitionEntry);
    header.PartitionEntryArrayCRC32 = crc32(0UL, (const unsigned char *)entries, sizeof(entries));
    header.HeaderCRC32 = crc32(0UL, (const unsigned char *)&header, sizeof(header));
    put(fd, &header, sizeof(header), SECTOR);
    return fd;
}

static const struct image_spec good = { .my_lba = 1, .entry_start = 3, .entry_end = 10 };

static void silence(void)
{
    int null = open("/dev/null", O_WRONLY);
    dup2(null, STDERR_FILENO);
    dup2(null, STDOUT_FILENO);
}

static int case_valid_primary(void)
{
    struct GPT *gpt = read_and_check_gpt(make_image(&good), 1, SECTOR, SECTORS, false);
    return gpt != NULL && gpt->used_entries == 1;
}

static int case_wrong_my_lba(void)
{
    const struct image_spec spec = { .my_lba = 7, .entry_start = 3, .entry_end = 10 };
    return read_and_check_gpt(make_image(&spec), 1, SECTOR, SECTORS, false) == NULL;
}

static int case_inverted_entry(void)
{
    const struct image_spec spec = { .my_lba = 1, .entry_start = 10, .entry_end = 5 };
    return read_and_check_gpt(make_image(&spec), 1, SECTOR, SECTORS, false) == NULL;
}

/* The partition table read fails: the tool must say so with EXIT_IO. The
 * child exits through err() inside read_and_check_gpt(). */
static int case_read_error(void)
{
    int fd = make_image(&good);
    g_mode = READ_EIO;
    g_reads_before_fault = 0;
    read_and_check_gpt(fd, 1, SECTOR, SECTORS, false);
    return 0; /* reaching this line means the error was not fatal */
}

static int case_short_read(void)
{
    int fd = make_image(&good);
    g_mode = READ_EOF;
    g_reads_before_fault = 0;
    read_and_check_gpt(fd, 1, SECTOR, SECTORS, false);
    return 0;
}

struct test_case {
    const char *name;
    int (*run)(void);
    int expected_exit; /* -1: the case returns its own verdict */
};

static const struct test_case cases[] = {
    { "keep-valid-primary-header-is-read", case_valid_primary, -1 },
    { "keep-short-read-exits-with-io-error", case_short_read, EXIT_IO },
    { "fix-header-with-wrong-own-lba-is-rejected", case_wrong_my_lba, -1 },
    { "fix-partition-ending-before-its-start-is-rejected", case_inverted_entry, -1 },
    { "fix-read-error-exits-with-io-error", case_read_error, EXIT_IO },
};

int main(void)
{
    int failed = 0;
    for (size_t i = 0; i < sizeof(cases) / sizeof(cases[0]); i++) {
        fflush(stdout);
        pid_t pid = fork();
        if (pid < 0) {
            perror("fork");
            return 2;
        }
        if (pid == 0) {
            silence();
            int ok = cases[i].run();
            _exit(ok ? 0 : 1);
        }
        int status;
        if (waitpid(pid, &status, 0) != pid) {
            perror("waitpid");
            return 2;
        }
        int pass;
        if (cases[i].expected_exit < 0)
            pass = WIFEXITED(status) && WEXITSTATUS(status) == 0;
        else
            pass = WIFEXITED(status) && WEXITSTATUS(status) == cases[i].expected_exit;
        printf("CASE %s %s\n", cases[i].name, pass ? "PASS" : "FAIL");
        failed |= !pass;
    }
    return failed;
}
