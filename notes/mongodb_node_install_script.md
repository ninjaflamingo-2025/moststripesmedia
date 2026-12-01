# Linux Guest Environment Setup (Node.js & MongoDB)

This guide sets up **Node.js v26.14.0**, **MongoDB Server 9.0.8**, and **MongoDB Shell (mongosh) 2.14.3** inside a restricted Linux guest session without requiring `sudo`.

## Directory Structure Created

```text
/tmp/guest-<GUEST_ID>/Bureau/dev/
├── node/               # Node.js binaries and npm
└── mng/                # MongoDB Server & mongosh binaries
    └── data/
        └── db/         # MongoDB database storage
```

## 1. Create the Setup Script

Copy and paste this entire block into your terminal to generate `setup-dev.sh`:

```bash
cat << 'EOF' > setup-dev.sh
#!/usr/bin/env bash
set -e

# 1. Prompt user for guest ID
read -rp "Enter your current guest ID (the part after /tmp/guest-): " GUEST_ID

if [ -z "\$GUEST_ID" ]; then
    echo "Error: Guest ID cannot be empty."
    exit 1
fi

BASE_DIR="/tmp/guest-\${GUEST_ID}/Bureau/dev"
NODE_DIR="\${BASE_DIR}/node"
MNG_DIR="\${BASE_DIR}/mng"
DB_DIR="\${MNG_DIR}/data/db"

# 2. Create folder structure
echo "Creating directories under \${BASE_DIR}..."
mkdir -p "\$NODE_DIR" "\(MNG_DIR" "\)DB_DIR"

# 3. Download and extract Node.js
NODE_URL="https://nodejs.org"
NODE_ARCHIVE="/tmp/node-v26.14.0-linux-x64.tar.xz"

echo "Downloading Node.js..."
curl -fL "\(NODE_URL" -o "\)NODE_ARCHIVE"
echo "Extracting Node.js into \${NODE_DIR}..."
tar -xJf "\(NODE_ARCHIVE" -C "\)NODE_DIR" --strip-components=1
rm -f "\$NODE_ARCHIVE"

# 4. Download and extract MongoDB Server (.rpm) without sudo
MNG_URL="https://mongodb.org"
MNG_RPM="/tmp/mongodb-org-server.rpm"

echo "Downloading MongoDB Server..."
curl -fL "\(MNG_URL" -o "\)MNG_RPM"
echo "Extracting MongoDB Server into \${MNG_DIR}..."

if command -v rpm2cpio >/dev/null 2>&1 && command -v cpio >/dev/null 2>&1; then
    (cd "\(MNG_DIR" && rpm2cpio "\)MNG_RPM" | cpio -idmv >/dev/null 2>&1)
elif command -v bsdtar >/dev/null 2>&1; then
    bsdtar -xf "\(MNG_RPM" -C "\)MNG_DIR"
else
    echo "Error: Neither 'rpm2cpio' nor 'bsdtar' is installed to extract the .rpm file without sudo."
    echo "Consider using the official MongoDB .tgz tarball instead."
    exit 1
fi
rm -f "\$MNG_RPM"

# 5. Download and extract MongoDB Shell (.deb) without sudo
MONGOSH_URL="https://mongodb.com"
MONGOSH_DEB="/tmp/mongodb-mongosh.deb"

echo "Downloading MongoDB Shell (mongosh)..."
curl -fL "\(MONGOSH_URL" -o "\)MONGOSH_DEB"
echo "Extracting MongoDB Shell into \${MNG_DIR}..."
dpkg-deb -x "\(MONGOSH_DEB" "\)MONGOSH_DIR"
rm -f "\$MONGOSH_DEB"

# 6. Configure PATH
NODE_BIN="\${NODE_DIR}/bin"
MNG_BIN="\${MNG_DIR}/usr/bin"
PATH_EXPORT="export PATH=\"\({NODE_BIN}:\){MNG_BIN}:\$PATH\""

export PATH="\${NODE_BIN}:\({MNG_BIN}:\)PATH"

if [ -f "\$HOME/.bashrc" ] && ! grep -Fxq "\(PATH_EXPORT" "\)HOME/.bashrc"; then
    echo "\(PATH_EXPORT" >> "\)HOME/.bashrc"
    echo "Added Node and MongoDB paths to ~/.bashrc"
fi

# 7. Start MongoDB daemon in the background
MNG_LOG="\${MNG_DIR}/mongod.log"
echo "Starting mongod in the background..."
mongod --dbpath "\(DB_DIR" --logpath "\)MNG_LOG" --fork

echo ""
echo "Setup complete!"
echo "Node version: \$(node -v)"
echo "Mongosh version: \$(mongosh --version)"
echo "MongoDB is running with dbpath: \${DB_DIR}"
echo "Run 'source ~/.bashrc' to update your current terminal PATH."
EOF
```

## 2. Run the Script

```bash
chmod +x setup-dev.sh && ./setup-dev.sh
```

Once finished, refresh your terminal `PATH`:

```bash
source ~/.bashrc
```
