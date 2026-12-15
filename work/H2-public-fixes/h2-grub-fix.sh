set -e
L=/srv/qubes-lab/runs/completion-20261212/H2-public-fixes
cd $L/grub
git checkout -q -B h2/xen-cmdline fdo/master
python3 - <<'PY'
p = "grub-core/kern/xen/cmdline.c"
s = open(p).read()
reps = [
("""  ps->words = grub_realloc (ps->words, ++ps->words_count * sizeof (char *));
  if (ps->words == NULL)
    return grub_errno;
  ps->words[ps->words_count - 1] = ps->current_word;
""",
"""  words = grub_realloc (ps->words, (ps->words_count + 1) * sizeof (char *));
  if (words == NULL)
    return grub_errno;
  ps->words = words;
  ps->words[ps->words_count++] = ps->current_word;
"""),
("""static grub_err_t
append_word_to_list (parser_state_t *ps)
{
""",
"""static grub_err_t
append_word_to_list (parser_state_t *ps)
{
  char **words;

"""),
("""  param_keys = grub_malloc (ps.words_count * sizeof (char *));""",
 """  param_keys = grub_calloc (ps.words_count, sizeof (char *));"""),
("""  param_vals = grub_malloc (ps.words_count * sizeof (char *));""",
 """  param_vals = grub_calloc (ps.words_count, sizeof (char *));"""),
]
for a, b in reps:
    assert s.count(a) == 1, a
    s = s.replace(a, b)
# element checks: four occurrences in two branches
a1 = """              param_keys[param_dict_pos] = grub_malloc (pre_eq_len + 1);
              if (param_keys == NULL)"""
b1 = """              param_keys[param_dict_pos] = grub_malloc (pre_eq_len + 1);
              if (param_keys[param_dict_pos] == NULL)"""
a2 = """              param_vals[param_dict_pos] = grub_malloc (post_eq_len + 1);
              if (param_vals == NULL)"""
b2 = """              param_vals[param_dict_pos] = grub_malloc (post_eq_len + 1);
              if (param_vals[param_dict_pos] == NULL)"""
a3 = """          param_keys[param_dict_pos] = grub_malloc (ps.current_word_len);
          if (param_keys == NULL)"""
b3 = """          param_keys[param_dict_pos] = grub_malloc (ps.current_word_len);
          if (param_keys[param_dict_pos] == NULL)"""
a4 = """          param_vals[param_dict_pos] = grub_zalloc (2);
          if (param_vals == NULL)"""
b4 = """          param_vals[param_dict_pos] = grub_zalloc (2);
          if (param_vals[param_dict_pos] == NULL)"""
for a, b in ((a1, b1), (a2, b2), (a3, b3), (a4, b4)):
    assert s.count(a) == 1, a
    s = s.replace(a, b)
open(p, "w").write(s)
PY
git diff --stat
cat > $L/msg-grub.txt <<'EOF'
kern/xen/cmdline: Fix allocation failure checks

grub_parse_xen_cmdline() checks the param_keys and param_vals arrays
instead of the elements it has just allocated, so when one of these
allocations fails, the following grub_strncpy() or assignment writes
through a NULL pointer. Checking the elements alone is not enough: the
arrays come from grub_malloc(), so the cleanup loop would then free the
uninitialized value slot of the entry being built.

In append_word_to_list(), words_count is incremented before the words
array is grown. If grub_realloc() fails, ps->words is NULL but
words_count is not 0, and the cleanup loop dereferences NULL.

Check the elements, allocate the arrays with grub_calloc(), and only
count a word once it has been stored.

Fixes: 587db89af ("kern/xen: Add Xen command line parsing")
EOF
git commit -q -a --author="faycalbaklouti <uugzozefng@proton.me>" -F $L/msg-grub.txt
git log -1 --stat --format='%h %s'
git show --format= | head -80
