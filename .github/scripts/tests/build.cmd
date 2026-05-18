echo on
setlocal
call %TOOLCHAIN_PATH%\toolchain.cmd --activate || exit /b

cd tests

echo "::group::Configure AArch64 Tests"
    rmdir /S /Q build
    cmake -S . ^
      -G "MinGW Makefiles" ^
      -B build ^
      -DCMAKE_TOOLCHAIN_FILE=..\.github\cmake\aarch64-w64-mingw32.cmake ^
      -DUPSTREAM_VALIDATION=1 ^
    || exit /b
echo "::endgroup::"

echo "::group::Build AArch64 tests"
    cmake --build build || exit /b
echo "::endgroup::"

endlocal
