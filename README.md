<div align="center">

# Hướng dẫn dùng Codex với Xingchi API

**Nhận mã dùng thử, tạo API key và cài Codex CLI để viết code bằng AI, có script cài tự động cho Windows, macOS và Linux.**

![Cập nhật](https://img.shields.io/badge/c%E1%BA%ADp%20nh%E1%BA%ADt-21%2F11%2F2026-2fc5a5)
![Codex CLI](https://img.shields.io/badge/Codex%20CLI-0.171%2B-412991?logo=openai&logoColor=white)
![Windows](https://img.shields.io/badge/Windows-PowerShell-0078D6?logo=windows&logoColor=white)
![macOS/Linux](https://img.shields.io/badge/macOS%20%2F%20Linux-bash-4EAA25?logo=gnubash&logoColor=white)
![Không chính thức](https://img.shields.io/badge/h%C6%B0%E1%BB%9Bng%20d%E1%BA%ABn-kh%C3%B4ng%20ch%C3%ADnh%20th%E1%BB%A9c-orange)

</div>

> [!IMPORTANT]
> - Đây là **hướng dẫn cộng đồng, không chính thức**. Tác giả không thuộc Xingchi API và không chịu trách nhiệm về tài khoản, hạn mức hay dịch vụ của họ.
> - Ưu đãi do **bên thứ ba** cung cấp và có thể thay đổi hoặc dừng bất cứ lúc nào.
> - Khi đăng ký, hãy dùng **email phụ** và **không dùng lại mật khẩu quan trọng**.
> - Link bot và link đăng ký bên dưới có **mã giới thiệu của tác giả**. Bạn không mất thêm chi phí; người giới thiệu có thể được thêm mã theo chương trình mời bạn của Xingchi. Nếu không muốn dùng link giới thiệu, bạn có thể vào thẳng `xingchiapi.com`.

## Mục lục

- [Xingchi API dùng được cho việc gì](#xingchi-api-dùng-được-cho-việc-gì)
- [Phần 1: Nhận mã và tạo API key](#phần-1-nhận-mã-và-tạo-api-key)
- [Phần 2: Cài Codex CLI](#phần-2-cài-codex-cli)
- [Phần 3: Dùng Codex](#phần-3-dùng-codex)
- [Công cụ khác: Kilo, Roo, Cline…](#công-cụ-khác-kilo-roo-cline)
- [Xử lý lỗi](#xử-lý-lỗi)
- [Bảo mật và quyền riêng tư](#bảo-mật-và-quyền-riêng-tư)
- [Câu hỏi thường gặp](#câu-hỏi-thường-gặp)

---

## Xingchi API dùng được cho việc gì

Xingchi API (星驰API公益站) là một trạm trung chuyển API model AI. Hiện họ tặng hạn mức dùng thử qua mã đổi thưởng. Theo những gì kiểm tra được ngày **21/11/2026**:

| Hạng mục | Tình trạng |
|---|---|
| Model trong nhóm miễn phí | `gpt-6.1-sol`. Danh sách có thể đổi, script tự dò model còn dùng được |
| Hệ số giá nhóm GPT公益 | `0.5x` (trả 50% giá chuẩn) |
| Định dạng API | **Chỉ nhận Responses API** (`/v1/responses`); `/v1/chat/completions` đã bị tắt |
| Công cụ được phép | **Chỉ công cụ lập trình**: Codex, Claude Code, OpenCode, Kilo, Cline, Roo, Cursor, Trae, GitHub Copilot… |
| **Không** được phép | Script, gọi trực tiếp bằng SDK, app chat bên thứ ba, gateway/proxy (lỗi `client_not_allowed`) |

Nói gọn: key Xingchi dùng để **viết code bằng AI trong các công cụ lập trình**, không dùng làm backend cho chatbot hay ứng dụng của bạn. Hướng dẫn này dùng **Codex CLI** của OpenAI vì nó gọi thẳng Responses API và đã được kiểm chứng chạy được.

## Phần 1: Nhận mã và tạo API key

**Bước 1: Tham gia nhóm Telegram của Xingchi**
👉 https://t.me/xingchigongyi

**Bước 2: Mở bot và bấm `/start` để nhận mã đổi thưởng**
👉 https://t.me/xingchi66bot?start=inv_948988468

Bot sẽ gửi cho bạn một mã đổi thưởng. Nếu bot chưa trả lời ngay thì đợi một lúc, vì bot thường rất đông người dùng.

**Bước 3: Đăng ký tài khoản và điền mã ở ô Invitation / Redeem**
👉 https://xingchiapi.com/register?aff=ZS5NSEGLMK4N

Quên điền mã lúc đăng ký thì nhập lại tại: https://xingchiapi.com/redeem

**Bước 4: Tạo API key**
👉 https://xingchiapi.com/keys → **Create API Key**
- Chọn tab **OpenAI**, rồi ở ô **Group** chọn nhóm GPT (ví dụ *GPT公益*).
- Để trống Quota Limit nếu không cần giới hạn.
- Sao chép key dạng `sk-...` và cất ở nơi an toàn.

**Bước 5: Thông số kết nối**

| Trường | Giá trị |
|---|---|
| Base URL | `https://api.xingchiapi.com/v1` |
| API key | key `sk-...` ở bước 4 |
| Kiểu API | **Responses** (`wire_api = "responses"`) |
| Model | xem bằng lệnh bên dưới |

```powershell
curl.exe -s https://api.xingchiapi.com/v1/models -H "Authorization: Bearer sk-..."
```

## Phần 2: Cài Codex CLI

### Cách 1: Script cài tự động (khuyên dùng)

Script làm 6 việc:
1. Kiểm tra Node.js, nếu thiếu thì gợi ý cài.
2. Cài Codex CLI.
3. Hỏi key bằng ô nhập ẩn ký tự.
4. **Kiểm tra key và tự chọn model còn dùng được.**
5. Lưu key vào biến môi trường.
6. Ghi file `~/.codex/config.toml`. Nếu đã có file cũ, script sao lưu trước khi ghi đè.

Script chỉ gửi key tới `api.xingchiapi.com`. Bạn nên đọc [`setup.ps1`](setup.ps1) / [`setup.sh`](setup.sh) trước khi chạy.

**Windows (PowerShell)**

```powershell
git clone https://github.com/AISupportTop/ast_codex_XingChiApi.git
cd ast_codex_XingChiApi
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

Không dùng git thì bấm **Code → Download ZIP**, giải nén, rồi mở PowerShell trong thư mục đó và chạy dòng cuối.

**macOS / Linux**

```bash
git clone https://github.com/AISupportTop/ast_codex_XingChiApi.git
cd ast_codex_XingChiApi && bash setup.sh
```

Chạy xong, **đóng hẳn terminal và VS Code / Antigravity rồi mở lại**, để chương trình nhận biến `XINGCHI_API_KEY`.

### Cách 2: Cài thủ công

<details>
<summary>Xem các lệnh</summary>

**1. Cài Codex CLI** (cần Node.js 18 trở lên):
```powershell
npm install -g @openai/codex
```

**2. Lưu key vào biến môi trường:**
```powershell
# Windows: lưu vĩnh viễn, cần mở lại terminal/IDE sau lệnh này
setx XINGCHI_API_KEY "sk-..."
```
```bash
# macOS / Linux
echo 'export XINGCHI_API_KEY="sk-..."' >> ~/.zshrc   # hoặc ~/.bashrc
```

**3. Tạo file `~/.codex/config.toml`** (Windows: `C:\Users\<tên>\.codex\config.toml`):
```toml
model = "gpt-6.1-sol"
model_provider = "xingchi"

[model_providers.xingchi]
name = "Xingchi"
base_url = "https://api.xingchiapi.com/v1"
env_key = "XINGCHI_API_KEY"
wire_api = "responses"
```

> [!WARNING]
> Đây là nội dung **file**, không phải lệnh. Đừng dán vào PowerShell. Trên Windows, dùng lệnh dưới đây để ghi file đúng định dạng UTF-8 không BOM:
> ```powershell
> $d="$env:USERPROFILE\.codex"; New-Item -ItemType Directory -Force $d | Out-Null
> [IO.File]::WriteAllText("$d\config.toml", @'
> model = "gpt-6.1-sol"
> model_provider = "xingchi"
>
> [model_providers.xingchi]
> name = "Xingchi"
> base_url = "https://api.xingchiapi.com/v1"
> env_key = "XINGCHI_API_KEY"
> wire_api = "responses"
> '@, (New-Object Text.UTF8Encoding($false)))
> ```

</details>

## Phần 3: Dùng Codex

```powershell
cd D:\du-an-cua-ban
codex
```

Dòng dưới cùng của Codex phải hiện tên model, ví dụ `GPT-6.1-Sol default`. Một số yêu cầu để thử:

```text
giải thích cấu trúc thư mục này
thêm chức năng kiểm tra email hợp lệ vào form đăng ký, viết test rồi chạy thử
tìm lỗi khiến npm run build thất bại và sửa
viết README cho dự án này
```

**Mẹo:**
- **`AGENTS.md`:** tạo file này ở gốc dự án để ghi quy ước, ví dụ *trả lời bằng tiếng Việt*, *chạy `npm test` sau khi sửa*, *không đọc file `.env`*. Codex đọc file này mỗi lần làm việc trong dự án.
- **Lệnh trong Codex:** gõ `/` để xem danh sách, ví dụ đổi model hay chỉnh mức tự duyệt.
- **Chạy không tương tác** (gọi từ script của chính bạn trên máy):
  ```bash
  codex exec "viết test cho src/utils.js"
  ```
- **Đổi model nhanh:** `codex -m ten-model`
- **Tiết kiệm hạn mức:** agent đọc nhiều file nên tốn token nhanh. Mở Codex đúng thư mục cần làm, đừng mở cả ổ đĩa. Theo dõi trang **Usage** trên xingchiapi.com.

## Công cụ khác: Kilo, Roo, Cline…

Xingchi cho phép các công cụ này, nhưng công cụ phải gọi được **Responses API**. Nếu công cụ chỉ gọi `/v1/chat/completions`, bạn sẽ gặp lỗi `chat_completions_disabled`.

| Công cụ | Cách cấu hình | Đã kiểm chứng |
|---|---|---|
| **Codex CLI** | Theo hướng dẫn ở trên | ✅ |
| **Roo Code / Kilo Code** | Provider **OpenAI** (không chọn "OpenAI Compatible"). Điền API key, Base URL `https://api.xingchiapi.com/v1`, và model. Nếu provider OpenAI Compatible có tuỳ chọn **API flavor: Responses** thì chọn tuỳ chọn đó | ⚠️ Chưa |
| **Cline · Cursor · Trae · OpenCode** | Tìm tuỳ chọn provider kiểu OpenAI hỗ trợ Responses API với base URL tuỳ chỉnh | ⚠️ Chưa |

Bạn đã cấu hình thành công công cụ nào? Hãy gửi Issue hoặc Pull Request để cập nhật bảng này.

## Xử lý lỗi

| Lỗi | Nguyên nhân | Cách xử lý |
|---|---|---|
| `Missing environment variable: XINGCHI_API_KEY` | Terminal hoặc IDE mở **trước** khi lưu key | Đóng hẳn rồi mở lại IDE. Hoặc tạm thời chạy `$env:XINGCHI_API_KEY="sk-..."` (PowerShell) trước khi gõ `codex` |
| `404 Model "…" is not supported by any configured account in this group` | Nhóm của key không có model đó, vì danh sách model đã đổi | Chạy lệnh `curl …/v1/models` để xem model, rồi `codex -m ten-model` hoặc sửa dòng `model =` trong `config.toml`. Chạy lại script cũng được |
| `403 client_not_allowed` | Gọi từ script, SDK, app chat hoặc gateway | Xingchi chỉ cho công cụ lập trình. Hãy dùng Codex, Kilo, Roo… trực tiếp |
| `400 chat_completions_disabled` | Công cụ đang gọi `/v1/chat/completions` | Dùng `wire_api = "responses"`, hoặc chọn provider hỗ trợ Responses API |
| `401` / `invalid api key` | Key sai, bị xoá hoặc bị tắt | Tạo key mới tại https://xingchiapi.com/keys |
| Codex đứng ở `Reconnecting to server…` | Thường do thiếu key hoặc mất mạng | Đọc dòng lỗi màu đỏ phía trên, xử lý theo các dòng trong bảng này |
| `codex : The term 'codex' is not recognized` | npm chưa thêm Codex vào PATH | Mở terminal mới. Nếu vẫn lỗi, chạy `npm config get prefix` và thêm thư mục đó vào PATH |
| Codex báo lỗi đọc `config.toml` | File bị lưu kèm BOM, hoặc lệnh bị dán nhầm vào file | Ghi lại file bằng script hoặc bằng lệnh ở Cách 2 |
| Script báo không chạy được vì *execution policy* | PowerShell chặn script tải về | Chạy bằng `powershell -ExecutionPolicy Bypass -File .\setup.ps1` |

## Bảo mật và quyền riêng tư

- **Mọi file Codex đọc đều được gửi tới Xingchi**, một dịch vụ bên thứ ba. Không mở Codex trong thư mục chứa dữ liệu khách hàng, hợp đồng, file `.env`, mật khẩu hay khoá riêng tư.
- Ghi vào `AGENTS.md` dòng *"Không đọc file .env, thư mục data/ và secrets/"*. Cách này chỉ giảm rủi ro, không chặn tuyệt đối.
- Không chia sẻ API key, không commit key lên GitHub. Lộ key thì xoá ngay tại trang Keys rồi tạo key mới.
- Khi Codex xin chạy lệnh, đọc kỹ lệnh trước khi đồng ý, nhất là các lệnh xoá file, `git push` hay cài phần mềm.
- Với dự án của công ty hay khách hàng, hỏi người quản lý trước khi gửi code qua dịch vụ bên thứ ba. Từ 01/01/2026, Việt Nam áp dụng Luật Bảo vệ dữ liệu cá nhân, nên cần cân nhắc khi chuyển dữ liệu cá nhân ra nước ngoài.

## Câu hỏi thường gặp

**Có mất tiền không?**
Hạn mức từ mã đổi thưởng là miễn phí. Mỗi request trừ vào số dư theo giá model nhân hệ số nhóm. Hết số dư thì phải nạp hoặc nhập thêm mã.

**Ưu đãi còn bao lâu?**
Không ai biết. Đây là chương trình của bên thứ ba và có thể dừng bất cứ lúc nào. Đừng để công việc quan trọng phụ thuộc hoàn toàn vào nó.

**Dùng key này cho chatbot, n8n, Dify hay app của tôi được không?**
Không. Xingchi chặn request không đến từ công cụ lập trình (lỗi `client_not_allowed`). Hãy dùng API chính thức của nhà cung cấp cho các trường hợp đó.

**Tạo nhiều tài khoản để lấy nhiều mã có được không?**
Không nên. Việc này thường vi phạm điều khoản và có thể làm tất cả tài khoản bị khoá. Chương trình **mời bạn bè** chính thức qua bot thì dùng bình thường.

**Đổi sang nhà cung cấp khác thế nào?**
Sửa `base_url`, `env_key` và `model` trong `~/.codex/config.toml`. Không cần cài lại Codex.

---

<sub>Thông tin trong hướng dẫn được kiểm tra ngày 21/11/2026 và có thể thay đổi. Phát hiện chỗ sai? Hãy mở Issue. · Script phát hành theo giấy phép [MIT](LICENSE).</sub>
