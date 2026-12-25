#!/bin/bash
# Makes the app for one system: bash make.sh linux
set -euo pipefail
flutter create --org com.example --project-name storage_check --platforms "$1" app > /dev/null
rm -rf app/test
cp main.dart app/lib/main.dart
cp pubspec.yaml app/pubspec.yaml
cd app && flutter pub get | tail -3
