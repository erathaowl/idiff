@echo off
setlocal
set "PATH=C:\msvc\bin\Hostx64\x64;C:\kits\bin\%SDK%\x64;C:\crt;C:\cmake\bin;C:\git\cmd;C:\src\build-win-tools;C:\vcpkg_installed\x64-windows\bin;%PATH%"
set "INCLUDE=C:\msvc\include;C:\kits\Include\%SDK%\ucrt;C:\kits\Include\%SDK%\shared;C:\kits\Include\%SDK%\um;C:\kits\Include\%SDK%\winrt"
set "LIB=C:\msvc\lib\x64;C:\kits\Lib\%SDK%\ucrt\x64;C:\kits\Lib\%SDK%\um\x64"
set "PKG_CONFIG_PATH=C:\vcpkg_installed\x64-windows\lib\pkgconfig"
ninja --version || exit /b 1
ffmpeg -version || exit /b 1
cmake -S . -B build-windows -G Ninja -DCMAKE_BUILD_TYPE=Release ^
    -DIDIFF_VERSION=%VERSION% -DCMAKE_TOOLCHAIN_FILE=C:/vcpkg/scripts/buildsystems/vcpkg.cmake ^
    -DVCPKG_TARGET_TRIPLET=x64-windows -DVCPKG_INSTALLED_DIR=C:/vcpkg_installed ^
    -DPKG_CONFIG_EXECUTABLE=C:/vcpkg_installed/x64-windows/tools/pkgconf/pkgconf.exe ^
    -DVCPKG_MANIFEST_MODE=OFF -DIDIFF_WITH_FFMPEG=ON -DIDIFF_BUILD_TESTS=ON || exit /b 1
cmake --build build-windows --parallel 4 || exit /b 1
ctest --test-dir build-windows --no-tests=error --output-on-failure || exit /b 1
cmake --build build-windows --target idiff_package || exit /b 1
