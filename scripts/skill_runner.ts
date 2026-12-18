import fs from "node:fs";
import path from "node:path";

export interface SkillInputSpec {
  field: string;
  detail: string;
}

export interface WorkflowStepSpec {
  stepTitle: string;
  actions: string[];
}

export interface SkillSpecification {
  id: string;
  slug: string;
  title: string;
  description: string;
  category: string;
  language: string;
  inputsRequired: SkillInputSpec[];
  workflowSteps: WorkflowStepSpec[];
  rules: string[];
  pitfalls: string[];
  checklist: string[];
}

export interface ValidationSummary {
  slug: string;
  ready: boolean;
  readinessPercent: number;
  presentFields: string[];
  missingFields: string[];
}

export const SKILL_SPEC: SkillSpecification = {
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
};

export function createInputTemplate(): Record<string, string> {
  const template: Record<string, string> = {};
  for (const item of SKILL_SPEC.inputsRequired) {
    template[item.field] = "";
  }
  return template;
}

export function validateSkillInput(payload: Record<string, unknown>): ValidationSummary {
  const presentFields: string[] = [];
  const missingFields: string[] = [];
  for (const item of SKILL_SPEC.inputsRequired) {
    const raw = payload[item.field];
    const hasValue = raw !== undefined && raw !== null && String(raw).trim().length > 0;
    if (hasValue) presentFields.push(item.field);
    else missingFields.push(item.field);
  }
  const total = SKILL_SPEC.inputsRequired.length;
  const readinessPercent = total > 0 ? Math.round((presentFields.length / total) * 1000) / 10 : 100;
  return { slug: SKILL_SPEC.slug, ready: missingFields.length === 0, readinessPercent, presentFields, missingFields };
}

function runCli(): void {
  const args = process.argv.slice(2);
  if (args.includes("--checklist")) {
    console.log(SKILL_SPEC.checklist.map((item, idx) => `${idx + 1}. [ ] ${item}`).join("\n"));
    return;
  }
  const tplIdx = args.indexOf("--template");
  if (tplIdx !== -1 && args[tplIdx + 1]) {
    const outPath = path.resolve(args[tplIdx + 1]);
    fs.writeFileSync(outPath, JSON.stringify(createInputTemplate(), null, 2) + "\n", "utf8");
    console.log("Wrote template:", outPath);
    return;
  }
  const valIdx = args.indexOf("--validate");
  if (valIdx !== -1 && args[valIdx + 1]) {
    const parsed = JSON.parse(fs.readFileSync(path.resolve(args[valIdx + 1]), "utf8")) as Record<string, unknown>;
    const result = validateSkillInput(parsed);
    console.log(JSON.stringify(result, null, 2));
    if (!result.ready) process.exitCode = 2;
    return;
  }
  console.log(JSON.stringify({
    id: SKILL_SPEC.id,
    slug: SKILL_SPEC.slug,
    title: SKILL_SPEC.title,
    category: SKILL_SPEC.category,
    inputs: SKILL_SPEC.inputsRequired.map((x) => x.field),
  }, null, 2));
}

if (process.argv[1] && process.argv[1].endsWith("skill_runner.ts")) {
  runCli();
}
