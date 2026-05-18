#!/bin/bash

source `dirname ${BASH_SOURCE[0]}`/../config.sh

echo "::group::Unpack toolchain"
    mkdir -p $TOOLCHAIN_PATH
    if [[ "$HOST" =~ (mingw|cygwin) ]]; then
      unzip -o $ARTIFACT_PATH/$TOOLCHAIN_PACKAGE_NAME -d $TOOLCHAIN_PATH
    else
      tar xzf $ARTIFACT_PATH/$TOOLCHAIN_PACKAGE_NAME -C $TOOLCHAIN_PATH
    fi
echo "::endgroup::"

echo 'Success!'
