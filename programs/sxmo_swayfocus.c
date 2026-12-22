// SPDX-License-Identifier: AGPL-3.0-only
// Copyright 2026 Sxmo Contributors

/*
 * sxmo_swayfocus [window | output | transform] [-]: what has sway's
 * focus, as Sxmo's scripts asked swaymsg and jq for it.
 *
 * window (the default): the focused window's app id (its X11 class for
 * an Xwayland window) and its title, in lower case, one a line, as
 * sxmo_wm.sh's focusedwindow printed them from the tree:
 *
 *	recurse(.nodes[]) | select(.focused == true) |
 *	(.app_id // .window_properties.class), .name
 *
 * with each newline written as \n and A-Z made a-z (other bytes as they
 * come: a title that is not UTF-8 is not mended). Nothing is printed,
 * and the exit status is 1, when the focused node has no app id or no
 * title (a workspace, the empty desktop), where jq stopped with an error;
 * nothing, and 0, when no node under .nodes has the focus (a floating
 * window), where jq found nothing.
 *
 * output, transform: the focused output's name or its transform, as
 * sxmo_rotate.sh printed them from the outputs:
 *
 *	.[] | select(.focused == true) | .name
 *
 * ("null" for a missing or null value, as jq -r writes it).
 *
 * The tree or the outputs come from sway over $SWAYSOCK, or from stdin
 * with "-".
 */

#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>

#define IPC_GET_OUTPUTS 3
#define IPC_GET_TREE 4

static const char *p;
static const char *end;
static bool bad;

/* the focused nodes in the order of jq's recurse (a node before its children): their lines, or the error */
struct result {
	unsigned index;
	char *text;
	size_t len;
	bool error;
};
static struct result *results;
static size_t nresults;
static unsigned nodes_seen;

struct str {
	char *s;
	size_t len;
	bool set;
};

static void str_free(struct str *s)
{
	free(s->s);
	s->s = NULL;
	s->len = 0;
	s->set = false;
}

static void skip_ws(void)
{
	while (p < end && (*p == ' ' || *p == '\t' || *p == '\n' || *p == '\r'))
		p++;
}

static bool expect(char c)
{
	skip_ws();
	if (p < end && *p == c) {
		p++;
		return true;
	}
	bad = true;
	return false;
}

static void put_utf8(char *out, size_t *n, uint32_t c)
{
	if (c < 0x80) {
		out[(*n)++] = c;
	} else if (c < 0x800) {
		out[(*n)++] = 0xc0 | c >> 6;
		out[(*n)++] = 0x80 | (c & 0x3f);
	} else if (c < 0x10000) {
		out[(*n)++] = 0xe0 | c >> 12;
		out[(*n)++] = 0x80 | (c >> 6 & 0x3f);
		out[(*n)++] = 0x80 | (c & 0x3f);
	} else {
		out[(*n)++] = 0xf0 | c >> 18;
		out[(*n)++] = 0x80 | (c >> 12 & 0x3f);
		out[(*n)++] = 0x80 | (c >> 6 & 0x3f);
		out[(*n)++] = 0x80 | (c & 0x3f);
	}
}

static bool hex4(const char *stop, uint32_t *v)
{
	*v = 0;
	if (stop - p < 4)
		return false;
	for (int i = 0; i < 4; i++) {
		char c = *p++;
		*v <<= 4;
		if (c >= '0' && c <= '9')
			*v |= c - '0';
		else if (c >= 'a' && c <= 'f')
			*v |= c - 'a' + 10;
		else if (c >= 'A' && c <= 'F')
			*v |= c - 'A' + 10;
		else
			return false;
	}
	return true;
}

