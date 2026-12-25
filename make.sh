#!/bin/bash
# Makes the app for one system: bash make.sh linux
set -euo pipefail
flutter create --org com.example --project-name storage_check --platforms "$1" app > /dev/null
rm -rf app/test
cp main.dart app/lib/main.dart
cp pubspec.yaml app/pubspec.yaml
cd app && flutter pub get | tail -3

if [ "$1" = linux ]; then
  cat >> linux/runner/CMakeLists.txt <<'E'

# Flutter's library has its own copy of what C++ needs to catch an error, and it
# is found before the one of the system. With both in use no error is ever
# caught, and one in a plugin ends the app. The one of the system comes first.
target_link_options(${BINARY_NAME} BEFORE PRIVATE
  "LINKER:--push-state,--no-as-needed,-lgcc_s,--pop-state")
E
fi
