#!/bin/bash
# This script downloads and configures packages, 
# builds and installs the Windows on ARM64 GNU Toolchain.

set -e # exit on error
set -x # echo on

RUN_BOOTSTRAP=${RUN_BOOTSTRAP:-1}
UPDATE_SOURCES=${UPDATE_SOURCES:-1}

if [[ " $* " == *" --native-toolchain "* ]]; then
  HOST=${HOST:-aarch64-w64-mingw32}
  RUN_BOOTSTRAP=$RUN_BOOTSTRAP UPDATE_SOURCES=$UPDATE_SOURCES HOST= .github/scripts/build.sh
  echo "Build the native toolchain"
  TOOLCHAIN_PATH=$(HOST= source .github/scripts/config.sh; echo $TOOLCHAIN_PATH)
  PATH_EXT=$TOOLCHAIN_PATH/lib/ccache:$TOOLCHAIN_PATH/bin:$PATH
  PATH=$PATH_EXT .github/scripts/zlib/build.sh
  PATH=$PATH_EXT HOST=$HOST .github/scripts/build.sh
else
  RUN_BOOTSTRAP=$RUN_BOOTSTRAP UPDATE_SOURCES=$UPDATE_SOURCES .github/scripts/build.sh
fi

echo 'Success!'
