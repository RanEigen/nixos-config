// Use the installed Fcitx parser: invalid shortcuts may silently become empty.
#include <fcitx-config/iniparser.h>
#include <fcitx-config/rawconfig.h>
#include <fcitx-utils/key.h>
#include <fcitx/globalconfig.h>

#include <algorithm>
#include <fstream>
#include <iostream>
#include <string>

static bool checkRoundTrip(const fcitx::RawConfig &source,
                          const fcitx::RawConfig &parsed,
                          const std::string &path = "") {
  bool ok = true;
  for (const auto &name : source.subItems()) {
    const auto original = source.get(name);
    const auto actual = parsed.get(name);
    const auto fullPath = path.empty() ? name : path + "/" + name;
    if (!actual) {
      std::cerr << "Unknown Fcitx option: " << fullPath << '\n';
      ok = false;
    } else if (original->hasSubItems()) {
      ok = checkRoundTrip(*original, *actual, fullPath) && ok;
    } else if (original->value() != actual->value()) {
      std::cerr << "Fcitx option did not survive parsing: " << fullPath
                << " (" << original->value() << " -> " << actual->value()
                << ")\n";
      ok = false;
    }
  }
  return ok;
}

int main(int argc, char **argv) {
  if (argc != 2) {
    std::cerr << "Usage: " << argv[0] << " CONFIG\n";
    return 2;
  }
  std::ifstream input(argv[1]);
  if (!input) {
    std::cerr << "Cannot read Fcitx config\n";
    return 2;
  }
  fcitx::RawConfig raw;
  fcitx::readFromIni(raw, input);
  fcitx::GlobalConfig config;
  config.load(raw);
  fcitx::RawConfig normalized;
  config.save(normalized);
  bool ok = checkRoundTrip(raw, normalized);
  const auto &triggers = config.triggerKeys();
  if (std::find(triggers.begin(), triggers.end(), fcitx::Key("Control+space")) ==
      triggers.end()) {
    std::cerr << "Control+space is not an input-method trigger\n";
    ok = false;
  }
  if (!config.enumerateGroupForwardKeys().empty() ||
      !config.enumerateGroupBackwardKeys().empty()) {
    std::cerr << "Single-group configuration must not bind group-switch keys\n";
    ok = false;
  }
  if (ok)
    std::cout << "Fcitx options round-trip and shortcuts verified\n";
  return ok ? 0 : 1;
}
