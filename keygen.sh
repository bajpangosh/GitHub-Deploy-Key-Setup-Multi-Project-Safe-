#!/usr/bin/env bash
set -e

echo "=== GitHub Deploy Key Setup (Multi-Project Safe) ==="
echo

# ---------- Ask project name ----------
read -rp "Enter project name (e.g. revenue-calculator): " PROJECT_NAME

if [ -z "$PROJECT_NAME" ]; then
  echo "❌ Project name cannot be empty"
  exit 1
fi

# ---------- Paths ----------
SSH_DIR="$HOME/.ssh"
KEY_NAME="github-deploy-${PROJECT_NAME}"
PRIVATE_KEY="${SSH_DIR}/${KEY_NAME}"
PUBLIC_KEY="${PRIVATE_KEY}.pub"
SSH_CONFIG="${SSH_DIR}/config"
HOST_ALIAS="github-${PROJECT_NAME}"

mkdir -p "$SSH_DIR"
chmod 700 "$SSH_DIR"

# ---------- Generate deploy key ----------
if [ ! -f "$PRIVATE_KEY" ]; then
  echo "🔑 Generating deploy key..."
  ssh-keygen -t ed25519 \
    -C "github-deploy-key:${PROJECT_NAME}" \
    -f "$PRIVATE_KEY" \
    -N ""
else
  echo "ℹ️ Deploy key already exists"
fi

chmod 600 "$PRIVATE_KEY"
chmod 644 "$PUBLIC_KEY"

# ---------- SSH config ----------
touch "$SSH_CONFIG"
chmod 600 "$SSH_CONFIG"

# Add global GitHub safety rule (once)
if ! grep -q "^Host github.com$" "$SSH_CONFIG"; then
  echo "🛡 Adding global GitHub safety rule..."
  cat >> "$SSH_CONFIG" <<'EOF'

# Global GitHub safety rule (prevents wrong key usage)
Host github.com
  User git
  IdentitiesOnly yes
EOF
else
  echo "ℹ️ Global GitHub rule already exists"
fi

# Add project alias
if ! grep -q "^Host ${HOST_ALIAS}$" "$SSH_CONFIG"; then
  echo "⚙️ Adding SSH alias for project..."
  cat >> "$SSH_CONFIG" <<EOF

# GitHub deploy key for ${PROJECT_NAME}
Host ${HOST_ALIAS}
  HostName github.com
  User git
  IdentityFile ${PRIVATE_KEY}
  IdentitiesOnly yes
EOF
else
  echo "ℹ️ SSH alias already exists"
fi

# ---------- Show public key ----------
echo
echo "📌 Add this PUBLIC key to GitHub:"
echo "Repo → Settings → Deploy Keys → Add key"
echo "------------------------------------------------------------"
cat "$PUBLIC_KEY"
echo "------------------------------------------------------------"

# ---------- Test connection ----------
echo
echo "🔐 Testing GitHub SSH connection..."
ssh -T git@${HOST_ALIAS} || true

# ---------- Final instructions ----------
echo
echo "✅ Setup completed successfully"
echo
echo "📦 Clone using THIS command:"
echo "git clone git@${HOST_ALIAS}:OWNER/REPO.git"
echo
echo "❌ Do NOT use:"
echo "git clone git@github.com:OWNER/REPO.git"
echo
echo "=============================================="
