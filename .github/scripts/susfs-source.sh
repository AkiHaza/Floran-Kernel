#!/usr/bin/env bash
# Source this helper from the kernel root.

prepare_susfs_source() {
  local dev=${1:-false} commit
  SUSFS_KMI=android14-6.1
  SUSFS_BRANCH="gki-${SUSFS_KMI}"
  if [[ $dev == true ]]; then
    SUSFS_BRANCH="${SUSFS_BRANCH}-dev"
  fi

  git clone --depth=1 --single-branch --branch "$SUSFS_BRANCH" \
    https://gitlab.com/simonpunk/susfs4ksu.git susfs || return 1
  # Dev branches keep the stable KMI patch filename.
  SUSFS_PATCH="susfs/kernel_patches/50_add_susfs_in_gki-${SUSFS_KMI}.patch"
  commit=$(git -C susfs rev-parse HEAD) || return 1
  echo "SUSFS source: KMI=$SUSFS_KMI branch=$SUSFS_BRANCH commit=$commit"
  if [[ -n ${GITHUB_STEP_SUMMARY:-} ]]; then
    printf '\n### SUSFS source\n- KMI: %s\n- Branch: %s\n- Commit: %s\n' \
      "$SUSFS_KMI" "$SUSFS_BRANCH" "$commit" >> "$GITHUB_STEP_SUMMARY"
  fi
}
