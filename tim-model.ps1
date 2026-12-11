# =============================================================================
#  Tự rà model Xingchi còn dùng được với Codex — Windows PowerShell 5.1+ / 7
#  Chạy:   powershell -ExecutionPolicy Bypass -File .\tim-model.ps1
#  Tuỳ chọn:
#    -Max 5          số model tối đa sẽ thử (mặc định 6)
#    -All            thử hết, không dừng ở model chạy được đầu tiên
#    -SetDefault     ghi model chạy được đầu tiên vào ~/.codex/config.toml
#    -TimeoutSec 60  thời gian chờ mỗi model
#  Mỗi lần thử gửi một yêu cầu rất ngắn QUA CODEX (client được Xingchi cho phép),
#  nên có tốn một ít hạn mức (Codex kèm system prompt vài nghìn token).
# =============================================================================
[CmdletBinding()]
param(
    [int]$Max = 6,
    [switch]$All,
    [switch]$SetDefault,
    [int]$TimeoutSec = 60,
    [string]$BaseUrl = 'https://api.xingchiapi.com/v1'
)
$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch { }
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$key = $env:XINGCHI_API_KEY
if (-not $key) { $key = [Environment]::GetEnvironmentVariable('XINGCHI_API_KEY', 'User') }
if (-not $key) { Write-Host 'Chưa có biến XINGCHI_API_KEY. Chạy setup.ps1 trước.' -ForegroundColor Red; exit 1 }
$env:XINGCHI_API_KEY = $key
if (-not (Get-Command codex -ErrorAction SilentlyContinue)) { Write-Host 'Chưa cài Codex CLI (npm install -g @openai/codex).' -ForegroundColor Red; exit 1 }

# 1. Lấy danh sách model (endpoint /models cho phép gọi trực tiếp)
Write-Host 'Đang lấy danh sách model…' -ForegroundColor Cyan
$res = Invoke-RestMethod -Uri "$($BaseUrl.TrimEnd('/'))/models" -Headers @{ Authorization = "Bearer $key" } -TimeoutSec 30
$ids = @($res.data | ForEach-Object { $_.id } | Where-Object { $_ })

# 2. Bỏ model không dùng để chat/viết code; xếp model mạnh, hay dùng lên trước
$skip = 'image|embedding|whisper|tts|audio|moderation|auto-review|dall-e|realtime'
$text = @($ids | Where-Object { $_ -notmatch $skip })
$prefer = @('gpt-6-astra', 'gpt-6', 'gpt-6.1-terra', 'gpt-6.1-sol', 'gpt-6-sol', 'gpt-5.6', 'gpt-5.5', 'gpt-5.3-codex-spark')
$ordered = @($prefer | Where-Object { $text -contains $_ }) + @($text | Where-Object { $prefer -notcontains $_ } | Sort-Object -Descending)
Write-Host ("Có {0} model, bỏ qua {1} model ảnh/review. Sẽ thử tối đa {2}." -f $ids.Count, ($ids.Count - $text.Count), [Math]::Min($Max, $ordered.Count))

# 3. Thử từng model bằng `codex exec` trong thư mục tạm trống (không gửi file dự án nào)
$work = Join-Path $env:TEMP 'codex-model-probe'
New-Item -ItemType Directory -Force -Path $work | Out-Null
$results = @()
$found = $null
foreach ($m in ($ordered | Select-Object -First $Max)) {
    Write-Host ("  thử {0,-22}" -f $m) -NoNewline
    $out = Join-Path $work 'out.txt'; $err = Join-Path $work 'err.txt'
    Remove-Item $out, $err -ErrorAction SilentlyContinue
    $t0 = Get-Date
    $p = Start-Process -FilePath 'cmd.exe' -WorkingDirectory $work -NoNewWindow -PassThru `
        -RedirectStandardOutput $out -RedirectStandardError $err `
        -ArgumentList '/c', "codex exec --skip-git-repo-check -m $m `"Reply with exactly the word OK and nothing else.`""
    $null = $p.Handle   # giữ handle để đọc được ExitCode sau khi tiến trình kết thúc
    $finished = $p.WaitForExit($TimeoutSec * 1000)
    if (-not $finished) { & taskkill.exe /T /F /PID $p.Id 2>$null | Out-Null }
    $secs = [Math]::Round(((Get-Date) - $t0).TotalSeconds, 1)
    $stdout = [string](Get-Content $out -Raw -ErrorAction SilentlyContinue)   # codex exec: câu trả lời cuối ra stdout
    $log = $stdout + "`n" + [string](Get-Content $err -Raw -ErrorAction SilentlyContinue)
    $status =
        if (-not $finished) { 'quá thời gian' }
        elseif ($log -match '\b503\b|Service Unavailable') { '503 quá tải' }
        elseif ($log -match '\b404\b|not supported') { '404 không có trong nhóm' }
        elseif ($log -match 'client_not_allowed') { '403 client bị chặn' }
        elseif ($log -match '\b401\b|invalid api key|Unauthorized') { '401 key sai' }
        elseif ($log -match '\b429\b|rate limit') { '429 giới hạn tốc độ' }
        elseif ($log -match 'insufficient|quota|balance|余额') { 'hết số dư' }
        elseif ($p.ExitCode -eq 0 -and $stdout -match '(?m)^\s*OK\.?\s*$') { 'OK' }
        else { 'lỗi khác' }
    $color = if ($status -eq 'OK') { 'Green' } else { 'Yellow' }
    Write-Host ("{0,-24} {1,6}s" -f $status, $secs) -ForegroundColor $color
    $results += [pscustomobject]@{ Model = $m; KetQua = $status; Giay = $secs }
    if ($status -eq 'OK' -and -not $found) { $found = $m; if (-not $All) { break } }
    if ($status -eq '401 key sai' -or $status -eq 'hết số dư') { break }   # lỗi tài khoản → thử tiếp vô ích
}

Write-Host ''
$results | Format-Table -AutoSize
if (-not $found) {
    Write-Host 'Chưa model nào chạy được. Có thể Xingchi đang quá tải/bảo trì: đợi một lúc rồi chạy lại, hoặc xem nhóm Telegram.' -ForegroundColor Yellow
    if (Test-Path (Join-Path $work 'err.txt')) { Write-Host "Log lần thử cuối: $work\err.txt" }
    exit 2
}
Write-Host "Model dùng được: $found" -ForegroundColor Green
if ($SetDefault) {
    $cfg = Join-Path $env:USERPROFILE '.codex\config.toml'
    if (Test-Path $cfg) {
        $txt = Get-Content $cfg -Raw
        $txt = if ($txt -match '(?m)^model\s*=') { $txt -replace '(?m)^model\s*=\s*".*?"', "model = `"$found`"" } else { "model = `"$found`"`r`n" + $txt }
        [IO.File]::WriteAllText($cfg, $txt, (New-Object Text.UTF8Encoding($false)))
        Write-Host "Đã đặt làm mặc định trong $cfg" -ForegroundColor Green
    } else { Write-Host 'Không thấy config.toml. Chạy setup.ps1 trước.' -ForegroundColor Yellow }
} else {
    Write-Host "Dùng ngay:  codex -m $found      (thêm -SetDefault để lưu làm mặc định)"
}
