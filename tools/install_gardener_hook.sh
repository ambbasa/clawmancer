#!/usr/bin/env bash
set -euo pipefail

HOOK_PATH=".git/hooks/pre-commit"
cat << 'EOF' > "$HOOK_PATH"
#!/usr/bin/env bash
set -euo pipefail
echo "[Gardener Gate] Running 12 anti-weed checks..."
python3 tools/verify_clawmancer.py
EOF
chmod +x "$HOOK_PATH"
echo "Installed pre-commit Gardener Gate at $HOOK_PATH"
