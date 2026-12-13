#!/usr/bin/env bash
set -euo pipefail

if [[ "$0" == */* ]]; then
	cd "${0%/*}/.."
fi

GODOT="${GODOT:-godot}"

bad_refs="$(grep -rn 'assets/pc_v2' godot/scripts --include='*.gd' | grep -v '^godot/scripts/AssetPaths\.gd:' || true)"
if [[ -n "$bad_refs" ]]; then
	printf 'ERROR: pc_v2 literal outside AssetPaths.gd:\n%s\n' "$bad_refs" >&2
	exit 1
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

cp godot/project.godot "$tmp/project.godot"
cp -R godot/scripts "$tmp/scripts"
cp tools/check_asset_paths.gd "$tmp/check_asset_paths.gd"
mkdir -p "$tmp/assets/pc_v3/stage_3d"
printf '[gd_resource type="Resource" format=3]\n' > "$tmp/assets/pc_v3/stage_3d/probe.tres"

tmp_path="$tmp"
if command -v cygpath >/dev/null 2>&1; then
	tmp_path="$(cygpath -m "$tmp")"
fi

out="$("$GODOT" --headless --path "$tmp_path" --script res://check_asset_paths.gd 2>&1)" || {
	printf '%s\n' "$out" >&2
	exit 1
}

if ! grep -q 'ASSET PATHS OK' <<<"$out"; then
	printf '%s\n' "$out" >&2
	exit 1
fi

echo "ASSET PATHS OK"