/* a string at p, decoded into out unless out is NULL */
static void parse_string(struct str *out)
{
	if (!expect('"'))
		return;
	const char *start = p;
	while (p < end && *p != '"')
		p += *p == '\\' && end - p > 1 ? 2 : 1;
	if (p >= end) {
		bad = true;
		return;
	}
	const char *stop = p++;
	if (!out)
		return;
	/* an escape is never shorter than what it stands for */
	char *s = malloc(stop - start + 1);
	size_t n = 0;
	if (!s) {
		bad = true;
		return;
	}
	const char *save = p;
	p = start;
	while (p < stop) {
		if (*p != '\\') {
			s[n++] = *p++;
			continue;
		}
		p++;
		char c = *p++;
		uint32_t u, lo;
		switch (c) {
		case 'b': s[n++] = '\b'; break;
		case 'f': s[n++] = '\f'; break;
		case 'n': s[n++] = '\n'; break;
		case 'r': s[n++] = '\r'; break;
		case 't': s[n++] = '\t'; break;
		case 'u':
			if (!hex4(stop, &u)) {
				bad = true;
				break;
			}
			if (u >= 0xd800 && u < 0xdc00 && stop - p >= 6 && p[0] == '\\' && p[1] == 'u') {
				const char *q = p;
				p += 2;
				if (hex4(stop, &lo) && lo >= 0xdc00 && lo < 0xe000)
					u = 0x10000 + ((u - 0xd800) << 10) + (lo - 0xdc00);
				else
					p = q;
			}
			if (u >= 0xd800 && u < 0xe000)
				u = 0xfffd; /* a lone surrogate, as jq takes it */
			put_utf8(s, &n, u);
			break;
		default: s[n++] = c; break; /* \" \\ \/ */
		}
	}
	p = save;
	free(out->s);
	out->s = s;
	out->len = n;
	out->set = true;
}

static void skip_value(void);

static void skip_container(char open, char close)
{
	expect(open);
	skip_ws();
	if (p < end && *p == close) {
		p++;
		return;
	}
	while (!bad) {
		if (open == '{') {
			parse_string(NULL);
			expect(':');
		}
		skip_value();
		skip_ws();
		if (p < end && *p == ',') {
			p++;
			continue;
		}
		expect(close);
		return;
	}
}

static void skip_value(void)
{
	skip_ws();
	if (p >= end) {
		bad = true;
		return;
	}
	switch (*p) {
	case '{': skip_container('{', '}'); break;
	case '[': skip_container('[', ']'); break;
	case '"': parse_string(NULL); break;
	default:
		while (p < end && *p != ',' && *p != '}' && *p != ']' && *p != ' ' && *p != '\n' &&
		       *p != '\t' && *p != '\r')
			p++;
	}
}

/* a string value, or null (or anything else, which counts as null) */
static void parse_string_or_null(struct str *out)
{
	skip_ws();
	if (p < end && *p == '"') {
		parse_string(out);
	} else {
		str_free(out);
		skip_value();
	}
}

static bool parse_bool(void)
{
	skip_ws();
	if (end - p >= 4 && !memcmp(p, "true", 4)) {
		p += 4;
		return true;
	}
	skip_value();
	return false;
}

static bool key_is(const struct str *k, const char *name)
{
	return k->len == strlen(name) && !memcmp(k->s, name, k->len);
}

/* s with each newline as \n and A-Z as a-z, and a newline, appended to out */
static void put_field(char *out, size_t *n, const struct str *s)
{
	for (size_t i = 0; i < s->len; i++) {
		char c = s->s[i];
		if (c == '\n') {
			out[(*n)++] = '\\';
			out[(*n)++] = 'n';
		} else {
			out[(*n)++] = c >= 'A' && c <= 'Z' ? c - 'A' + 'a' : c;
		}
	}
	out[(*n)++] = '\n';
}

/* a new result, its text room for size bytes (none for an error) */
static struct result *add_result(unsigned index, size_t size)
{
	struct result *more = realloc(results, (nresults + 1) * sizeof(*results));
	if (!more) {
		bad = true;
		return NULL;
	}
	results = more;
	struct result *r = &results[nresults++];
	*r = (struct result){.index = index, .error = !size};
	if (size && !(r->text = malloc(size))) {
		bad = true;
		return NULL;
	}
	return r;
}

