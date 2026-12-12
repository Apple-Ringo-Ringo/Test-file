#!/bin/sh
# CI用: BeeWare Python.xcframework と yt-dlp 一式をステージングする。
# 生成物 (vendor/, python/, app_packages/) は .gitignore 対象。
set -eu

PY_VERSION="3.13"
BEEWARE_TAG="3.13-b19"
BEEWARE_FILE="Python-3.13-iOS-support.b19.tar.gz"
BEEWARE_SHA256="f1d27dc103e12726381d23e564dca490ebd5ded1ef3d207dce8cdd2deff1dbb7"
BEEWARE_URL="https://github.com/beeware/Python-Apple-support/releases/download/${BEEWARE_TAG}/${BEEWARE_FILE}"

cd "$(dirname "$0")/.."

if [ ! -d vendor/Python.xcframework ]; then
    mkdir -p vendor
    curl -fL -o "/tmp/${BEEWARE_FILE}" "$BEEWARE_URL"
    echo "${BEEWARE_SHA256}  /tmp/${BEEWARE_FILE}" | shasum -a 256 -c -
    tar -xzof "/tmp/${BEEWARE_FILE}" -C vendor
fi

# 標準ライブラリ (純Python) + arm64用 lib-dynload を python/lib/python3.13 へ
rm -rf python
mkdir -p "python/lib"
cp -R "vendor/Python.xcframework/lib/python${PY_VERSION}" "python/lib/python${PY_VERSION}"
cp -R "vendor/Python.xcframework/ios-arm64/lib-arm64/python${PY_VERSION}/lib-dynload" \
      "python/lib/python${PY_VERSION}/lib-dynload"
cp "vendor/Python.xcframework/ios-arm64/lib-arm64/python${PY_VERSION}/_sysconfigdata__ios_arm64-iphoneos.py" \
   "python/lib/python${PY_VERSION}/"
# 不要なものを削ってIPAを軽くする
rm -rf "python/lib/python${PY_VERSION}/test" \
       "python/lib/python${PY_VERSION}/idlelib" \
       "python/lib/python${PY_VERSION}/tkinter" \
       "python/lib/python${PY_VERSION}/turtledemo" \
       "python/lib/python${PY_VERSION}/ensurepip" \
       "python/lib/python${PY_VERSION}/lib2to3"
find python -name "__pycache__" -type d -prune -exec rm -rf {} +

# yt-dlp 本体 (純Python wheel) を app_packages へ
rm -rf app_packages /tmp/wheels
mkdir -p app_packages /tmp/wheels
python3 -m pip download --no-deps --only-binary=:all: -d /tmp/wheels \
    yt-dlp yt-dlp-ejs certifi
for wheel in /tmp/wheels/*.whl; do
    python3 -m zipfile -e "$wheel" app_packages
done
find app_packages -name "__pycache__" -type d -prune -exec rm -rf {} +

echo "Staged: $(du -sh python app_packages vendor/Python.xcframework | tr '\n' ' ')"
ls app_packages | head
