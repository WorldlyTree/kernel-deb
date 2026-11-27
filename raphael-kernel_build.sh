#!/bin/bash
set -e  # 遇到错误立即退出

# 克隆指定版本的内核源码（上游分支名为 raphael-v<ver>.0，如 raphael-v7.3.0）
git clone https://github.com/GengWei1997/linux.git --branch raphael-v$1.0 --depth 1 linux

cd linux

# CONFIG_LTO_CLANG_THIN=y 需要 ld.lld，而 llvm.sh 只装 clang 不装 lld
command -v ld.lld-23 >/dev/null 2>&1 || sudo apt-get install -y lld-23

# 统一的内核 make 封装：ccache 存在时用 ccache 包裹 clang-23 加速重复编译
kmake() {
  if command -v ccache >/dev/null 2>&1; then
    make -j$(nproc) ARCH=arm64 LLVM=-23 CC="ccache clang-23" HOSTCC="ccache clang-23" "$@"
  else
    make -j$(nproc) ARCH=arm64 LLVM=-23 "$@"
  fi
}

# 生成内核配置：用分支自带的 raphael fragment（含 11 月新增的 EA8076/TFA9874/
# SMB1390/PM8150B charger 等驱动项；kernel-deb 里那份 raphael.config 停在 7-05，已过期）
kmake defconfig sm8150-xiaomi-raphael.config

# 编译内核
kmake deb-pkg

cd ..

# 重命名生成的 deb 包
IMAGE_DEB=$(ls -1 linux-image-*.deb 2>/dev/null | grep -v '\-dbg_' | head -n1)
HEADERS_DEB=$(ls -1 linux-headers-*.deb 2>/dev/null | head -n1)

if [ -n "$IMAGE_DEB" ]; then
  mv "$IMAGE_DEB" linux-image-xiaomi-raphael.deb
fi
if [ -n "$HEADERS_DEB" ]; then
  mv "$HEADERS_DEB" linux-headers-xiaomi-raphael.deb
fi

# 清理源码目录
rm -rf linux

# 构建 deb 包
dpkg-deb --build --root-owner-group firmware-xiaomi-raphael
dpkg-deb --build --root-owner-group alsa-xiaomi-raphael
