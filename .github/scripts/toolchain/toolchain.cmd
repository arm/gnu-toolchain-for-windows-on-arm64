:: To activate the toolchain
:: <path>\toolchain.cmd --activate

@echo %* | findstr /C:"--activate " >nul  && (
  set "PATH=%~dp0\bin;%PATH%"
  echo The toolchain is activated
)
