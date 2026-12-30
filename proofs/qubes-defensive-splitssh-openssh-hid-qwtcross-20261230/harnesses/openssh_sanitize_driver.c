/*
 * Calls sanitize_pkcs11_provider() of ssh-agent.c as the Fedora patch series
 * of qubes-openssh leaves it. The function text is cut out of the patched
 * source and included below; the pkcs11_uri_* helpers, logging and
 * match_pattern_list() are small stand-ins.
 *
 * Build: gcc -I. openssh_sanitize_driver.c  (sanitize.c is the extracted text)
 * Usage: driver DIR   DIR has the files lib/p11.so and other/p11.so
 */
#include <errno.h>
#include <fnmatch.h>
#include <limits.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define PKCS11_URI_SCHEME "pkcs11:"

typedef struct {
	int nsession_ids;
} SocketEntry;

struct pkcs11_uri {
	char *module_path;
};

static char *allowed_providers;
static int remote_add_provider;

static char *
xstrdup(const char *s)
{
	char *r = strdup(s);

	if (r == NULL)
		abort();
	return r;
}

static void
verbose(const char *fmt, ...)
{
	(void)fmt;
}

static void
error(const char *fmt, ...)
{
	(void)fmt;
}

static struct pkcs11_uri *
pkcs11_uri_init(void)
{
	return calloc(1, sizeof(struct pkcs11_uri));
}

static void
pkcs11_uri_cleanup(struct pkcs11_uri *uri)
{
	if (uri == NULL)
		return;
	free(uri->module_path);
	free(uri);
}

static int
pkcs11_uri_parse(const char *s, struct pkcs11_uri *uri)
{
	const char *p = strstr(s, "?module-path=");
	size_t len;

	if (p == NULL)
		return 0;
	p += strlen("?module-path=");
	len = strcspn(p, "&");
	uri->module_path = strndup(p, len);
	return uri->module_path == NULL ? -1 : 0;
}

static char *
pkcs11_uri_get(struct pkcs11_uri *uri)
{
	char *r;

	if (uri->module_path == NULL)
		return xstrdup(PKCS11_URI_SCHEME);
	if (asprintf(&r, "%s?module-path=%s", PKCS11_URI_SCHEME,
	    uri->module_path) < 0)
		abort();
	return r;
}

/* comma separated shell patterns, as in match.c */
static int
match_pattern_list(const char *string, const char *pattern, int dolower)
{
	char *list = xstrdup(pattern), *save = list, *tok;
	int r = 0;

	(void)dolower;
	while ((tok = strsep(&list, ",")) != NULL) {
		if (*tok != '\0' && fnmatch(tok, string, 0) == 0) {
			r = 1;
			break;
		}
	}
	free(save);
	return r;
}

#include "sanitize.c"

static int failures;

/* remote: 1 for a client that came through ssh -A, which sets session ids */
static void
check(const char *name, int remote, int allow_remote, const char *allowed,
    const char *provider, const char *want)
{
	SocketEntry e = { .nsession_ids = remote };
	char *got;

	remote_add_provider = allow_remote;
	free(allowed_providers);
	allowed_providers = xstrdup(allowed);
	got = sanitize_pkcs11_provider(&e, provider);
	if ((got == NULL) != (want == NULL) ||
	    (got != NULL && strcmp(got, want) != 0)) {
		printf("FAIL %s: got %s, want %s\n", name,
		    got ? got : "(refused)", want ? want : "(refused)");
		failures++;
	} else
		printf("ok   %s\n", name);
	free(got);
}

int
main(int argc, char **argv)
{
	char lib[PATH_MAX], other[PATH_MAX], uri[PATH_MAX + 64];
	char want[PATH_MAX + 64], pattern[PATH_MAX + 16];

	if (argc != 2)
		return 2;
	snprintf(lib, sizeof(lib), "%s/lib/p11.so", argv[1]);
	snprintf(other, sizeof(other), "%s/other/p11.so", argv[1]);
	snprintf(pattern, sizeof(pattern), "%s/lib/*", argv[1]);
	snprintf(uri, sizeof(uri), "pkcs11:?module-path=%s", lib);
	snprintf(want, sizeof(want), "pkcs11:?module-path=%s", lib);

	check("local client, path in the list", 0, 0, pattern, lib, lib);
	check("local client, path not in the list", 0, 0, pattern, other, NULL);
	check("local client, URI with a listed module path", 0, 0, pattern,
	    uri, want);
	check("local client, URI with no module path uses the default",
	    0, 0, pattern, "pkcs11:", "pkcs11:");
	check("remote client, plain path", 1, 0, pattern, lib, NULL);
	check("remote client, URI with a module path", 1, 0, pattern, uri,
	    NULL);
	check("remote client, URI with no module path", 1, 0, pattern,
	    "pkcs11:", NULL);
	check("remote client, URI with only an object", 1, 0, pattern,
	    "pkcs11:object=key;type=private", NULL);
	check("remote client allowed by -O allow-remote-pkcs11, URI with no "
	    "module path", 1, 1, pattern, "pkcs11:", "pkcs11:");
	check("remote client allowed by -O allow-remote-pkcs11, listed path",
	    1, 1, pattern, lib, lib);
	check("empty -P, local client, plain path", 0, 0, "", lib, NULL);
	check("empty -P, local client, URI with no module path", 0, 0, "",
	    "pkcs11:", NULL);
	return failures ? 1 : 0;
}