static void add_window(unsigned index, const struct str *id, const struct str *name)
{
	struct result *r = add_result(index, 2 * (id->len + name->len) + 2);
	if (!r)
		return;
	put_field(r->text, &r->len, id);
	put_field(r->text, &r->len, name);
}

static void add_line(unsigned index, const struct str *value)
{
	const char *s = value->set ? value->s : "null";
	size_t len = value->set ? value->len : 4;
	struct result *r = add_result(index, len + 1);
	if (!r)
		return;
	memcpy(r->text, s, len);
	r->text[len] = '\n';
	r->len = len + 1;
}

static int by_index(const void *a, const void *b)
{
	const struct result *x = a, *y = b;
	return x->index < y->index ? -1 : x->index > y->index;
}

static void parse_node(void);

static void parse_nodes(void)
{
	skip_ws();
	if (p >= end || *p != '[') {
		skip_value();
		return;
	}
	p++;
	skip_ws();
	if (p < end && *p == ']') {
		p++;
		return;
	}
	while (!bad) {
		skip_ws();
		if (p < end && *p == '{')
			parse_node();
		else
			skip_value();
		skip_ws();
		if (p < end && *p == ',') {
			p++;
			continue;
		}
		expect(']');
		return;
	}
}

/* an output: its name or its transform, if it has the focus */
static void parse_output(const char *field)
{
	struct str key = {0}, value = {0};
	bool focused = false;

	expect('{');
	skip_ws();
	if (p < end && *p == '}') {
		p++;
		return;
	}
	while (!bad) {
		parse_string(&key);
		expect(':');
		if (key_is(&key, "focused"))
			focused = parse_bool();
		else if (key_is(&key, field))
			parse_string_or_null(&value);
		else
			skip_value();
		skip_ws();
		if (p < end && *p == ',') {
			p++;
			continue;
		}
		expect('}');
		break;
	}
	if (focused && !bad)
		add_line(nresults, &value);
	str_free(&key);
	str_free(&value);
}

static void parse_outputs(const char *field)
{
	if (!expect('['))
		return;
	skip_ws();
	if (p < end && *p == ']') {
		p++;
		return;
	}
	while (!bad) {
		skip_ws();
		if (p < end && *p == '{')
			parse_output(field);
		else
			skip_value();
		skip_ws();
		if (p < end && *p == ',') {
			p++;
			continue;
		}
		expect(']');
		return;
	}
}

/* window_properties: its class */
static void parse_properties(struct str *class)
{
	skip_ws();
	if (p >= end || *p != '{') {
		str_free(class);
		skip_value();
		return;
	}
	p++;
	skip_ws();
	if (p < end && *p == '}') {
		p++;
		return;
	}
	struct str key = {0};
	while (!bad) {
		parse_string(&key);
		expect(':');
		if (key_is(&key, "class"))
			parse_string_or_null(class);
		else
			skip_value();
		skip_ws();
		if (p < end && *p == ',') {
			p++;
			continue;
		}
		expect('}');
		break;
	}
	str_free(&key);
}

static void parse_node(void)
{
	struct str key = {0}, app_id = {0}, name = {0}, class = {0};
	bool focused = false;
	unsigned index = nodes_seen++;

	expect('{');
	skip_ws();
	if (p < end && *p == '}') {
		p++;
		return;
	}
	while (!bad) {
		parse_string(&key);
		expect(':');
		if (key_is(&key, "focused"))
			focused = parse_bool();
		else if (key_is(&key, "app_id"))
			parse_string_or_null(&app_id);
		else if (key_is(&key, "name"))
			parse_string_or_null(&name);
		else if (key_is(&key, "window_properties"))
			parse_properties(&class);
		else if (key_is(&key, "nodes"))
			parse_nodes();
		else
			skip_value();
		skip_ws();
		if (p < end && *p == ',') {
			p++;
			continue;
		}
		expect('}');
		break;
	}
	if (focused && !bad) {
		const struct str *id = app_id.set ? &app_id : &class;
		if (id->set && name.set)
			add_window(index, id, &name);
		else
			add_result(index, 0); /* where jq stops with an error */
	}
	str_free(&key);
	str_free(&app_id);
	str_free(&name);
	str_free(&class);
}

