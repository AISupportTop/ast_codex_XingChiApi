# =============================================================================
#  Cài đặt Codex CLI dùng API key Xingchi — Windows PowerShell 5.1+ / PowerShell 7
#  Chạy:  powershell -ExecutionPolicy Bypass -File .\setup.ps1
#  Script KHÔNG gửi key đi đâu ngoài api.xingchiapi.com và chỉ lưu key trong
#  biến môi trường người dùng (XINGCHI_API_KEY). Đọc hết script trước khi chạy.
# =============================================================================
[CmdletBinding()]
param(
    [string]$BaseUrl = 'https://api.xingchiapi.com/v1',
    [string]$Model = '',          # để trống = tự chọn từ danh sách model của key
    [switch]$SkipInstall          # bỏ qua bước cài/cập nhật Codex CLI
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function Step($n, $text) { Write-Host "`n[$n] $text" -ForegroundColor Cyan }
function Ok($text) { Write-Host "    ✓ $text" -ForegroundColor Green }
function Warn($text) { Write-Host "    ! $text" -ForegroundColor Yellow }
function Fail($text) { Write-Host "    ✗ $text" -ForegroundColor Red; exit 1 }

Write-Host '=== Cài đặt Codex CLI + Xingchi API (hướng dẫn không chính thức) ===' -ForegroundColor White

# ---------------------------------------------------------------- 1. Node.js
Step 1 'Kiểm tra Node.js'
$node = Get-Command node -ErrorAction SilentlyContinue
if (-not $node) {
    Warn 'Chưa có Node.js.'
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        $ans = Read-Host '    Cài Node.js LTS bằng winget ngay? (y/n)'
        if ($ans -match '^[yY]') {
            winget install --id OpenJS.NodeJS.LTS --exact --source winget --accept-package-agreements --accept-source-agreements
            $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
        }
    }
    if (-not (Get-Command node -ErrorAction SilentlyContinue)) { Fail 'Cài Node.js LTS từ https://nodejs.org rồi mở PowerShell mới và chạy lại script.' }
}
$nodeVer = [version]((node -p 'process.versions.node').Trim())
if ($nodeVer.Major -lt 18) { Fail "Node.js $nodeVer quá cũ, cần bản 18 trở lên (khuyên dùng LTS mới nhất)." }
Ok "Node.js $nodeVer"

# ---------------------------------------------------------------- 2. Codex CLI
Step 2 'Cài / cập nhật Codex CLI (@openai/codex)'
if ($SkipInstall) { Warn 'Bỏ qua theo tham số -SkipInstall.' }
else {
    npm install -g @openai/codex
    if ($LASTEXITCODE -ne 0) { Fail 'npm install thất bại. Thử chạy PowerShell bằng quyền Administrator hoặc kiểm tra mạng.' }
}
$codex = Get-Command codex -ErrorAction SilentlyContinue
if ($codex) { Ok ("Codex " + ((codex --version) -join ' ')) } else { Warn 'Chưa thấy lệnh codex trong PATH. Mở PowerShell mới sau khi script chạy xong.' }

# ---------------------------------------------------------------- 3. API key
Step 3 'Nhập API key Xingchi (tạo tại https://xingchiapi.com/keys)'
$existing = [Environment]::GetEnvironmentVariable('XINGCHI_API_KEY', 'User')
$key = $null
if ($existing) {
    $mask = $existing.Substring(0, [Math]::Min(6, $existing.Length)) + '…' + $existing.Substring([Math]::Max(0, $existing.Length - 4))
    $ans = Read-Host "    Đã có key $mask. Dùng lại key này? (y/n)"
    if ($ans -match '^[yY]') { $key = $existing }
}
if (-not $key) {
    # Cách dễ nhất: bấm biểu tượng sao chép ở trang API Keys rồi chạy script — script đọc thẳng từ clipboard
    $clip = ''
    try { $clip = (Get-Clipboard -ErrorAction Stop | Out-String).Trim() } catch { }
    if ($clip -match '^sk-\S{20,}$') {
        $ans = Read-Host ("    Thấy key trong clipboard: {0}…{1}. Dùng key này? (y/n)" -f $clip.Substring(0, 6), $clip.Substring($clip.Length - 4))
        if ($ans -match '^[yY]') { $key = $clip }
    }
}
if (-not $key) {
    Write-Host '    Mẹo: sao chép key ở trang API Keys trước, rồi bấm chuột phải để dán (ô nhập sẽ không hiện ký tự).'
    $sec = Read-Host '    Dán key (sk-...)' -AsSecureString
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)
    try { $key = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr).Trim() } finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr) }
}
if (-not $key) { Fail 'Chưa nhập key (ô nhập đang trống). Sao chép key rồi chạy lại script.' }
if (-not $key.StartsWith('sk-') -or $key.Length -lt 20) { Fail "Key không đúng dạng (dài $($key.Length) ký tự, cần bắt đầu bằng sk- và dài khoảng 40–50 ký tự). Bạn có dán nhầm chữ mẫu không?" }

