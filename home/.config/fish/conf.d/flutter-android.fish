set -gx ANDROID_HOME $HOME/Android/Sdk
set -gx ANDROID_SDK_ROOT $ANDROID_HOME
set -gx JAVA_HOME /usr/lib/jvm/java-25-openjdk
fish_add_path $HOME/development/flutter/bin $HOME/.pub-cache/bin $ANDROID_HOME/cmdline-tools/latest/bin $ANDROID_HOME/platform-tools $ANDROID_HOME/emulator
