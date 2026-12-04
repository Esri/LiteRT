#!/usr/bin/env bash
set -ex

rm -rf build_arm64 build_x64
rm -rf install
rm -f litert-*.zip

LITERT_VERSION=2.3.0
GENERATOR="Visual Studio 18 2026"
TOOLSET="version=14.50.35717"
TARGET_SDK="10.0.19041.0"
PATH="/c/rtc/cmake/4.2.1/bin:${PATH}"

# The following section is temporary since LiteRT didn't support CMake on Windows until version 2.4.0. Instead, copy
# headers from a different build and copy prebuilds of the library to get around this limitation. CMake can eventually
# be used.
mkdir install
cd install
curl --output litert-2.3.0.zip https://runtime-zip.esri.com/userContent/apps-archive/archive/local_system_setup/runtimecore/linux/litert-2.3.0.zip
unzip litert-2.3.0.zip && rm litert-2.3.0.zip
rm 2.3.0/arm64/bin/* 2.3.0/arm64/lib/* 2.3.0/x64/bin/* 2.3.0/x64/lib/*
curl https://storage.googleapis.com/litert/binaries/2.3.0/windows_x86_64/libLiteRt.dll --output 2.3.0/x64/lib/libLiteRt.dll
# Windows arm binaries didn't exist for 2.3.0 so just copy 2.4.0
curl https://storage.googleapis.com/litert/binaries/2.4.0/windows_arm64/libLiteRt.dll --output 2.3.0/arm64/lib/libLiteRt.dll

# For unknown reasons, the lib files is not produced by the prebuilt binaries, so manually generate them using dumpbin
# and lib by creating an exports file, parsing that to create a def file and then generating the lib. Inspired by
# https://gist.github.com/ksophocleous/38bc2e77c313cf2e9a10cc33b9b85d6c
echo '"C:/Program Files/Microsoft Visual Studio/18/Professional/VC/Auxiliary/Build/vcvarsall.bat" x64 && ^' > 'tmp.bat'
echo 'dumpbin /EXPORTS 2.3.0/arm64/lib/libLiteRt.dll > arm64.exports && ^' >> 'tmp.bat'
echo 'dumpbin /EXPORTS 2.3.0/x64/lib/libLiteRt.dll > x64.exports' >> 'tmp.bat'
./tmp.bat

echo -e "LIBRARY libLiteRt.dll\nEXPORTS" > arm64.def
tail -n +19 arm64.exports | awk '{ $1=""; $2=""; $3=""; print $0 }' | sed -r 's/\s*(.*?)\s*$/\1/' | sed '/^$/d' >> arm64.def
echo -e "LIBRARY libLiteRt.dll\nEXPORTS" > x64.def
tail -n +19 x64.exports | awk '{ $1=""; $2=""; $3=""; print $0 }' | sed -r 's/\s*(.*?)\s*$/\1/' | sed '/^$/d' >> x64.def

echo '"C:/Program Files/Microsoft Visual Studio/18/Professional/VC/Auxiliary/Build/vcvarsall.bat" x64 && ^' > 'tmp.bat'
echo 'lib /def:arm64.def /out:2.3.0/arm64/lib/libLiteRt.lib /machine:arm64 && ^' >> 'tmp.bat'
echo 'lib /def:x64.def /out:2.3.0/x64/lib/libLiteRt.lib /machine:x64' >> 'tmp.bat'
./tmp.bat

rm tmp.bat *.exports *.def
cd ..

# cmake -S ../litert -B build_arm64 \
#   -G "${GENERATOR}" \
#   -T "${TOOLSET}" \
#   -A ARM64 \
#   -DCMAKE_SYSTEM_PROCESSOR=ARM64 \
#   -DCMAKE_SYSTEM_VERSION=${TARGET_SDK} \
#   -DCMAKE_INSTALL_PREFIX=install/${LITERT_VERSION}/arm64 \
#   \
#   -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
#   \
#   -DLITERT_ENABLE_GPU=OFF \
#   -DLITERT_ENABLE_NPU=OFF \
#   -DLITERT_ENABLE_QUALCOMM=OFF \
#   -DLITERT_ENABLE_SAMSUNG=OFF
# cmake --build build_arm64 --config Release --target INSTALL

# cmake -S ../litert -B build_x64 \
#   -G "${GENERATOR}" \
#   -T "${TOOLSET}" \
#   -A x64 \
#   -DCMAKE_SYSTEM_PROCESSOR=x64 \
#   -DCMAKE_SYSTEM_VERSION=${TARGET_SDK} \
#   -DCMAKE_INSTALL_PREFIX=install/${LITERT_VERSION}/x64 \
#   \
#   -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
#   \
#   -DLITERT_ENABLE_GPU=OFF \
#   -DLITERT_ENABLE_NPU=OFF \
#   -DLITERT_ENABLE_QUALCOMM=OFF \
#   -DLITERT_ENABLE_SAMSUNG=OFF
# cmake --build build_x64 --config Release --target INSTALL

cd install
powershell.exe Compress-Archive ${LITERT_VERSION} ../litert-${LITERT_VERSION}.zip
