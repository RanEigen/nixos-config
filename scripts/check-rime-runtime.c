/* Exercise deployed schemas with librime, in the check's isolated user directory. */
#include <rime_api.h>
#include <stdio.h>
#include <string.h>

static int convert(RimeApi *api, const char *schema, const char *keys) {
  RimeSessionId session = api->create_session();
  int ok = 0;
  if (!session || !api->select_schema(session, schema)) {
    fprintf(stderr, "Cannot select schema %s\n", schema);
    goto done;
  }
  api->set_option(session, "ascii_mode", False);
  if (!api->simulate_key_sequence(session, keys)) {
    fprintf(stderr, "Cannot process input %s for %s\n", keys, schema);
    goto done;
  }
  RIME_STRUCT(RimeContext, context);
  if (!api->get_context(session, &context)) {
    fprintf(stderr, "No context for %s\n", schema);
    goto done;
  }
  int selected = -1;
  for (int i = 0; i < context.menu.num_candidates; ++i) {
    if (strcmp(context.menu.candidates[i].text, "你好") == 0)
      selected = i;
  }
  if (selected < 0) {
    fprintf(stderr, "Expected 你好 among candidates for %s (%s):", schema, keys);
    for (int i = 0; i < context.menu.num_candidates; ++i)
      fprintf(stderr, " %s", context.menu.candidates[i].text);
    fputc('\n', stderr);
  }
  api->free_context(&context);
  if (selected < 0 || !api->select_candidate_on_current_page(session, (size_t)selected))
    goto done;
  RIME_STRUCT(RimeCommit, commit);
  if (!api->get_commit(session, &commit)) {
    fprintf(stderr, "No committed output for %s\n", schema);
    goto done;
  }
  ok = commit.text && strcmp(commit.text, "你好") == 0;
  api->free_commit(&commit);
  if (ok)
    printf("%s: %s -> 你好, candidate selection and commit verified\n", schema, keys);
done:
  if (session)
    api->destroy_session(session);
  return ok;
}

int main(int argc, char **argv) {
  if (argc != 3) {
    fprintf(stderr, "Usage: %s SHARED_DATA USER_DATA\n", argv[0]);
    return 2;
  }
  RimeApi *api = rime_get_api();
  RIME_STRUCT(RimeTraits, traits);
  traits.shared_data_dir = argv[1];
  traits.user_data_dir = argv[2];
  traits.app_name = "rime.local-check";
  traits.log_dir = "";
  api->setup(&traits);
  api->initialize(&traits);
  int pinyin = convert(api, "rime_ice", "nihao");
  int double_pinyin = convert(api, "double_pinyin_flypy", "nihc");
  api->finalize();
  return pinyin && double_pinyin ? 0 : 1;
}
