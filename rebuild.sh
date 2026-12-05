#!/usr/bin/env bash
set -euo pipefail

IMAGE_NAME="${IMAGE_NAME:-nmiquan/sbx-llm-wiki-template}"
TAG="${TAG:-$(date +%Y-%m-%d)}"
# A local run publishes one leg: the sandbox host is the Mac. A sandbox has no
# CPU emulation, so a single-arch image is unusable on the other arch. CI sets
# PLATFORMS=linux/amd64,linux/arm64, and the platform check at the end fails
# when a leg is missing from the published index.
PLATFORMS="${PLATFORMS:-linux/arm64}"
FULL_IMAGE="${IMAGE_NAME}:${TAG}"
LATEST_IMAGE="${IMAGE_NAME}:latest"
BUILDER="${BUILDER:-sbx-multiarch}"

if ! docker info > /dev/null 2>&1; then
  echo "==> Authenticating with Docker Hub"
  if [ -z "${DOCKERHUB_USERNAME:-}" ] || [ -z "${DOCKERHUB_TOKEN:-}" ]; then
    echo "Error: DOCKERHUB_USERNAME and DOCKERHUB_TOKEN env vars not set"
    echo "Set them or run: docker login"
    exit 1
  fi
  echo "${DOCKERHUB_TOKEN}" | docker login -u "${DOCKERHUB_USERNAME}" --password-stdin
fi

# Multi-platform builds need a container-driver builder; the plain "default"
# builder cannot build for foreign platforms.
builder_driver="$(docker buildx inspect 2>/dev/null | sed -n 's/^Driver:[[:space:]]*//p' | head -1)"
if [ "${builder_driver}" = "docker-container" ]; then
  echo "==> Using current buildx builder (docker-container)"
else
  if ! docker buildx inspect "${BUILDER}" > /dev/null 2>&1; then
    echo "==> Creating buildx builder ${BUILDER}"
    docker buildx create --name "${BUILDER}" --driver docker-container --use
  else
    docker buildx use "${BUILDER}"
  fi
fi
docker buildx inspect --bootstrap > /dev/null

echo "==> Building ${FULL_IMAGE} for the local arch (verify + scan)"
# Single-platform --load build: the same Dockerfile steps, built for whichever
# arch runs this script (arm64 on the Mac, amd64 on a CI runner), so the result
# can be run and scanned. --load cannot carry a multi-platform build, so this
# line must not take PLATFORMS.
docker buildx build --load -t "${FULL_IMAGE}" .

echo "==> Verifying pi runs"
docker run --rm "${FULL_IMAGE}" pi --version

echo "==> Scanning for critical/high CVEs"
docker scout cves "${FULL_IMAGE}" --only-severity critical,high --ignore-base

echo "==> Pushing ${FULL_IMAGE} for ${PLATFORMS}"
docker buildx build --platform "${PLATFORMS}" \
  -t "${FULL_IMAGE}" -t "${LATEST_IMAGE}" --push .

echo "==> Verifying every platform was published"
# An index carries .Manifest.Manifests. A single-platform push can land as a
# plain manifest with no index at all, so the format prints nothing; that is
# only acceptable when one platform was requested.
published="$(docker buildx imagetools inspect \
  --format '{{range .Manifest.Manifests}}{{println .Platform.OS "/" .Platform.Architecture}}{{end}}' \
  "${LATEST_IMAGE}" 2>/dev/null | tr -d ' ' | grep '^linux/' || true)"
if [ -z "${published}" ]; then
  case "${PLATFORMS}" in
    *,*) ;;
    *) echo "    note: plain manifest, no index; accepting ${PLATFORMS}"
       published="${PLATFORMS}";;
  esac
fi
missing=0
for platform in ${PLATFORMS//,/ }; do
  if printf '%s\n' "${published}" | grep -qx "${platform}"; then
    echo "    ok: ${platform}"
  else
    echo "    MISSING: ${platform}"
    missing=1
  fi
done
if [ "${missing}" -ne 0 ]; then
  echo "Error: ${LATEST_IMAGE} is missing a platform (see above)"
  echo "       A single-arch tag breaks sandboxes on the other arch."
  exit 1
fi

echo "==> Done. Update your kit's spec.yaml to pin:"
echo "    image: ${FULL_IMAGE}"
