#!/usr/bin/env python3
"""Python runner and input validator for ops-production-launch-readiness-gate."""

import argparse
import json
import sys
from pathlib import Path
from typing import Any, Dict, List

SKILL_SPEC: Dict[str, Any] = json.loads(r"""{
  "id": "450",
  "slug": "ops-production-launch-readiness-gate",
  "title": "Bộ tiêu chí kiểm duyệt an toàn cuối cùng trước khi Go-Live hệ thống",
  "description": "Cổng kiểm duyệt tổng thể cuối cùng (Production Readiness Review - PRR) trước khi đưa hệ thống ra mắt người dùng thật: tổng hợp rà soát từ Bảo mật VPS/WAF, SSL/DNS, Sao lưu 3-2-1, Giám sát cảnh báo, Hiệu năng, Pháp lý dữ liệu đến kịch bản Rollback.",
  "category": "Hạ tầng Cloud, VPS, DevOps & SecOps",
  "language": "vi",
  "nd30Compliant": false,
  "inputsRequired": [
    {
      "field": "Thông tin hệ thống & Ngày Go-Live",
      "detail": "Kiến trúc tổng thể, tên miền chính thức, lịch dự kiến mở lưu lượng và đội ngũ trực Go-Live."
    },
    {
      "field": "Báo cáo kiểm thử trước phát hành",
      "detail": "Kết quả QA/UAT, kết quả quét lỗ hổng OWASP cơ bản và kết quả Load Test (nếu có)."
    },
    {
      "field": "Danh sách tích hợp bên thứ ba",
      "detail": "Cổng thanh toán, gửi Email/SMS/Zalo OTP, Storage S3/R2, Webhook."
    },
    {
      "field": "Kế hoạch xử lý sự cố ngày đầu",
      "detail": "Ai trực chiến, kênh báo lỗi và điều kiện kích hoạt Rollback."
    }
  ],
  "workflowSteps": [
    {
      "stepTitle": "Kiểm duyệt Hạ tầng, Mạng & Bảo mật biên (Security Gate)",
      "actions": [
        "Xác nhận VPS đã gia cố (tắt root/password SSH, bật UFW/Fail2ban, cổng quản trị sau VPN), Cloudflare bật SSL Full (Strict), WAF/Rate Limit hoạt động và IP gốc đã được ẩn/khóa.",
        "Kiểm tra Security Headers, tệp .env/.git không truy cập được từ ngoài, không còn khóa Sandbox/Test lẫn vào môi trường Production và đã tắt hoàn toàn chế độ Debug/Stack Trace."
      ]
    },
    {
      "stepTitle": "Kiểm duyệt Dữ liệu, Sao lưu & Cấu hình Production (Data Gate)",
      "actions": [
        "Xác nhận Database Migration đã chạy đủ, các bảng quan trọng đã có Index, kết nối DB/Redis chạy qua mạng nội bộ có mật khẩu mạnh.",
        "Xác nhận hệ thống Backup 3-2-1 đã chạy thành công ít nhất 1 lần và ĐÃ kiểm thử Restore thành công; các dịch vụ bên thứ ba (Thanh toán, Email SPF/DKIM/DMARC, S3/R2) đều đã chuyển sang khóa Live/Production."
      ]
    },
    {
      "stepTitle": "Kiểm duyệt Giám sát, Cảnh báo & Nhật ký (Observability Gate)",
      "actions": [
        "Xác nhận Uptime Monitor, cảnh báo CPU/RAM/Disk và cảnh báo hết hạn SSL/Domain đã bật và bắn tin thử nghiệm thành công về Zalo/Telegram.",
        "Xác nhận Log Rotation (Docker/Nginx) đang hoạt động, ứng dụng không ghi bí mật/PII vào log và công cụ theo dõi lỗi (như Sentry) đã gắn đúng môi trường Production."
      ]
    },
    {
      "stepTitle": "Kiểm duyệt Hiệu năng, SEO & Tuân thủ người dùng (Quality Gate)",
      "actions": [
        "Kiểm tra robots.txt (đảm bảo không còn Disallow: / từ Staging), sitemap.xml, trang lỗi 404/500 thân thiện, favicon và thẻ OpenGraph.",
        "Xác nhận trang Chính sách bảo mật, Điều khoản sử dụng và cơ chế đồng ý xử lý dữ liệu cá nhân (nếu thu thập thông tin người dùng) đã hiển thị đầy đủ."
      ]
    },
    {
      "stepTitle": "Họp quyết định Go / No-Go và trực chiến hậu Go-Live",
      "actions": [
        "Rà soát toàn bộ hạng mục Chặn (Blocker): chỉ cần 1 hạng mục Critical chưa đạt (như chưa có Backup, lộ DB port, lỗi Auth/Thanh toán) -> quyết định No-Go và lùi lịch để vá.",
        "Khi đạt Go: mở lưu lượng, theo dõi liên tục biểu đồ lỗi 5xx, độ trễ API, CPU/RAM và hàng đợi trong 2-4 giờ đầu tiên với kịch bản Rollback sẵn sàng."
      ]
    }
  ],
  "rules": [
    "Nguyên tắc Chặn cứng (Hard Blocker): Tuyệt đối KHÔNG Go-Live nếu thiếu một trong 4 trụ cột: (1) Khóa cổng DB/SSH an toàn, (2) SSL hợp lệ, (3) Backup tự động ngoài site, (4) Giám sát Uptime & Disk.",
    "Quy tắc Chuyển khóa Live: Kiểm tra chéo 100% biến môi trường để chắc chắn không còn Webhook URL hoặc API Key của môi trường Staging/Sandbox.",
    "Chuẩn bị sẵn kịch bản Rollback và đội ngũ trực chiến ít nhất 24 giờ sau thời điểm Go-Live."
  ],
  "pitfalls": [
    "Quên gỡ thẻ noindex hoặc Disallow: / trong robots.txt khi đẩy từ Staging lên Production khiến website biến mất khỏi Google nhiều tuần.",
    "Để sót API Key chế độ Test/Sandbox của cổng thanh toán hoặc gửi OTP khiến người dùng thật không thanh toán được.",
    "Go-Live vào tối Thứ 6 hoặc trước kỳ nghỉ lễ dài ngày khi đội kỹ thuật không có mặt đầy đủ để xử lý sự cố."
  ],
  "checklist": [
    "Bảng kiểm duyệt Production Readiness (Security, Data/Backup, Observability, Quality) đã ký xác nhận.",
    "Xác nhận 0 lỗi Blocker và toàn bộ biến môi trường/API Key đang ở chế độ Live.",
    "Kênh cảnh báo Zalo/Telegram và trang theo dõi lỗi hoạt động bình thường.",
    "Danh sách phân công trực chiến 24 giờ đầu sau Go-Live và lệnh Rollback sẵn sàng."
  ]
}""")


