#!/usr/bin/env bash
set -euo pipefail

ksu_type=$1
branch=${2:-}
case "$ksu_type" in
  None)
    # Standalone sources such as AOSPA may already reference an uninitialized
    # KernelSU submodule. Detach its build hooks without deleting source files.
    if [[ -f drivers/Kconfig ]]; then
      sed -i '/^[[:space:]]*source[[:space:]]*"drivers\/kernelsu\/Kconfig"[[:space:]]*$/d' drivers/Kconfig
    fi
    if [[ -f drivers/Makefile ]]; then
      sed -i '/^[[:space:]]*obj-\$(CONFIG_KSU)[[:space:]]*+=[[:space:]]*kernelsu\/[[:space:]]*$/d' drivers/Makefile
    fi
    exit 0
    ;;
  KernelSU-Official|KernelSU-Official-susfs)
    repository=https://github.com/tiann/KernelSU.git
    checkout=KernelSU
    branch=${branch:-main}
    ;;
  KernelSU-Next|KernelSU-Next-susfs)
    repository=https://github.com/pershoot/KernelSU-Next.git
    checkout=KernelSU-Next
    branch=${branch:-dev-susfs}
    ;;
  BakaSU|BakaSU-susfs)
    repository=https://github.com/Baka-SU/BakaSU.git
    checkout=KernelSU
    branch=${branch:-main}
    ;;
esac

# KernelSU version codes count commits; retain history for offline compilation.
git clone --branch "$branch" --single-branch "$repository" "$checkout"
if [[ $(git -C "$checkout" symbolic-ref --short HEAD) != "$branch" ]] ||
   ! git -C "$checkout" show-ref --verify --quiet "refs/remotes/origin/$branch"; then
  echo "Requested KernelSU branch does not exist: $branch" >&2
  exit 1
fi
commit=$(git -C "$checkout" rev-parse HEAD)
echo "KernelSU clone: $repository branch=$branch commit=$commit"
if [[ -n ${GITHUB_STEP_SUMMARY:-} ]]; then
  printf '\n### KernelSU clone\n- Type: %s\n- Branch: %s\n- Commit: %s\n' \
    "$ksu_type" "$branch" "$commit" >> "$GITHUB_STEP_SUMMARY"
fi
bash "$checkout/kernel/setup.sh" "$branch"