static bool read_all(int fd, void *buf, size_t len)
{
	char *b = buf;
	while (len) {
		ssize_t n = read(fd, b, len);
		if (n <= 0)
			return false;
		b += n;
		len -= n;
	}
	return true;
}

static bool write_all(int fd, const void *buf, size_t len)
{
	const char *b = buf;
	while (len) {
		ssize_t n = write(fd, b, len);
		if (n <= 0)
			return false;
		b += n;
		len -= n;
	}
	return true;
}

static char *from_sway(uint32_t type, size_t *len)
{
	const char *path = getenv("SWAYSOCK");
	struct sockaddr_un addr = {.sun_family = AF_UNIX};
	if (!path || strlen(path) >= sizeof(addr.sun_path)) {
		fputs("sxmo_swayfocus: SWAYSOCK is not set\n", stderr);
		return NULL;
	}
	strcpy(addr.sun_path, path);
	int fd = socket(AF_UNIX, SOCK_STREAM, 0);
	if (fd < 0 || connect(fd, (struct sockaddr *)&addr, sizeof(addr))) {
		perror("sxmo_swayfocus: sway's socket");
		if (fd >= 0)
			close(fd);
		return NULL;
	}
	char head[14];
	uint32_t size = 0;
	memcpy(head, "i3-ipc", 6);
	memcpy(head + 6, &size, 4);
	memcpy(head + 10, &type, 4);
	char *tree = NULL;
	if (write_all(fd, head, sizeof(head)) && read_all(fd, head, sizeof(head)) && !memcmp(head, "i3-ipc", 6) &&
	    !memcmp(head + 10, &type, 4)) {
		memcpy(&size, head + 6, 4);
		tree = malloc(size ? size : 1);
		if (tree && !read_all(fd, tree, size)) {
			free(tree);
			tree = NULL;
		}
	}
	close(fd);
	if (!tree)
		fputs("sxmo_swayfocus: no answer from sway\n", stderr);
	*len = size;
	return tree;
}

static char *from_stdin(size_t *len)
{
	size_t cap = 1 << 16, n = 0;
	char *buf = malloc(cap);
	while (buf) {
		size_t got = fread(buf + n, 1, cap - n, stdin);
		n += got;
		if (n < cap)
			break;
		char *more = realloc(buf, cap *= 2);
		if (!more)
			free(buf);
		buf = more;
	}
	*len = n;
	return buf;
}

static void usage(void)
{
	fputs("usage: sxmo_swayfocus [window | output | transform] [-]\n", stderr);
}

int main(int argc, char **argv)
{
	const char *field = NULL; /* of an output; NULL for the window */
	bool in = false;
	for (int i = 1; i < argc; i++) {
		if (!strcmp(argv[i], "-")) {
			in = true;
		} else if (!strcmp(argv[i], "window")) {
			field = NULL;
		} else if (!strcmp(argv[i], "output")) {
			field = "name";
		} else if (!strcmp(argv[i], "transform")) {
			field = "transform";
		} else {
			usage();
			return 2;
		}
	}
	size_t len = 0;
	char *answer = in ? from_stdin(&len) : from_sway(field ? IPC_GET_OUTPUTS : IPC_GET_TREE, &len);
	if (!answer)
		return 1;
	p = answer;
	end = answer + len;
	skip_ws();
	if (field)
		parse_outputs(field);
	else if (p < end && *p == '{')
		parse_node();
	else
		bad = true;
	free(answer);
	if (bad)
		return 1;
	if (nresults > 1)
		qsort(results, nresults, sizeof(*results), by_index);
	int status = 0;
	for (size_t i = 0; i < nresults && !status; i++) {
		if (results[i].error)
			status = 1;
		else
			fwrite(results[i].text, 1, results[i].len, stdout);
	}
	if (fflush(stdout))
		status = 1;
	return status;
}
