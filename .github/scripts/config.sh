#!/bin/bash

set -e # exit on error
set -x # echo on
set -o pipefail # fail of any command in pipeline is an error

PROCESSOR=$(uname -m)
if [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS
    if command -v clang &> /dev/null; then
        SYSTEM_TRIPLE=$(clang -dumpmachine | cut -d. -f1)
    else
        SYSTEM_TRIPLE=$(echo "$PROCESSOR-apple-$(uname -o)$(uname -r)" \
            | tr '[:upper:]' '[:lower:]' \
            | cut -d. -f1)
    fi
    NUM_CORES=$(sysctl -n hw.ncpu)
elif [[ "$OSTYPE" == "cygwin"* ]]; then
    KERNEL_NAME=$(uname -s)
    if [[ "$KERNEL_NAME" == *"ARM64" ]]; then
        SYSTEM_TRIPLE=aarch64-w64-mingw32
    else
        SYSTEM_TRIPLE=$PROCESSOR-w64-mingw32
    fi
elif [[ -f /etc/os-release ]]; then
    # Linux distributions
    if command -v gcc &> /dev/null; then
        SYSTEM_TRIPLE=$(gcc -dumpmachine)
    else
        SYSTEM_TRIPLE=$PROCESSOR-pc-linux
    fi
    NUM_CORES=$(nproc)
fi
BUILD=${BUILD:-$SYSTEM_TRIPLE}
HOST=${HOST:-$SYSTEM_TRIPLE}

# Branches that will be used for build when UPDATE_SOURCES=1.
BINUTILS_REPO=${BINUTILS_REPO:-git://sourceware.org/git/binutils-gdb.git}
BINUTILS_BRANCH=${BINUTILS_BRANCH:-master}

GCC_REPO=${GCC_REPO:-git://gcc.gnu.org/git/gcc.git}
GCC_BRANCH=${GCC_BRANCH:-master}

MINGW_REPO=${MINGW_REPO:-https://git.code.sf.net/p/mingw-w64/mingw-w64}
MINGW_BRANCH=${MINGW_BRANCH:-master}

CYGWIN_REPO=${CYGWIN_REPO:-git://sourceware.org/git/newlib-cygwin.git}
CYGWIN_BRANCH=${CYGWIN_BRANCH:-master}

COCOM_REPO=${COCOM_REPO:-git://git.code.sf.net/p/cocom/git}
COCOM_BRANCH=${COCOM_BRANCH:-master}

ARCH=${ARCH:-aarch64}
PLATFORM=${PLATFORM:-w64-mingw32}
if [[ "$PLATFORM" =~ (mingw|cygwin) ]]; then
    CRT=${CRT:-ucrt}
else
    CRT=${CRT:-libc}
fi

TARGET=$ARCH-$PLATFORM
TOOLCHAIN_NAME=${TOOLCHAIN_NAME:-$ARCH-$PLATFORM-$CRT}

if [[ ("$PLATFORM" =~ (mingw|cygwin) && ! ("$CRT" =~ (msvcrt|ucrt))) ||
    ("$PLATFORM" =~ linux && "$CRT" != "libc") ]]; then
    echo "Unsupported target $PLATFORM with CRT $CRT!"
    exit 1
fi

ROOT_PATH=${ROOT_PATH:-$(realpath $(dirname ${BASH_SOURCE[0]})/../..)}
SOURCE_PATH=${SOURCE_PATH:-$ROOT_PATH/code}
DOWNLOADS_PATH=${DOWNLOADS_PATH:-$ROOT_PATH/downloads}
PATCHES_PATH=${PATCHES_PATH:-$ROOT_PATH/patches}
BUILD_PATH=${BUILD_PATH:-$ROOT_PATH/build/$HOST/$TOOLCHAIN_NAME}
CCACHE_DIR_PATH=${CCACHE_DIR_PATH:-$ROOT_PATH/ccache/$HOST/$TOOLCHAIN_NAME}
ARTIFACT_PATH=${ARTIFACT_PATH:-$ROOT_PATH/artifact}
BUILD_MAKE_OPTIONS=${BUILD_MAKE_OPTIONS:-V=1 -j$NUM_CORES}
CHECK_MAKE_OPTIONS=${CHECK_MAKE_OPTIONS:-V=1 -j$NUM_CORES -k}
INSTALL_PATH=${INSTALL_PATH:-~/install}
TOOLCHAIN_PATH=${TOOLCHAIN_PATH:-$INSTALL_PATH/toolchains/$HOST/$TOOLCHAIN_NAME}
TOOLCHAIN_FILE=${TOOLCHAIN_FILE:-$ROOT_PATH/.github/cmake/$TARGET.cmake}
RUNTIME_PACKAGE_NAME=${RUNTIME_PACKAGE_NAME:-$TOOLCHAIN_NAME-runtime.tar.gz}
DEJAGNU_FILE=${DEJAGNU_FILE:-$ROOT_PATH/.github/scripts/toolchain/site.exp}

if [[ "$HOST" =~ (mingw|cygwin) ]]; then
    TOOLCHAIN_PACKAGE_NAME=${TOOLCHAIN_PACKAGE_NAME:-$TOOLCHAIN_NAME-toolchain.zip}
else
    TOOLCHAIN_PACKAGE_NAME=${TOOLCHAIN_PACKAGE_NAME:-$TOOLCHAIN_NAME-toolchain.tar.gz}
fi

ZLIB_REPO=${ZLIB_REPO:-madler/zlib}
ZLIB_BRANCH=${ZLIB_BRANCH:-master}
ZLIB_PATH=${ZLIB_PATH:-$INSTALL_PATH/zlib/$TARGET}
ZLIB_TESTS_PATH=${ZLIB_TESTS_PATH:-$INSTALL_PATH/zlib/tests/$TARGET}

TESTS_PATH=${TESTS_PATH:-$ROOT_PATH/tests/build/bin/}
TESTS_PACKAGE_NAME=${TESTS_PACKAGE_NAME:-$TOOLCHAIN_NAME-tests.tar.gz}

if [[ "$SYSTEM_TRIPLE" =~ apple ]]; then
    CCACHE_LIB_DIR=/opt/homebrew/opt/ccache/libexec
else
    CCACHE_LIB_DIR=/usr/lib/ccache
fi
TOOLCHAIN_CCACHE_LIB_DIR=$TOOLCHAIN_PATH/lib/ccache

if [[ -f $SOURCE_PATH/gcc/gcc/BASE-VER ]]; then
    GCC_VERSION=$(cat $SOURCE_PATH/gcc/gcc/BASE-VER)
elif [[ -d $TOOLCHAIN_PATH/lib/gcc ]]; then
    GCC_VERSION=$(find $TOOLCHAIN_PATH/lib/gcc -name "libstdc++*.dll")
    GCC_VERSION=$(dirname "$GCC_VERSION")
    GCC_VERSION=$(basename "$GCC_VERSION")
fi

DEBUG=${DEBUG:-0} # Enable debug build.
CCACHE=${CCACHE:-0} # Enable usage of ccache.
RUN_BOOTSTRAP=${RUN_BOOTSTRAP:-0} # Bootstrap dependencies during the build.
UPDATE_SOURCES=${UPDATE_SOURCES:-0} # Update source code repositories.
UPDATE_LIBRARIES=${UPDATE_LIBRARIES:-0} # Update also source code of tested libraries repositories.
FLAT_CLONE=${FLAT_CLONE:-1} # Whether the clone of source codes should be full or flat.
RESET_SOURCES=${RESET_SOURCES:-0} # Reset source code repositories before update.
REBASE_SOURCES=${REBASE_SOURCES:-0} # Together with the update, rebase repositories
                                    # to the baseline branches and push the result.
                                    # Unsupported when FLAT_CLONE=1.
RUN_CONFIG=${RUN_CONFIG:-0} # Run configuration step.
RUN_INSTALL=${RUN_INSTALL:-1} # Run installation step.
DELETE_BUILD=${DELETE_BUILD:-0} # Delete build folders after successful builds.

if [[ "$CCACHE" = 1 ]]; then
    PATH=$CCACHE_LIB_DIR:$TOOLCHAIN_CCACHE_LIB_DIR:$PATH
    export CCACHE_DIR=$CCACHE_DIR_PATH
fi
