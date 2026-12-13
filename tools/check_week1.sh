#!/usr/bin/env bash
set -euo pipefail

if [[ "$0" == */* ]]; then
	cd "${0%/*}/.."
fi

fail=0

hits_a="$(grep -rnE '골판지|종이|접기|오리가미|색종이|풀칠|아교|가위|테이프|판지|겹|덧접|전개도|화지|커팅매트|도면|공방' godot/scripts --include='*.gd' || true)"
if [[ -n "$hits_a" ]]; then
	printf '%s\n' "$hits_a"
	fail=1
fi

hits_b="$(grep -rnE '룬|퀘스트|뽑기 공방|별보석|별 보석|별사탕|정수 합성|pull_special_box|fuse_essence|claim_quest|buy_glory_shop|RUNE_DEFS' godot/scripts --include='*.gd' || true)"
if [[ -n "$hits_b" ]]; then
	printf '%s\n' "$hits_b"
	fail=1
fi

hits_c="$({ git ls-files --others --exclude-standard; git diff --cached --name-only; } | grep -E '\.(pck|wasm)$' || true)"
if [[ -n "$hits_c" ]]; then
	printf '%s\n' "$hits_c"
	fail=1
fi

hits_d="$(grep -rnE '딱풀|지우개|포장밴드|스테이플|문진|불독클립|박스테이프' godot/scripts --include='*.gd' || true)"
if [[ -n "$hits_d" ]]; then
	printf '%s\n' "$hits_d"
	fail=1
fi

if [[ "$fail" -ne 0 ]]; then
	exit 1
fi

echo "OK"
