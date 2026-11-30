#!/bin/zsh
# Launch KeyFreeze and request Siri permissions if needed
APP_PATH="$(pwd)/DerivedData/Build/Products/Debug/KeyFreeze.app"
if [[ -d "$APP_PATH" ]]; then
  open "$APP_PATH"
else
  echo "KeyFreeze app not found at $APP_PATH. Please build the project first."
fi
