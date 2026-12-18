<#
.SYNOPSIS
PowerShell runner for standalone skill repository ops-production-launch-readiness-gate.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/ops-production-launch-readiness-gate'
)

$ErrorActionPreference = 'Stop'
$SkillId = '450'
$SkillSlug = 'ops-production-launch-readiness-gate'
$RepoUrl = 'https://github.com/vbc-official/ops-production-launch-readiness-gate.git'

$RequiredInputs = @(
    @{ Field = 'Thông tin hệ thống & Ngày Go-Live'; Detail = 'Kiến trúc tổng thể, tên miền chính thức, lịch dự kiến mở lưu lượng và đội ngũ trực Go-Live.' },
    @{ Field = 'Báo cáo kiểm thử trước phát hành'; Detail = 'Kết quả QA/UAT, kết quả quét lỗ hổng OWASP cơ bản và kết quả Load Test (nếu có).' },
    @{ Field = 'Danh sách tích hợp bên thứ ba'; Detail = 'Cổng thanh toán, gửi Email/SMS/Zalo OTP, Storage S3/R2, Webhook.' },
    @{ Field = 'Kế hoạch xử lý sự cố ngày đầu'; Detail = 'Ai trực chiến, kênh báo lỗi và điều kiện kích hoạt Rollback.' }
)
$Checklist = @(
    'Bảng kiểm duyệt Production Readiness (Security, Data/Backup, Observability, Quality) đã ký xác nhận.',
    'Xác nhận 0 lỗi Blocker và toàn bộ biến môi trường/API Key đang ở chế độ Live.',
    'Kênh cảnh báo Zalo/Telegram và trang theo dõi lỗi hoạt động bình thường.',
    'Danh sách phân công trực chiến 24 giờ đầu sau Go-Live và lệnh Rollback sẵn sàng.'
)

$WorkflowSteps = @(
    @{ Step = 'Kiểm duyệt Hạ tầng, Mạng & Bảo mật biên (Security Gate)'; Actions = @('Xác nhận VPS đã gia cố (tắt root/password SSH, bật UFW/Fail2ban, cổng quản trị sau VPN), Cloudflare bật SSL Full (Strict), WAF/Rate Limit hoạt động và IP gốc đã được ẩn/khóa.', 'Kiểm tra Security Headers, tệp .env/.git không truy cập được từ ngoài, không còn khóa Sandbox/Test lẫn vào môi trường Production và đã tắt hoàn toàn chế độ Debug/Stack Trace.') },
    @{ Step = 'Kiểm duyệt Dữ liệu, Sao lưu & Cấu hình Production (Data Gate)'; Actions = @('Xác nhận Database Migration đã chạy đủ, các bảng quan trọng đã có Index, kết nối DB/Redis chạy qua mạng nội bộ có mật khẩu mạnh.', 'Xác nhận hệ thống Backup 3-2-1 đã chạy thành công ít nhất 1 lần và ĐÃ kiểm thử Restore thành công; các dịch vụ bên thứ ba (Thanh toán, Email SPF/DKIM/DMARC, S3/R2) đều đã chuyển sang khóa Live/Production.') },
    @{ Step = 'Kiểm duyệt Giám sát, Cảnh báo & Nhật ký (Observability Gate)'; Actions = @('Xác nhận Uptime Monitor, cảnh báo CPU/RAM/Disk và cảnh báo hết hạn SSL/Domain đã bật và bắn tin thử nghiệm thành công về Zalo/Telegram.', 'Xác nhận Log Rotation (Docker/Nginx) đang hoạt động, ứng dụng không ghi bí mật/PII vào log và công cụ theo dõi lỗi (như Sentry) đã gắn đúng môi trường Production.') },
    @{ Step = 'Kiểm duyệt Hiệu năng, SEO & Tuân thủ người dùng (Quality Gate)'; Actions = @('Kiểm tra robots.txt (đảm bảo không còn Disallow: / từ Staging), sitemap.xml, trang lỗi 404/500 thân thiện, favicon và thẻ OpenGraph.', 'Xác nhận trang Chính sách bảo mật, Điều khoản sử dụng và cơ chế đồng ý xử lý dữ liệu cá nhân (nếu thu thập thông tin người dùng) đã hiển thị đầy đủ.') },
    @{ Step = 'Họp quyết định Go / No-Go và trực chiến hậu Go-Live'; Actions = @('Rà soát toàn bộ hạng mục Chặn (Blocker): chỉ cần 1 hạng mục Critical chưa đạt (như chưa có Backup, lộ DB port, lỗi Auth/Thanh toán) -> quyết định No-Go và lùi lịch để vá.', 'Khi đạt Go: mở lưu lượng, theo dõi liên tục biểu đồ lỗi 5xx, độ trễ API, CPU/RAM và hàng đợi trong 2-4 giờ đầu tiên với kịch bản Rollback sẵn sàng.') }
)
$Rules = @(
    'Nguyên tắc Chặn cứng (Hard Blocker): Tuyệt đối KHÔNG Go-Live nếu thiếu một trong 4 trụ cột: (1) Khóa cổng DB/SSH an toàn, (2) SSL hợp lệ, (3) Backup tự động ngoài site, (4) Giám sát Uptime & Disk.',
    'Quy tắc Chuyển khóa Live: Kiểm tra chéo 100% biến môi trường để chắc chắn không còn Webhook URL hoặc API Key của môi trường Staging/Sandbox.',
    'Chuẩn bị sẵn kịch bản Rollback và đội ngũ trực chiến ít nhất 24 giờ sau thời điểm Go-Live.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Bộ tiêu chí kiểm duyệt an toàn cuối cùng trước khi Go-Live hệ thống'
            Category = 'Hạ tầng Cloud, VPS, DevOps & SecOps'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
