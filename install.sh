#!/usr/bin/env sh
set -eu

REPO="${LEECH_REPO:-keyurbodar/leech}"
VERSION="${LEECH_VERSION:-latest}"
INSTALL_DIR="${LEECH_INSTALL_DIR:-$HOME/.local/bin}"
CONFIG_DIR="${LEECH_CONFIG_DIR:-$HOME/.config/leech}"

OS="$(uname -s)"
ARCH="$(uname -m)"

case "$OS" in
  Linux) OS_TAG="linux" ;;
  *)
    echo "Unsupported OS: $OS (prebuilt binaries currently support Linux x86_64)." >&2
    exit 1
    ;;
esac

case "$ARCH" in
  x86_64|amd64) ARCH_TAG="x86_64" ;;
  *)
    echo "Unsupported architecture: $ARCH (prebuilt binaries currently support Linux x86_64)." >&2
    exit 1
    ;;
esac

ASSET="leech-${OS_TAG}-${ARCH_TAG}.tar.gz"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "Downloading ${ASSET} from ${REPO} (${VERSION})..."
if [ -n "${GITHUB_TOKEN:-}" ]; then
  # Authenticated download (works for private repos too)
  if [ "$VERSION" = "latest" ]; then
    REL_API="https://api.github.com/repos/${REPO}/releases/latest"
  else
    REL_API="https://api.github.com/repos/${REPO}/releases/tags/${VERSION}"
  fi
  REL_JSON="$(curl -fsSL --connect-timeout 15 -H "Authorization: Bearer ${GITHUB_TOKEN}" "$REL_API")"
  ASSET_ID="$(printf '%s' "$REL_JSON" | tr ',' '\n' | grep -B 3 "\"name\"[[:space:]]*:[[:space:]]*\"${ASSET}\"" | grep '"id"' | head -n 1 | sed 's/[^0-9]//g')"
  SUM_ID="$(printf '%s' "$REL_JSON" | tr ',' '\n' | grep -B 3 '"name"[[:space:]]*:[[:space:]]*"SHA256SUMS.txt"' | grep '"id"' | head -n 1 | sed 's/[^0-9]//g')"
  curl -fsSL --connect-timeout 15 -H "Authorization: Bearer ${GITHUB_TOKEN}" -H "Accept: application/octet-stream" "https://api.github.com/repos/${REPO}/releases/assets/${ASSET_ID}" -o "${TMP_DIR}/${ASSET}"
  curl -fsSL --connect-timeout 15 -H "Authorization: Bearer ${GITHUB_TOKEN}" -H "Accept: application/octet-stream" "https://api.github.com/repos/${REPO}/releases/assets/${SUM_ID}" -o "${TMP_DIR}/SHA256SUMS.txt"
else
  if [ "$VERSION" = "latest" ]; then
    BASE_URL="https://github.com/${REPO}/releases/latest/download"
  else
    BASE_URL="https://github.com/${REPO}/releases/download/${VERSION}"
  fi
  curl -fsSL --connect-timeout 15 --retry 2 "${BASE_URL}/${ASSET}" -o "${TMP_DIR}/${ASSET}"
  curl -fsSL --connect-timeout 15 --retry 2 "${BASE_URL}/SHA256SUMS.txt" -o "${TMP_DIR}/SHA256SUMS.txt"
fi

if command -v sha256sum >/dev/null 2>&1; then
  (cd "$TMP_DIR" && grep " ${ASSET}\$" SHA256SUMS.txt | sha256sum -c - >/dev/null)
elif command -v shasum >/dev/null 2>&1; then
  (cd "$TMP_DIR" && grep " ${ASSET}\$" SHA256SUMS.txt | shasum -a 256 -c - >/dev/null)
fi

tar -xzf "${TMP_DIR}/${ASSET}" -C "$TMP_DIR"
mkdir -p "$INSTALL_DIR" "$CONFIG_DIR"
install -m 0755 "${TMP_DIR}/leech" "${INSTALL_DIR}/leech"

echo "Installed leech to ${INSTALL_DIR}/leech"
echo "Config directory: ${CONFIG_DIR}"
case ":$PATH:" in
  *":${INSTALL_DIR}:"*) ;;
  *)
    echo "Add ${INSTALL_DIR} to your PATH:"
    echo "  export PATH=\"${INSTALL_DIR}:\$PATH\""
    ;;
esac
echo "Run 'leech --help' to get started."