def build_template() -> Dict[str, str]:
    """Create starter JSON keyed by every required field."""
    return {item["field"]: "" for item in SKILL_SPEC["inputsRequired"]}


def validate_payload(payload: Dict[str, Any]) -> Dict[str, Any]:
    """Validate input JSON against required fields."""
    missing: List[str] = []
    present: List[str] = []
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        val = payload.get(field)
        if val is None or (isinstance(val, str) and not val.strip()):
            missing.append(field)
        else:
            present.append(field)
    total = len(SKILL_SPEC["inputsRequired"])
    score = round((len(present) / total) * 100, 1) if total else 100.0
    return {
        "skill": SKILL_SPEC["slug"],
        "ready": len(missing) == 0,
        "readinessPercent": score,
        "presentFields": present,
        "missingFields": missing,
    }


def render_runbook(payload: Dict[str, Any]) -> str:
    """Render structured Markdown runbook from supplied inputs."""
    lines = [
        f"# Runbook: [{SKILL_SPEC['id']}] {SKILL_SPEC['title']}",
        f"- Category: {SKILL_SPEC['category']}",
        "",
        "## Provided Inputs",
    ]
    for item in SKILL_SPEC["inputsRequired"]:
        field = item["field"]
        lines.append(f"- **{field}**: {payload.get(field, '<missing>')}")
    lines.append("")
    lines.append("## Workflow Steps")
    for idx, step in enumerate(SKILL_SPEC["workflowSteps"], start=1):
        lines.append(f"{idx}. **{step['stepTitle']}**")
        for act in step["actions"]:
            lines.append(f"   - {act}")
    lines.append("")
    lines.append("## Checklist")
    for chk in SKILL_SPEC["checklist"]:
        lines.append(f"- [ ] {chk}")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=f"Runner for {SKILL_SPEC['slug']}")
    parser.add_argument("--info", action="store_true")
    parser.add_argument("--checklist", action="store_true")
    parser.add_argument("--template", metavar="FILE")
    parser.add_argument("--validate", metavar="FILE")
    parser.add_argument("--runbook", metavar="FILE")
    args = parser.parse_args()

    if args.template:
        out_path = Path(args.template)
        out_path.write_text(json.dumps(build_template(), indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        print(f"Wrote starter input template to {out_path}")
        return 0
    if args.validate:
        data = json.loads(Path(args.validate).read_text(encoding="utf-8"))
        report = validate_payload(data)
        print(json.dumps(report, indent=2, ensure_ascii=False))
        return 0 if report["ready"] else 2
    if args.runbook:
        data = json.loads(Path(args.runbook).read_text(encoding="utf-8"))
        print(render_runbook(data))
        return 0
    if args.checklist:
        for idx, chk in enumerate(SKILL_SPEC["checklist"], start=1):
            print(f"{idx}. [ ] {chk}")
        return 0

    print(json.dumps({
        "id": SKILL_SPEC["id"],
        "slug": SKILL_SPEC["slug"],
        "title": SKILL_SPEC["title"],
        "category": SKILL_SPEC["category"],
        "requiredInputCount": len(SKILL_SPEC["inputsRequired"]),
        "workflowStepCount": len(SKILL_SPEC["workflowSteps"]),
    }, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
