<div align="center">

<img src="docs/images/banner.svg" alt="NInfer 4090: Qwen4-35B and Qwen3.8-27B on one RTX 4090, native Windows 11" width="100%">

### Run Qwen4-35B-A3B and Qwen3.8-27B on one RTX 4090, natively on Windows 11.

Unzip, download a model, double-click. An OpenAI- and Anthropic-compatible server on `127.0.0.1`,<br>
with a 262K-token context, vision, tool calls and JSON output: no WSL, no Python, no compiler.

[Quick start](#quick-start) · [Models](#models) · [Benchmarks](#benchmarks) · [Use it](#use-it) · [Troubleshooting](#troubleshooting)

[![Release](https://img.shields.io/github/v/release/vignesh191/ninfer-4090-windows?style=flat-square&color=76b900)](../../releases/latest)
![Windows 11](https://img.shields.io/badge/Windows%2011-native-0078d4?style=flat-square&logo=windows11&logoColor=white)
![RTX 4090](https://img.shields.io/badge/RTX%204090-24%20GB-76b900?style=flat-square&logo=nvidia&logoColor=white)
![CUDA 13](https://img.shields.io/badge/CUDA-13.4-76b900?style=flat-square)
[![License](https://img.shields.io/badge/license-Apache%202.0-blue?style=flat-square)](LICENSE)

</div>

---

- **Qwen4-35B-A3B at 216-228 tokens/s**, and still 215 tokens/s with a 210,000-token prompt in context.
- **The full 262,144-token window** for both models, on a card that also drives your monitors.
- **Pictures, tool calls, thinking and JSON Schema output** through the APIs your tools already speak.
- **Every model file pinned and checked.** Downloads resume, and nothing reaches `models\` until its SHA-256 matches.
- **Private by default.** The server listens on this PC only; nothing leaves it.

## Quick start

You need Windows 11, an RTX 4090, a current NVIDIA driver (R580 or newer) and the
[Visual C++ Redistributable (x64)](https://aka.ms/vs/17/release/vc_redist.x64.exe).

1. Download **`ninfer-4090-windows-v2.0.0.zip`** from [Releases](../../releases/latest) and unzip it.
2. Double-click **`download.bat`** and pick a model. Qwen4-35B is 31 GiB, the 27B is 19 GiB.
3. Double-click **`start.bat`**. When the console shows `engine ready`, the API is live at
   **`http://127.0.0.1:8080/v1`**.

Close the window, or press Ctrl+C, to stop it. Both scripts also take arguments:

```bat
download.bat qwen4
start.bat qwen4                 :: Qwen4-35B, fast preset
start.bat 27b long              :: Qwen3.8-27B with the full 262K window
start.bat qwen4 -Port 8091      :: another port
```

## Models

<table>
<tr><th></th><th>Qwen4-35B-A3B <sub>recommended</sub></th><th>Qwen3.8-27B</th></tr>
<tr><td>Type</td><td>Mixture of experts: 35B total, 3B active per token</td><td>Dense 27B</td></tr>
<tr><td>Download</td><td>30.9 GiB: UD-IQ4_XS weights plus a 10.7 GiB n-gram draft table</td><td>19.0 GiB</td></tr>
<tr><td>Request name</td><td><code>qwen4-35b-a3b</code></td><td><code>qwen3.8-27b</code></td></tr>
<tr><td>Presets</td><td>
<code>fast</code> (default): experts in system RAM with a 15 GB cache on the card, MTP drafting, 262K context. Needs about 24 GB of free RAM.<br>
<code>gpu</code>: everything on the card, no drafting, 262K context. For PCs with less RAM.
</td><td>
<code>fast</code> (default): DFlash2 drafting, 131K context. The fastest on code.<br>
<code>long</code>: MTP drafting, the full 262K context.
</td></tr>
<tr><td>Vision, tools, thinking</td><td>Yes</td><td>Yes</td></tr>
<tr><td>JSON Schema output</td><td>On</td><td>Add <code>--structured-output</code></td></tr>
</table>

The files are fetched from Hugging Face at fixed revisions and checked against the SHA-256 values in
[`scripts/models.ps1`](scripts/models.ps1). Both models are Apache 2.0.

## Benchmarks

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/bench-dark.svg">
  <img src="docs/images/bench-light.svg" alt="Decode speed in tokens per second. Qwen4-35B fast: code 228, prose 216. Qwen4-35B gpu: 199 and 199. Qwen3.8-27B fast: 232 and 106. Qwen3.8-27B long: 157 and 102." width="100%">
</picture>

Measured on December 5, 2026: RTX 4090 on PCIe 4.0 x16 that also drives the desktop, i9-14900KS,
64 GB RAM, Windows 11, driver 617.42. One request at a time, temperature 0, thinking off, with each
preset exactly as `start.bat` runs it.

| Model · preset | Context | Decode, code / prose | 26K-token prompt<br>prefill → decode | Longest prompt tested<br>prefill → decode | Load |
|---|--:|--:|--:|--:|--:|
| **Qwen4-35B · fast** | 262,144 | **228 / 216** tok/s | 6,945 → 205 | 210K: **7,385 → 215** | 16 s |
| Qwen4-35B · gpu | 262,144 | 199 / 199 | 7,641 → 187 | 210K: 6,427 → 170 | 14 s |
| Qwen3.8-27B · fast | 131,072 | 232 / 106 | 5,754 → 138 | 110K: 4,743 → 139 | 14 s |
| Qwen3.8-27B · long | 262,144 | 157 / 102 | 5,295 → 120 | 210K: 3,002 → 103 | 17 s |

Every preset also passed a tool call, two pictures (a photo and a screenshot read back to the cent) and a
multi-step reasoning question with thinking on. Drafting speeds up predictable text most, which is why code runs
faster than prose. Load times assume the model is already in the Windows file cache; the first start after a
reboot reads it from disk.

## Use it

Any OpenAI-compatible client works: set the base URL to `http://127.0.0.1:8080/v1`, any API key, and the
model's request name. The server also speaks the OpenAI Responses API (`/v1/responses`) and the Anthropic
Messages API (`/v1/messages`).

<details open>
<summary><b>PowerShell</b></summary>

```powershell
$body = @{
    model            = 'qwen4-35b-a3b'
    reasoning_effort = 'none'                     # none, low, medium, high, xhigh or max
    messages         = @(@{ role = 'user'; content = 'Explain a mixture-of-experts model in two sentences.' })
} | ConvertTo-Json -Depth 5
(Invoke-RestMethod http://127.0.0.1:8080/v1/chat/completions -Method Post `
    -ContentType 'application/json' -Body $body).choices[0].message.content
```
</details>

<details>
<summary><b>Python (openai)</b></summary>

```python
from openai import OpenAI

client = OpenAI(base_url="http://127.0.0.1:8080/v1", api_key="local")
reply = client.chat.completions.create(
    model="qwen4-35b-a3b",
    reasoning_effort="medium",
    messages=[{"role": "user", "content": "How many minutes from 9:47 to 13:15?"}],
)
print(reply.choices[0].message.content)
```
</details>

<details>
<summary><b>curl</b></summary>

```bat
curl http://127.0.0.1:8080/v1/chat/completions -H "Content-Type: application/json" ^
  -d "{\"model\":\"qwen4-35b-a3b\",\"reasoning_effort\":\"none\",\"messages\":[{\"role\":\"user\",\"content\":\"Hello\"}]}"
```
</details>

<details>
<summary><b>Pictures, tools and JSON output</b></summary>

- **Pictures:** send an `image_url` content part with a `data:image/png;base64,...` URL, as with any
  OpenAI vision model.
- **Tools:** standard `tools` and `tool_choice`. The answer comes back as `tool_calls`.
- **JSON:** `response_format` with `json_object` or `json_schema`. It is on for Qwen4; start the 27B
  with `start.bat 27b fast --structured-output` to use it there.
</details>

**Thinking.** Both models think before they answer unless told otherwise, and the thinking counts against
`max_tokens`. Send `reasoning_effort: "none"` for direct answers, or leave room for the thinking.

**Advanced.** `start.bat` passes any flag it doesn't know to the server, so all of `ninfer-serve --help`
(also in `help\ninfer-serve.txt`) is available, for example `start.bat qwen4 --api-key mysecret`.
`-Context N` sets the window yourself.

## Troubleshooting

<details>
<summary><b>"Not enough free VRAM for that context. Retrying with ..."</b></summary>

Another program is holding video memory: a game, a 3D app, or a browser with many tabs. The launcher steps
the context down until the model fits and tells you where it landed. To get the full window back, close the
other program and restart.
</details>

<details>
<summary><b>The log warns "exceeds its WDDM dedicated VRAM budget"</b></summary>

Windows is spilling video memory into system RAM, and everything slows down sharply. Start with a smaller
window, for example `start.bat qwen4 -Context 196608`, or free up video memory.
</details>

<details>
<summary><b>Qwen4 <code>fast</code> is slow, or the PC runs out of memory</b></summary>

The `fast` preset keeps the experts in system RAM, about 24 GB of it. On a PC with 32 GB or less, use
`start.bat qwen4 gpu`.
</details>

<details>
<summary><b>"model 'xyz' not found" (HTTP 404)</b></summary>

The `model` in your request must be the request name: `qwen4-35b-a3b` or `qwen3.8-27b`.
`http://127.0.0.1:8080/v1/models` shows the one that is running.
</details>

<details>
<summary><b>Windows blocks the program, or a download stops</b></summary>

The programs are not code-signed. If Windows marks the zip as downloaded from the internet, right-click it,
choose **Properties**, tick **Unblock**, then unzip again. Smart App Control, if it is on, may block unsigned
programs outright. An interrupted download picks up where it stopped when you run `download.bat` again.
</details>

## Security

- The server binds to `127.0.0.1`, so only this PC can reach it. `-ListenAddress` opens it to your network;
  add `--api-key` if you do.
- Check the zip against the `.sha256` file on the release page before you unzip it:
  `(Get-FileHash .\ninfer-4090-windows-v2.0.0.zip).Hash`. `SHA256SUMS.txt` inside lists every file.
- Model files are verified against pinned SHA-256 values before first use.

## License

Apache License 2.0: see [`LICENSE`](LICENSE) and [`NOTICE`](NOTICE). The release bundles FFmpeg, Mbed TLS,
zlib and the CUDA runtime libraries under their own licenses; their texts are in the zip's `licenses\` and
`backends\cuda13\` folders. Provided as is, without warranty of any kind.
