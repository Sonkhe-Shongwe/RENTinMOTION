[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$IconPath,
    [Parameter(Mandatory)][string]$OutputDirectory
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
[void][IO.Directory]::CreateDirectory($OutputDirectory)

$graphite = [Drawing.ColorTranslator]::FromHtml('#0C0C0E')
$slate = [Drawing.ColorTranslator]::FromHtml('#27272B')
$purple = [Drawing.ColorTranslator]::FromHtml('#79658F')
$paper = [Drawing.ColorTranslator]::FromHtml('#F7F7F8')
$whiteInk = [Drawing.SolidBrush]::new($paper)
$mutedInk = [Drawing.SolidBrush]::new([Drawing.ColorTranslator]::FromHtml('#B9B6BF'))
$brandFont = [Drawing.Font]::new('Segoe UI Semibold', 15, [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
$supportFont = [Drawing.Font]::new('Segoe UI', 10, [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
$icon = [Drawing.Icon]::new($IconPath, 64, 64)
try {
    foreach ($asset in @(
        @{ Name = 'banner'; Height = 58; Left = 343; Width = 150; Icon = 29; IconY = 15; TextY = 19 },
        @{ Name = 'welcome'; Height = 312; Left = 0; Width = 164; Icon = 59; IconY = 77; TextY = 149 }
    )) {
        $bitmap = [Drawing.Bitmap]::new(493, $asset.Height, [Drawing.Imaging.PixelFormat]::Format24bppRgb)
        $canvas = [Drawing.Graphics]::FromImage($bitmap)
        $panel = [Drawing.Rectangle]::new($asset.Left, 0, $asset.Width, $asset.Height)
        $gradient = [Drawing.Drawing2D.LinearGradientBrush]::new($panel, $graphite, $slate, 70)
        $accent = [Drawing.SolidBrush]::new($purple)
        try {
            $canvas.Clear($paper)
            $canvas.TextRenderingHint = [Drawing.Text.TextRenderingHint]::AntiAliasGridFit
            $canvas.FillRectangle($gradient, $panel)
            $canvas.FillRectangle($accent, $asset.Left, 0, 3, $asset.Height)
            if ($asset.Name -eq 'banner') {
                $canvas.DrawIcon($icon, [Drawing.Rectangle]::new(353, $asset.IconY, $asset.Icon, $asset.Icon))
                $canvas.DrawString('RENTinMOTION', $brandFont, $whiteInk, 384, $asset.TextY)
            } else {
                $canvas.DrawIcon($icon, [Drawing.Rectangle]::new(53, $asset.IconY, $asset.Icon, $asset.Icon))
                $canvas.DrawString('RENTinMOTION', $brandFont, $whiteInk, 25, $asset.TextY)
                $canvas.DrawString('Fleet and rental management', $supportFont, $mutedInk, 16, 172)
            }
            $bitmap.Save((Join-Path $OutputDirectory ($asset.Name + '.bmp')), [Drawing.Imaging.ImageFormat]::Bmp)
        } finally {
            $accent.Dispose()
            $gradient.Dispose()
            $canvas.Dispose()
            $bitmap.Dispose()
        }
    }
} finally {
    $icon.Dispose()
    $supportFont.Dispose()
    $brandFont.Dispose()
    $mutedInk.Dispose()
    $whiteInk.Dispose()
}
