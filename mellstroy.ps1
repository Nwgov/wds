param(
    [string]$Base = "https://raw.githubusercontent.com/Nwgov/wds/refs/heads/main",
    [string]$ImageName = "mellstroy.jpg",
    [string]$AudioName = "meme.mp3",
    [int]$FakeMs = 1700,
    [int]$FlipMs = 3500,
    [string]$AfterText = "Шутка :D Это был не вирус, а Меллстрой!"
)

$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class LhMci {
    [DllImport("winmm.dll", CharSet = CharSet.Auto)]
    public static extern int Send(string command, StringBuilder buffer, int bufferSize, IntPtr hwnd);
    public static string Cmd(string command) {
        var sb = new StringBuilder(256);
        Send(command, sb, 256, IntPtr.Zero);
        return sb.ToString();
    }
}
"@ -ErrorAction SilentlyContinue

$work = Join-Path $env:TEMP ("lhmell_" + (Get-Random -Minimum 1000 -Maximum 9999))
New-Item -ItemType Directory -Path $work -Force | Out-Null
$scriptDir = $PSScriptRoot
$imgPath = Join-Path $work $ImageName
$audioPath = Join-Path $work $AudioName

$localImg = $null
if ($scriptDir) { $localImg = Join-Path $scriptDir $ImageName }
if ($localImg -and (Test-Path -LiteralPath $localImg)) {
    $imgPath = $localImg
} else {
    try { Invoke-WebRequest -Uri ($Base.TrimEnd('/') + "/" + $ImageName) -OutFile $imgPath -UseBasicParsing } catch {}
}

$localAudio = $null
if ($scriptDir) { $localAudio = Join-Path $scriptDir $AudioName }
if ($localAudio -and (Test-Path -LiteralPath $localAudio)) {
    $audioPath = $localAudio
} else {
    try { Invoke-WebRequest -Uri ($Base.TrimEnd('/') + "/" + $AudioName) -OutFile $audioPath -UseBasicParsing } catch {}
}

# --- Fake installer window ---
$fakeForm = New-Object System.Windows.Forms.Form
$fakeForm.Text = 'Mellstroy.exe'
$fakeForm.ClientSize = [System.Drawing.Size]::new(420, 160)
$fakeForm.StartPosition = 'CenterScreen'
$fakeForm.FormBorderStyle = 'FixedDialog'
$fakeForm.MaximizeBox = $false
$fakeForm.MinimizeBox = $false
$fakeForm.ControlBox = $false
$fakeForm.BackColor = [System.Drawing.Color]::FromArgb(24, 24, 28)
$fakeForm.ForeColor = 'White'
$fakeForm.Font = [System.Drawing.Font]::new('Segoe UI', 10)
$fakeForm.TopMost = $true

$lblTitle = New-Object System.Windows.Forms.Label
$lblTitle.Text = 'Загрузка мемов Меллстроя...'
$lblTitle.AutoSize = $true
$lblTitle.Location = [System.Drawing.Point]::new(24, 24)
$lblTitle.ForeColor = 'White'
$fakeForm.Controls.Add($lblTitle)

$progress = New-Object System.Windows.Forms.ProgressBar
$progress.Minimum = 0
$progress.Maximum = 100
$progress.Value = 0
$progress.Location = [System.Drawing.Point]::new(24, 62)
$progress.Size = [System.Drawing.Size]::new(370, 26)
$fakeForm.Controls.Add($progress)

$lblHint = New-Object System.Windows.Forms.Label
$lblHint.Text = 'Не выключайте компьютер'
$lblHint.AutoSize = $true
$lblHint.Location = [System.Drawing.Point]::new(24, 104)
$lblHint.ForeColor = [System.Drawing.Color]::FromArgb(160, 160, 170)
$fakeForm.Controls.Add($lblHint)

$step = [Math]::Max(1, [int]([Math]::Ceiling(100.0 / [Math]::Max(1, $FakeMs / 70.0))))
$fakeTimer = New-Object System.Windows.Forms.Timer
$fakeTimer.Interval = 70
$fakeTimer.Add_Tick({
    $progress.Value = [Math]::Min(100, $progress.Value + $step)
    if ($progress.Value -ge 100) { $fakeTimer.Stop(); $fakeForm.Close() }
})
$fakeTimer.Start()
[System.Windows.Forms.Application]::Run($fakeForm)
$fakeTimer.Stop()
$fakeForm.Dispose()

Start-Sleep -Milliseconds 120