# ---------------------------------------------------------------- 4. Kiểm tra key + chọn model
Step 4 'Kiểm tra key và lấy danh sách model'
try {
    $res = Invoke-RestMethod -Uri "$($BaseUrl.TrimEnd('/'))/models" -Headers @{ Authorization = "Bearer $key" } -TimeoutSec 30
} catch {
    $code = $null; try { $code = [int]$_.Exception.Response.StatusCode } catch { }
    if ($code -eq 401) { Fail 'Key sai hoặc đã bị xoá (401). Tạo key mới tại https://xingchiapi.com/keys.' }
    if ($code -eq 403) { Fail 'Key bị từ chối (403). Kiểm tra key còn bật và nhóm (group) của key.' }
    Fail "Không gọi được $BaseUrl/models: $($_.Exception.Message)"
}
$all = @($res.data | ForEach-Object { $_.id } | Where-Object { $_ })
# bỏ model không dùng để viết code (tạo ảnh, review…), xếp model hay dùng lên trước
$text = @($all | Where-Object { $_ -notmatch 'image|embedding|whisper|tts|audio|moderation|auto-review|dall-e|realtime' })
$prefer = @('gpt-6-astra', 'gpt-6', 'gpt-6.1-terra', 'gpt-6.1-sol', 'gpt-6-sol', 'gpt-5.6', 'gpt-5.5', 'gpt-5.3-codex-spark')
$models = @($prefer | Where-Object { $text -contains $_ }) + @($text | Where-Object { $prefer -notcontains $_ } | Sort-Object -Descending)
if (-not $models.Count) { Fail 'Key không có model nào dùng để viết code. Khi tạo key, chọn nhóm (Group) có model GPT.' }
Ok ("{0} model viết code (bỏ qua {1} model ảnh/review)" -f $models.Count, ($all.Count - $models.Count))

if ($Model -and ($models -notcontains $Model)) { Warn "Model '$Model' không có trong danh sách, sẽ chọn lại."; $Model = '' }
if (-not $Model) {
    if ($models.Count -eq 1) { $Model = $models[0] }
    else {
        Write-Host '    Model đôi khi quá tải (503); nếu model đã chọn không chạy, dùng tim-model.ps1 để tự tìm.'
        for ($i = 0; $i -lt $models.Count; $i++) { Write-Host ("    {0}) {1}" -f ($i + 1), $models[$i]) }
        $pick = Read-Host "    Chọn model (1-$($models.Count), Enter = 1)"
        $idx = 0; if ($pick -match '^\d+$') { $idx = [Math]::Min([Math]::Max([int]$pick - 1, 0), $models.Count - 1) }
        $Model = $models[$idx]
    }
}
Ok "Dùng model: $Model"

# ---------------------------------------------------------------- 5. Lưu key
Step 5 'Lưu key vào biến môi trường người dùng XINGCHI_API_KEY'
[Environment]::SetEnvironmentVariable('XINGCHI_API_KEY', $key, 'User')
$env:XINGCHI_API_KEY = $key
Ok 'Đã lưu (chỉ tài khoản Windows của bạn đọc được).'

# ---------------------------------------------------------------- 6. config.toml
Step 6 'Ghi cấu hình Codex (~/.codex/config.toml)'
$dir = Join-Path $env:USERPROFILE '.codex'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$cfg = Join-Path $dir 'config.toml'
if (Test-Path $cfg) {
    $bak = "$cfg.bak-" + (Get-Date -Format 'yyyyMMdd-HHmmss')
    Copy-Item $cfg $bak
    Warn "Đã sao lưu cấu hình cũ: $bak"
}
$toml = @"
# Tạo bởi setup.ps1 — hướng dẫn không chính thức dùng Codex với Xingchi API
model = "$Model"
model_provider = "xingchi"

[model_providers.xingchi]
name = "Xingchi"
base_url = "$($BaseUrl.TrimEnd('/'))"
env_key = "XINGCHI_API_KEY"
wire_api = "responses"
"@
[IO.File]::WriteAllText($cfg, $toml, (New-Object Text.UTF8Encoding($false)))   # UTF-8 không BOM
Ok $cfg

# ---------------------------------------------------------------- Xong
Write-Host "`n=== Hoàn tất ===" -ForegroundColor Green
Write-Host @"
Tiếp theo:
  1. ĐÓNG cửa sổ PowerShell / VS Code / Antigravity / app Codex đang mở rồi mở lại
     (để mọi chương trình nhận biến XINGCHI_API_KEY).
  2. cd vào thư mục dự án của bạn và gõ:   codex
  3. Gõ thử:  giải thích cấu trúc thư mục này

Model báo 503?  powershell -ExecutionPolicy Bypass -File .\tim-model.ps1 -SetDefault
Gặp lỗi khác? Xem mục "Xử lý lỗi" trong README.
"@
