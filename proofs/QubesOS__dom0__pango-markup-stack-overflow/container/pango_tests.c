/* The two regression tests Pango added in 1.58.3 (commits 25f693e3 and 8aa2f8e9, testmisc.c),
 * copied unchanged into a standalone program so they can run against Fedora 41's pango 1.56.3. */
#include <pango/pangocairo.h>
#include <stdio.h>
#include <string.h>

static void
test_attr_break_out_of_bounds (void)
{
  const char *text = "Hi";
  int length = strlen (text);
  int n_chars = g_utf8_strlen (text, length);
  PangoLogAttr *log_attrs;
  PangoAttrList *attrs;
  PangoAttribute *attr;

  log_attrs = g_new0 (PangoLogAttr, n_chars + 1);
  pango_default_break (text, length, NULL, log_attrs, n_chars + 1);

  attrs = pango_attr_list_new ();

  attr = pango_attr_sentence_new ();
  attr->start_index = 100;
  attr->end_index = 200;
  pango_attr_list_insert (attrs, attr);

  pango_attr_break (text, length, attrs, 0, log_attrs, n_chars + 1);

  pango_attr_list_unref (attrs);
  g_free (log_attrs);
}

static void
test_feature_buffer_overflow (void)
{
  PangoFontMap *fontmap;
  PangoContext *context;
  PangoLayout *layout;
  PangoAttrList *attrs;
  PangoAttribute *attr;

  fontmap = pango_cairo_font_map_new ();
  context = pango_font_map_create_context (fontmap);
  layout = pango_layout_new (context);

  pango_layout_set_text (layout, "Hello", -1);

  attrs = pango_attr_list_new ();

  attr = pango_attr_font_features_new (
      "kern=1,liga=1,clig=1,dlig=1,hlig=1,"
      "smcp=1,pcap=1,c2sc=1,c2pc=1,unic=1,"
      "cpsp=1,case=1,calt=1,swsh=1,hist=1,"
      "salt=1,nalt=1,ruby=1,ss01=1,ss02=1,"
      "ss03=1,ss04=1,ss05=1,ss06=1,ss07=1,"
      "ss08=1,ss09=1,ss10=1,ss11=1,ss12=1");
  pango_attr_list_insert (attrs, attr);

  attr = pango_attr_letter_spacing_new (PANGO_SCALE);
  pango_attr_list_insert (attrs, attr);

  pango_layout_set_attributes (layout, attrs);
  pango_attr_list_unref (attrs);

  pango_layout_get_extents (layout, NULL, NULL);

  g_object_unref (layout);
  g_object_unref (context);
  g_object_unref (fontmap);
}

int
main (int argc, char *argv[])
{
  printf ("pango %s\n", pango_version_string ());
  fflush (stdout);
  if (argc > 1 && strcmp (argv[1], "901") == 0)
    test_attr_break_out_of_bounds ();
  else if (argc > 1 && strcmp (argv[1], "902") == 0)
    test_feature_buffer_overflow ();
  else
    return 2;
  printf ("returned normally\n");
  return 0;
}