# --- Capture and rotate the screen (fake flip, no real display changes) ---
$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$shot = [System.Drawing.Bitmap]::new([int]$b.Width, [int]$b.Height)
$g = [System.Drawing.Graphics]::FromImage($shot)
$g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
$g.Dispose()
$shot.RotateFlip([System.Drawing.RotateFlipType]::Rotate180FlipNone)

$canvas = [System.Drawing.Bitmap]::new([int]$b.Width, [int]$b.Height)
$cg = [System.Drawing.Graphics]::FromImage($canvas)
$cg.DrawImage($shot, 0, 0, $b.Width, $b.Height)
$shot.Dispose()

if (Test-Path -LiteralPath $imgPath) {
    try {
        $meme = [System.Drawing.Image]::FromFile($imgPath)
        $meme.RotateFlip([System.Drawing.RotateFlipType]::Rotate180FlipNone)
        $maxW = [double]$b.Width * 0.55
        $maxH = [double]$b.Height * 0.65
        $scale = [Math]::Min($maxW / $meme.Width, $maxH / $meme.Height)
        $mw = [int]($meme.Width * $scale)
        $mh = [int]($meme.Height * $scale)
        $mx = [int](($b.Width - $mw) / 2)
        $my = [int](($b.Height - $mh) / 2)
        $cg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $cg.DrawImage($meme, $mx, $my, $mw, $mh)
        $meme.Dispose()
    } catch {}
} else {
    $size = [single]([Math]::Min($b.Width, $b.Height) * 0.14)
    $font = [System.Drawing.Font]::new('Arial', $size, [System.Drawing.FontStyle]::Bold)
    $brush = [System.Drawing.Brushes]::Orange
    $sf = [System.Drawing.StringFormat]::new()
    $sf.Alignment = 'Center'
    $sf.LineAlignment = 'Center'
    $cg.DrawString('MELLSTROY', $font, $brush, [System.Drawing.RectangleF]::new(0, 0, $b.Width, $b.Height), $sf)
    $font.Dispose()
    $sf.Dispose()
}
$cg.Dispose()

# --- Fullscreen flipped view + meme sound ---
$flipForm = New-Object System.Windows.Forms.Form
$flipForm.FormBorderStyle = 'None'
$flipForm.StartPosition = 'Manual'
$flipForm.Bounds = $b
$flipForm.TopMost = $true
$flipForm.BackColor = 'Black'
$flipForm.KeyPreview = $true
$flipForm.ShowInTaskbar = $false

$pb = New-Object System.Windows.Forms.PictureBox
$pb.Dock = 'Fill'
$pb.SizeMode = 'Zoom'
$pb.Image = $canvas
$pb.Add_Click({ $flipForm.Close() })
$flipForm.Controls.Add($pb)
$flipForm.Add_Click({ $flipForm.Close() })
$flipForm.Add_KeyDown({ if ($_.KeyCode -eq [System.Windows.Forms.Keys]::Escape) { $flipForm.Close() } })

$soundPlayer = $null
$mciUsed = $false
if (Test-Path -LiteralPath $audioPath) {
    $ext = [System.IO.Path]::GetExtension($audioPath).ToLowerInvariant()
    if ($ext -eq '.wav') {
        try {
            $soundPlayer = New-Object System.Media.SoundPlayer -ArgumentList $audioPath
            $soundPlayer.Play()
        } catch {}
    } else {
        try {
            [LhMci]::Cmd("open `"$audioPath`" type mpegvideo alias lhmeme") | Out-Null
            [LhMci]::Cmd("play lhmeme") | Out-Null
            $mciUsed = $true
        } catch {}
    }
}

$flipTimer = New-Object System.Windows.Forms.Timer
$flipTimer.Interval = [Math]::Max(1000, $FlipMs)
$flipTimer.Add_Tick({ $flipTimer.Stop(); $flipForm.Close() })
$flipTimer.Start()
[System.Windows.Forms.Application]::Run($flipForm)
$flipTimer.Stop()

if ($soundPlayer) { try { $soundPlayer.Stop() } catch {} }
if ($mciUsed) {
    [LhMci]::Cmd("stop lhmeme") | Out-Null
    [LhMci]::Cmd("close lhmeme") | Out-Null
}

try { $pb.Image = $null } catch {}
try { $flipForm.Dispose() } catch {}
try { $canvas.Dispose() } catch {}
Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue

[System.Windows.Forms.MessageBox]::Show($AfterText, "Mellstroy.exe") | Out-Null
