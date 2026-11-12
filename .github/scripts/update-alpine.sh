#!/usr/bin/env bash
set -euo pipefail

ALPINE_CDN_URL="https://dl-cdn.alpinelinux.org/alpine"
ARCH="x86_64"
TMP_DIR=$(mktemp -d)
trap 'rm -rf "${TMP_DIR}"' EXIT

# Published stable branches (e.g. v3.24), newest first.
# (Not using aports' git tags: the GitHub API is paginated and its
# lexicographic ordering picks the wrong "latest" tag.)
BRANCHES=$(curl -fsSL "${ALPINE_CDN_URL}/" | grep -oE 'href="v[0-9]+\.[0-9]+/"' | sed -e 's|href="||; s|/||; s|"$||' | sort -uVr)

if [ -z "${BRANCHES}" ]; then
  echo "Could not list Alpine branches from ${ALPINE_CDN_URL} - aborting." >&2
  exit 1
fi

# Use the newest branch that actually serves a community repository index:
# this Dockerfile installs all of its php* packages from community, which
# lags behind main on freshly cut branches.
LATEST_BRANCH=""
for BRANCH in ${BRANCHES}; do
  if curl -fsSL -o /dev/null "${ALPINE_CDN_URL}/${BRANCH}/community/${ARCH}/APKINDEX.tar.gz"; then
    LATEST_BRANCH="${BRANCH}"
    break
  fi
done

if [ -z "${LATEST_BRANCH}" ]; then
  echo "No Alpine branch with a ${ARCH} community repository found - aborting." >&2
  exit 1
fi

# Resolve the exact patch release (e.g. 3.24.4) from alpine-base
# in the main repository index.
curl -fsSL "${ALPINE_CDN_URL}/${LATEST_BRANCH}/main/${ARCH}/APKINDEX.tar.gz" -o "${TMP_DIR}/apkindex.tgz"
tar xOzf "${TMP_DIR}/apkindex.tgz" APKINDEX > "${TMP_DIR}/apkindex"
LAST_VERSION=$(awk -F: '/^P:alpine-base$/ {found = 1; next} found && /^V:/ {print $2; exit}' "${TMP_DIR}/apkindex")
LAST_VERSION="${LAST_VERSION%%-r*}"

echo "Latest stable Alpine Linux version: ${LAST_VERSION}"

# Never commit a malformed version (empty index, CDN hiccup, ...).
if [[ ! "${LAST_VERSION}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "Refusing to update: invalid Alpine version '${LAST_VERSION}'" >&2
  exit 1
fi

# Never downgrade the pinned base image.
CURRENT_VERSION=$(sed -n 's|^FROM alpine:||p' Dockerfile_alpine | head -n1)
if [[ -n "${CURRENT_VERSION}" && "${CURRENT_VERSION}" != "${LAST_VERSION}" ]]; then
  OLDEST=$(printf '%s\n%s\n' "${CURRENT_VERSION}" "${LAST_VERSION}" | sort -V | head -n1)
  if [ "${OLDEST}" = "${LAST_VERSION}" ]; then
    echo "Current base (${CURRENT_VERSION}) is newer than latest stable (${LAST_VERSION}) - skipping."
    exit 0
  fi
fi

sed -i -e "s|^FROM alpine:.*|FROM alpine:${LAST_VERSION}|" Dockerfile_alpine

if [ -z "$(git status --porcelain)" ]; then
  # Working directory clean
  echo "No new version available!"
else
  # Uncommitted changes
  git commit -a -m "rebased to Alpine Linux version: ${LAST_VERSION}"
  git push
fi
