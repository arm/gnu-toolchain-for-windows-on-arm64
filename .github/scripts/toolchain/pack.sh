#!/bin/bash

source `dirname ${BASH_SOURCE[0]}`/../config.sh

echo "::group::Pack toolchain"
    mkdir -p $ARTIFACT_PATH

    if [[ "$PACK_TOOLCHAIN" = 1 ]]; then
        if [[ "$HOST" =~ (mingw|cygwin) ]]; then
            cd $TOOLCHAIN_PATH
            zip -r $ARTIFACT_PATH/$TOOLCHAIN_PACKAGE_NAME . -y
        else
            tar czf $ARTIFACT_PATH/$TOOLCHAIN_PACKAGE_NAME -C $TOOLCHAIN_PATH .
        fi
    else
        tar czf $ARTIFACT_PATH/$TOOLCHAIN_PACKAGE_NAME --files-from /dev/null
    fi

echo "::endgroup::"

echo 'Success!'
