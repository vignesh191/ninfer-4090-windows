NInfer 4090 for Windows  v2.0.0
================================

Qwen4-35B-A3B and Qwen3.8-27B on one RTX 4090, natively on Windows 11.
OpenAI- and Anthropic-compatible server on http://127.0.0.1:8080/v1

Needs: Windows 11, an RTX 4090, an NVIDIA driver R580 or newer, and the
Visual C++ Redistributable (x64): https://aka.ms/vs/17/release/vc_redist.x64.exe

1. download.bat     pick a model; it is downloaded into models\ and verified
2. start.bat        serve it; wait for "engine ready" in the console
3. Point any OpenAI-compatible client at http://127.0.0.1:8080/v1

Request names: qwen4-35b-a3b, qwen3.8-27b

  start.bat qwen4            Qwen4-35B, fast preset (experts in RAM, needs ~24 GB free)
  start.bat qwen4 gpu        Qwen4-35B, everything on the card
  start.bat 27b              Qwen3.8-27B, fast preset (131K context)
  start.bat 27b long         Qwen3.8-27B, 262K context
  start.bat qwen4 -Port 8091 -Context 131072 --api-key mysecret

Any other flag goes to the server; help\ninfer-serve.txt lists them all.
SHA256SUMS.txt lists the hash of every file in this folder.
Licenses: licenses\ and backends\cuda13\NVIDIA-CUDA-EULA.txt

Full guide: https://github.com/vignesh191/ninfer-4090-windows
