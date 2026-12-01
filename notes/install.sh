#!/usr/bin/env bash
set -e

# 1. Prompt user for guest ID
read -rp "Enter your current guest ID (the part after /tmp/guest-): " GUEST_ID

if [ -z "${GUEST_ID}" ]; then
    echo "Error: Guest ID cannot be empty."
    exit 1
fi

BASE_DIR="/tmp/guest-${GUEST_ID}/Bureau/dev"
NODE_DIR="${BASE_DIR}/node"
MNG_DIR="${BASE_DIR}/mng"
DB_DIR="${MNG_DIR}/data/db"

# 2. Create folder structure
echo "Creating directories under ${BASE_DIR}..."
mkdir -p "${NODE_DIR}" "${MNG_DIR}" "${DB_DIR}"

# 3. Download and extract Node.js v26.14.0
NODE_URL="https://nodejs.org/dist/v26.14.0/node-v26.14.0-linux-x64.tar.xz"
NODE_ARCHIVE="/tmp/node-v26.14.0-linux-x64.tar.xz"



echo "Downloading Node.js..."
curl -fL "${NODE_URL}" -o "${NODE_ARCHIVE}"
echo "Extracting Node.js into ${NODE_DIR}..."
tar -xJf "${NODE_ARCHIVE}" -C "${NODE_DIR}" --strip-components=1
rm -f "${NODE_ARCHIVE}"

# 4. Download and extract MongoDB Search in Community (mongot) 1.79.1 (.tgz)
MNG_URL="https://downloads.mongodb.org/mongodb-search-community/1.79.1/mongot_community_1.79.1_linux_x86_64.tgz"
MNG_ARCHIVE="/tmp/mongot_community_1.79.1_linux_x86_64.tgz"

echo "Downloading MongoDB Search in Community..."
curl -fL "${MNG_URL}" -o "${MNG_ARCHIVE}"
echo "Extracting into ${MNG_DIR}..."
tar -xzf "${MNG_ARCHIVE}" -C "${MNG_DIR}" --strip-components=1
rm -f "${MNG_ARCHIVE}"

# 5. Download and extract MongoDB Shell 2.14.3 (.deb) without sudo
MONGOSH_URL="https://downloads.mongodb.com/compass/mongodb-mongosh_2.14.3_amd64.deb"
MONGOSH_DEB="/tmp/mongodb-mongosh_2.14.3_amd64.deb"

echo "Downloading MongoDB Shell (mongosh)..."
curl -fL "${MONGOSH_URL}" -o "${MONGOSH_DEB}"
echo "Extracting MongoDB Shell into ${MNG_DIR}..."
dpkg-deb -x "${MONGOSH_DEB}" "${MNG_DIR}"
rm -f "${MONGOSH_DEB}"

# 6. Configure PATH
NODE_BIN="${NODE_DIR}/bin"
MNG_BIN="${MNG_DIR}/usr/bin"
PATH_EXPORT="export PATH=\"${NODE_BIN}:${MNG_BIN}:\$PATH\""

export PATH="${NODE_BIN}:${MNG_BIN}:$PATH"

if [ -f "$HOME/.bashrc" ] && ! grep -Fxq "$PATH_EXPORT" "$HOME/.bashrc"; then
    echo "$PATH_EXPORT" >> "$HOME/.bashrc"
    echo "Added Node and MongoDB paths to ~/.bashrc"
fi

# 7. Start MongoDB daemon in the background
MNG_LOG="${MNG_DIR}/mongod.log"
echo "Starting mongod in the background..."
mongod --dbpath "${DB_DIR}" --logpath "${MNG_LOG}" --fork

echo ""
echo "Setup complete!"
echo "Node version: $(node -v)"
echo "Mongosh version: $(mongosh --version)"
echo "MongoDB is running with dbpath: ${DB_DIR}"
echo "Run 'source ~/.bashrc' to update your current terminal PATH."

