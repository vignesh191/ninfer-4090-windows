# The two models this package is built and tested for, each pinned to exact files on Hugging Face,
# and the server presets measured for them on an RTX 4090 that also drives the desktop.
# Dot-sourced by download.ps1 and start.ps1; edit here and both follow.

$Models = [ordered]@{
    'qwen4' = @{
        Name     = 'Qwen4-35B-A3B'
        Id       = 'qwen4-35b-a3b'            # the "model" every request names
        Summary  = 'MoE, 35B total / 3B active, vision, MTP drafting'
        Files    = @(
            @{ Repo   = 'WaveCut/Qwen4-35B-A3B-UD-IQ4_XS-NInfer-v3'
               Rev    = '6711ad66669d2fcde85dd93851dbff2268c1ac8a'
               File   = 'Qwen4-35B-A3B-UD-IQ4_XS-ninfer-v3.ninfer'
               Size   = 21638727424
               Sha256 = '459e95f6b2699530268a5c631b23ed636c5d1dfffd725198303f581694ac9edd' },
            @{ Repo   = 'WaveCut/Qwen4-35B-A3B-ngram-table-NInfer-v3'
               Rev    = '4ea4fc26872a7bf223138692e79fd7dc73c3d740'
               File   = 'Qwen4-35B-A3B-ngram-table-IQ4_NL-ninfer-v3.ninfer'
               Size   = 11520262144
               Sha256 = '3e80ff27db61a06ada8e8357b68be81318159396b86e38254c9fa235d56c7c24' }
        )
        # The model file, then the n-gram table it reads beside it.
        Args     = { param($f, $ctx) @($f[0], '--ngram-table', $f[1], '--max-context', $ctx, '--kv-dtype', 'int8', '--vision',
                                       '--structured-output') }
        Default  = 'fast'
        Presets  = [ordered]@{
            fast = @{ Context = 262144
                      Note    = 'experts in RAM, MTP drafting: the fastest (needs ~24 GB free RAM)'
                      Args    = @('--expert-residency', 'host') }
            gpu  = @{ Context = 262144
                      Note    = 'everything on the card, no drafting: for PCs short on RAM'
                      Args    = @('--spec', 'none') }
        }
    }
    '27b' = @{
        Name     = 'Qwen3.8-27B'
        Id       = 'qwen3.8-27b'
        Summary  = 'dense 27B, vision, MTP and DFlash2 drafting'
        Files    = @(
            @{ Repo   = 'neroued/Qwen3.8-27B-NInfer'
               Rev    = '337b691c109e60d67dc6213902d19d27d10acff9'
               File   = 'qwen3_8_27b.ninfer'
               Size   = 20437521664
               Sha256 = '81f924d440c27261d820c19a9f8d45794c5aee410f8a68bd358133fa8c0375da' }
        )
        Args     = { param($f, $ctx) @($f[0], '--max-context', $ctx, '--kv-capacity', $ctx, '--kv-dtype', 'rk4v4', '--embedding-q4',
                                       '--gdn-state-fp16', '--prefill-cublas', '--vision', '--vision-residency', 'overlay') }
        Default  = 'fast'
        Presets  = [ordered]@{
            fast = @{ Context = 131072
                      Note    = 'DFlash2, 7 drafts: the fastest decode'
                      Args    = @('--spec', 'dflash2', '--draft-tokens', '7', '--lm-head-draft', '--prefill-chunk', '4096') }
            long = @{ Context = 262144
                      Note    = 'MTP, 3 drafts: the full native window'
                      Args    = @('--spec', 'mtp', '--draft-tokens', '3', '--lm-head-draft', '--lm-head-q6', '--prefill-chunk', '2048') }
        }
    }
}
