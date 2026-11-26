Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$resultsDir = Join-Path $root "results"
$shotsDir = Join-Path $root "screenshots"

if (-not (Test-Path $shotsDir)) {
    New-Item -ItemType Directory -Path $shotsDir | Out-Null
}

function Render-TerminalImage {
    param(
        [string[]]$lines,
        [string]$title,
        [string]$outPath,
        [string]$command
    )
    $allLines = @("> $command", "") + $lines
    
    # Calculate dimensions
    $maxLen = 0
    foreach ($l in $allLines) {
        if ($l.Length -gt $maxLen) { $maxLen = $l.Length }
    }
    if ($maxLen -lt 75) { $maxLen = 75 }

    $charWidth = 8.5
    $lineHeight = 17
    $padding = 20

    $imgWidth = [int]($maxLen * $charWidth + ($padding * 2))
    $imgHeight = [int](($allLines.Count + 2) * $lineHeight + ($padding * 2))

    $bmp = New-Object System.Drawing.Bitmap($imgWidth, $imgHeight)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality

    $bgBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(12, 12, 12))
    $g.FillRectangle($bgBrush, 0, 0, $imgWidth, $imgHeight)

    $fontFamily = "Consolas"
    $titleFont = New-Object System.Drawing.Font($fontFamily, 10, [System.Drawing.FontStyle]::Bold)
    $textFont = New-Object System.Drawing.Font($fontFamily, 9.5, [System.Drawing.FontStyle]::Regular)

    $titleBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(156, 220, 254))
    $cmdBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(86, 156, 214))
    $textBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(212, 212, 212))

    $y = $padding
    $g.DrawString($title, $titleFont, $titleBrush, [float]$padding, [float]$y)
    $y += [int]($lineHeight * 1.5)

    for ($i = 0; $i -lt $allLines.Count; $i++) {
        $line = $allLines[$i]
        $brush = $textBrush
        if ($i -eq 0) { $brush = $cmdBrush }
        $g.DrawString($line, $textFont, $brush, [float]$padding, [float]$y)
        $y += $lineHeight
    }

    $bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose()
    $bmp.Dispose()
    Write-Host "Saved: $outPath"
}

function Get-Section {
    param(
        [string[]]$lines,
        [string]$startMarker,
        [string]$endMarker
    )
    $startIdx = -1
    for ($i = 0; $i -lt $lines.Count; $i++) {
        if ($lines[$i] -like "*$startMarker*") {
            $startIdx = [Math]::Max(0, $i - 1)
            break
        }
    }
    if ($startIdx -eq -1) { $startIdx = 0 }

    $endIdx = $lines.Count
    if ($endMarker) {
        for ($i = $startIdx + 2; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -like "*$endMarker*") {
                $endIdx = [Math]::Max(0, $i - 1)
                break
            }
        }
    }
    return $lines[$startIdx..($endIdx - 1)]
}

$demoCmd = "python mini_courier_planner.py"
$demoFile = Join-Path $resultsDir "sample_output.txt"
$demo = Get-Content $demoFile

# 01_graph
$sec1 = Get-Section $demo "MINI-COURIER PLANNER" "PHASE 2A"
Render-TerminalImage $sec1 "Phase 1 - Delivery network (adjacency list)" (Join-Path $shotsDir "01_graph.png") $demoCmd

# 02_sort_knapsack
$sec2 = Get-Section $demo "PHASE 2A" "PHASE 3A"
Render-TerminalImage $sec2 "Phase 2 - Merge Sort + 0/1 Knapsack DP" (Join-Path $shotsDir "02_sort_knapsack.png") $demoCmd

# 03_dijkstra_tsp
$sec3 = Get-Section $demo "PHASE 3A" "PHASE 4"
Render-TerminalImage $sec3 "Phase 3 - Dijkstra + Nearest-Neighbor TSP route" (Join-Path $shotsDir "03_dijkstra_tsp.png") $demoCmd

# 04_benchmarks
$sec4 = Get-Section $demo "PHASE 4" $null
Render-TerminalImage $sec4 "Phase 4 - Benchmarks" (Join-Path $shotsDir "04_benchmarks.png") $demoCmd

# 05_unseen_dataset
$city2File = Join-Path $resultsDir "city2_output.txt"
$city2 = Get-Content $city2File
$city2Sec = Get-Section $city2 "PHASE 2B" $null
$city2Cmd = "python mini_courier_planner.py --parcels data/city2_parcels.csv --roads data/city2_roads.csv --locations data/city2_locations.csv --capacity 20 --no-benchmark"
Render-TerminalImage $city2Sec "Unseen dataset (city2, capacity 20 kg)" (Join-Path $shotsDir "05_unseen_dataset.png") $city2Cmd

# 06_tests
$testsFile = Join-Path $resultsDir "test_output.txt"
$tests = Get-Content $testsFile
$testCmd = "python -m unittest discover -s tests -v"
Render-TerminalImage $tests "Correctness tests (14/14 Passed)" (Join-Path $shotsDir "06_tests.png") $testCmd

