#!/usr/bin/env bash
set -euo pipefail

ksu_type=$1
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
source "$script_dir/susfs-source.sh"
prepare_susfs_source "${SUSFS_DEV:-false}"

if [[ $ksu_type == KernelSU-Official-susfs ]]; then
  ksu_root=$(git -C drivers/kernelsu rev-parse --show-toplevel)
  git -C "$ksu_root" apply "$PWD/susfs/kernel_patches/KernelSU/10_enable_susfs_for_ksu.patch"
fi

cp susfs/kernel_patches/fs/* fs/
cp susfs/kernel_patches/include/linux/* include/linux/
python3 "$script_dir/apply-susfs-kernel.py" "$SUSFS_PATCH"
git apply "$script_dir/../../patch/susfs-optional-helpers.patch" || true
