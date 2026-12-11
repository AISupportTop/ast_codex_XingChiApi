#!/usr/bin/env bash
# =============================================================================
#  Cài đặt Codex CLI dùng API key Xingchi — macOS / Linux
#  Chạy:  bash setup.sh            (tuỳ chọn: BASE_URL=... MODEL=... bash setup.sh)
#  Key chỉ được gửi tới api.xingchiapi.com và lưu vào file cấu hình shell của bạn.
# =============================================================================
set -euo pipefail
BASE_URL="${BASE_URL:-https://api.xingchiapi.com/v1}"; BASE_URL="${BASE_URL%/}"
MODEL="${MODEL:-}"
CODEX_HOME_DIR="${CODEX_HOME:-$HOME/.codex}"

c() { printf '\033[%sm%s\033[0m\n' "$1" "$2"; }
step() { echo; c 36 "[$1] $2"; }
ok() { c 32 "    ✓ $1"; }
warn() { c 33 "    ! $1"; }
fail() { c 31 "    ✗ $1"; exit 1; }

c 1 '=== Cài đặt Codex CLI + Xingchi API (hướng dẫn không chính thức) ==='

step 1 'Kiểm tra Node.js'
command -v node >/dev/null || fail 'Chưa có Node.js. Cài bản LTS từ https://nodejs.org (hoặc nvm) rồi chạy lại.'
NODE_MAJOR=$(node -p 'process.versions.node.split(".")[0]')
[ "$NODE_MAJOR" -ge 18 ] || fail "Node.js $(node -v) quá cũ, cần bản 18 trở lên."
ok "Node.js $(node -v)"

step 2 'Cài / cập nhật Codex CLI (@openai/codex)'
if [ "${SKIP_INSTALL:-0}" = "1" ]; then warn 'Bỏ qua (SKIP_INSTALL=1).'
else npm install -g @openai/codex || fail 'npm install thất bại (thử sudo hoặc cấu hình npm prefix).'; fi
command -v codex >/dev/null && ok "Codex $(codex --version 2>/dev/null | head -1)" || warn 'Chưa thấy lệnh codex trong PATH, mở terminal mới sau khi xong.'

step 3 'Nhập API key Xingchi (tạo tại https://xingchiapi.com/keys)'
KEY="${XINGCHI_API_KEY:-}"
if [ -n "$KEY" ] && [ -t 0 ]; then
  read -r -p "    Đã có key ${KEY:0:6}…${KEY: -4}. Dùng lại? (y/n) " a
  [[ "$a" =~ ^[yY] ]] || KEY=""
fi
if [ -z "$KEY" ]; then read -r -s -p '    Dán key (sk-..., ký tự sẽ được ẩn): ' KEY; echo; fi
KEY="$(printf '%s' "$KEY" | tr -d '[:space:]')"
[[ "$KEY" == sk-* && ${#KEY} -ge 20 ]] || fail 'Key không đúng dạng sk-...'

step 4 'Kiểm tra key và lấy danh sách model'
TMP=$(mktemp); trap 'rm -f "$TMP"' EXIT
CODE=$(curl -sS -o "$TMP" -w '%{http_code}' -H "Authorization: Bearer $KEY" "$BASE_URL/models" || echo 000)
case "$CODE" in
  200) ;;
  401) fail 'Key sai hoặc đã bị xoá (401).';;
  403) fail 'Key bị từ chối (403). Kiểm tra key còn bật và nhóm (group) của key.';;
  *) fail "Không gọi được $BASE_URL/models (HTTP $CODE): $(head -c 200 "$TMP")";;
esac
MODELS=$(node -e '
const j=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"));
const skip=/image|embedding|whisper|tts|audio|moderation|auto-review|dall-e|realtime/;
const ids=(j.data||[]).map(m=>m.id).filter(id=>id&&!skip.test(id));
const prefer=["gpt-6-astra","gpt-6","gpt-6.1-terra","gpt-6.1-sol","gpt-6-sol","gpt-5.6","gpt-5.5","gpt-5.3-codex-spark"];
console.log([...prefer.filter(p=>ids.includes(p)),...ids.filter(i=>!prefer.includes(i)).sort().reverse()].join("\n"))' "$TMP")
[ -n "$MODELS" ] || fail 'Key không có model nào dùng để viết code. Khi tạo key, chọn nhóm (Group) có model GPT.'
ok "Model khả dụng: $(echo "$MODELS" | paste -sd, -)"
if [ -n "$MODEL" ] && ! grep -qx "$MODEL" <<<"$MODELS"; then warn "Model '$MODEL' không có, sẽ chọn lại."; MODEL=""; fi
if [ -z "$MODEL" ]; then
  N=$(echo "$MODELS" | wc -l | tr -d ' ')
  if [ "$N" -eq 1 ] || [ ! -t 0 ]; then MODEL=$(echo "$MODELS" | head -1)
  else
    echo "$MODELS" | nl -w5 -s') '
    read -r -p "    Chọn model (1-$N, Enter = 1): " p
    [[ "$p" =~ ^[0-9]+$ ]] && [ "$p" -ge 1 ] && [ "$p" -le "$N" ] || p=1
    MODEL=$(echo "$MODELS" | sed -n "${p}p")
  fi
fi
ok "Dùng model: $MODEL"

step 5 'Lưu key vào file cấu hình shell'
RC="$HOME/.bashrc"; case "${SHELL:-}" in */zsh) RC="$HOME/.zshrc";; esac
touch "$RC"
{ grep -v '^export XINGCHI_API_KEY=' "$RC" || true; } > "$RC.tmp"   # grep trả mã 1 khi không còn dòng nào → bỏ qua
cat "$RC.tmp" > "$RC"; rm -f "$RC.tmp"
printf 'export XINGCHI_API_KEY=%q\n' "$KEY" >> "$RC"
chmod 600 "$RC" 2>/dev/null || true
ok "Đã ghi vào $RC (chỉ tài khoản của bạn đọc được)"

step 6 "Ghi cấu hình Codex ($CODEX_HOME_DIR/config.toml)"
mkdir -p "$CODEX_HOME_DIR"
CFG="$CODEX_HOME_DIR/config.toml"
if [ -f "$CFG" ]; then cp "$CFG" "$CFG.bak-$(date +%Y%m%d-%H%M%S)"; warn 'Đã sao lưu cấu hình cũ.'; fi
cat > "$CFG" <<EOF
# Tạo bởi setup.sh — hướng dẫn không chính thức dùng Codex với Xingchi API
model = "$MODEL"
model_provider = "xingchi"

[model_providers.xingchi]
name = "Xingchi"
base_url = "$BASE_URL"
env_key = "XINGCHI_API_KEY"
wire_api = "responses"
EOF
ok "$CFG"

echo; c 32 '=== Hoàn tất ==='
cat <<EOF
Tiếp theo:
  1. Mở terminal mới (hoặc chạy: source $RC)
  2. cd vào thư mục dự án và gõ:   codex
  3. Gõ thử:  giải thích cấu trúc thư mục này
EOF
