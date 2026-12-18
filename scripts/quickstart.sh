#!/usr/bin/env bash
set -euo pipefail

SKILL_ID="450"
SKILL_SLUG="ops-production-launch-readiness-gate"
REPO_URL="https://github.com/vbc-official/ops-production-launch-readiness-gate.git"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

show_help() {
  cat <<EOF
Usage: bash scripts/quickstart.sh [--info | --inputs | --checklist | --template FILE | --validate FILE | --install DIR]
Skill: [${SKILL_ID}] ${SKILL_SLUG}
EOF
}

show_info() {
  printf 'Skill ID: %s\n' "${SKILL_ID}"
  printf 'Slug:     %s\n' "${SKILL_SLUG}"
  printf 'Repo:     %s\n' "${REPO_URL}"
}

show_inputs() {
  printf 'Required inputs for %s:\n' "${SKILL_SLUG}"
  printf '  - %s: %s\n' "Thông tin hệ thống & Ngày Go-Live" "Kiến trúc tổng thể, tên miền chính thức, lịch dự kiến mở lưu lượng và đội ngũ trực Go-Live."
  printf '  - %s: %s\n' "Báo cáo kiểm thử trước phát hành" "Kết quả QA/UAT, kết quả quét lỗ hổng OWASP cơ bản và kết quả Load Test (nếu có)."
  printf '  - %s: %s\n' "Danh sách tích hợp bên thứ ba" "Cổng thanh toán, gửi Email/SMS/Zalo OTP, Storage S3/R2, Webhook."
  printf '  - %s: %s\n' "Kế hoạch xử lý sự cố ngày đầu" "Ai trực chiến, kênh báo lỗi và điều kiện kích hoạt Rollback."
}

show_checklist() {
  printf 'Verification checklist for %s:\n' "${SKILL_SLUG}"
  printf '%s\n' "1. [ ] Bảng kiểm duyệt Production Readiness (Security, Data/Backup, Observability, Quality) đã ký xác nhận."
  printf '%s\n' "2. [ ] Xác nhận 0 lỗi Blocker và toàn bộ biến môi trường/API Key đang ở chế độ Live."
  printf '%s\n' "3. [ ] Kênh cảnh báo Zalo/Telegram và trang theo dõi lỗi hoạt động bình thường."
  printf '%s\n' "4. [ ] Danh sách phân công trực chiến 24 giờ đầu sau Go-Live và lệnh Rollback sẵn sàng."
}

MODE="${1:---info}"
case "${MODE}" in
  --help|-h) show_help ;;
  --info) show_info ;;
  --inputs) show_inputs ;;
  --checklist) show_checklist ;;
  --template)
    OUT_FILE="${2:-input-template.json}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --template "${OUT_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --template "${OUT_FILE}"; fi
    ;;
  --validate)
    IN_FILE="${2:?Missing input JSON file path}"
    if command -v python >/dev/null 2>&1; then python "${SCRIPT_DIR}/run_skill.py" --validate "${IN_FILE}"; else node "${SCRIPT_DIR}/validate_skill.js" --validate "${IN_FILE}"; fi
    ;;
  --install)
    TARGET_DIR="${2:-.agents/skills/${SKILL_SLUG}}"
    git clone "${REPO_URL}" "${TARGET_DIR}"
    ;;
  *)
    show_help
    exit 1
    ;;
esac
