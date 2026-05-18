echo on
setlocal
call %TOOLCHAIN_PATH%\toolchain.cmd --activate || exit /b

echo "::group::Execute AArch64 tests"
    tests\build\bin\aarch64-mingw-tests.exe || exit /b
echo "::endgroup::"
endlocal