Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$outPath = Join-Path $root "results/runtime_comparison.png"

$width = 1100
$height = 620
$bmp = New-Object System.Drawing.Bitmap($width, $height)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality

# Background
$bgBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
$g.FillRectangle($bgBrush, 0, 0, $width, $height)

# Fonts
$fontFamily = "Segoe UI"
$titleFont = New-Object System.Drawing.Font($fontFamily, 14, [System.Drawing.FontStyle]::Bold)
$subFont = New-Object System.Drawing.Font($fontFamily, 10, [System.Drawing.FontStyle]::Italic)
$labelFont = New-Object System.Drawing.Font($fontFamily, 10, [System.Drawing.FontStyle]::Bold)
$axisFont = New-Object System.Drawing.Font($fontFamily, 9.5, [System.Drawing.FontStyle]::Regular)
$legendFont = New-Object System.Drawing.Font($fontFamily, 9, [System.Drawing.FontStyle]::Regular)

# Colors & Brushes
$blackBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(30, 30, 30))
$grayPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(220, 220, 220), 1)
$axisPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(80, 80, 80), 1.5)
$whitePen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 1.2)

# Series definitions
$categories = @("Small (N=50)", "Medium (N=250)", "Large (N=600)", "X-Large (N=1200)")
$series = @(
    @{ Name = "0/1 Knapsack 2D O(N*W)"; Color = [System.Drawing.Color]::FromArgb(220, 53, 69); Values = @(0.515, 8.640, 41.271, 144.826) },
    @{ Name = "Knapsack 1D (Optimized) O(N*W)"; Color = [System.Drawing.Color]::FromArgb(253, 126, 20); Values = @(0.218, 4.122, 18.111, 60.661) },
    @{ Name = "Nearest-Neighbor TSP O(K*(V+E)log V + K^2)"; Color = [System.Drawing.Color]::FromArgb(111, 66, 193); Values = @(0.356, 4.341, 23.750, 60.246) },
    @{ Name = "Merge Sort O(N log N)"; Color = [System.Drawing.Color]::FromArgb(13, 110, 253); Values = @(0.209, 1.533, 4.414, 11.113) },
    @{ Name = "Single Dijkstra O((V+E) log V)"; Color = [System.Drawing.Color]::FromArgb(25, 135, 84); Values = @(0.030, 0.133, 0.158, 0.520) }
)

# Plot Area
$plotX = 85
$plotY = 75
$plotW = 680
$plotH = 470
$maxVal = 160.0

# Draw Title
$g.DrawString("Mini-Courier Planner: Algorithmic Runtime Scaling", $titleFont, $blackBrush, [float]85, [float]20)
$metaBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(100, 100, 100))
$g.DrawString("Candidate: Trijal Garg (2501010072) | Course: ETCCDA302 | K.R. Mangalam University", $subFont, $metaBrush, [float]85, [float]46)

# Draw Grid and Y Axis labels
$ySteps = 8
for ($i = 0; $i -le $ySteps; $i++) {
    $val = ($maxVal / $ySteps) * $i
    $yPos = $plotY + $plotH - ($val / $maxVal * $plotH)
    $g.DrawLine($grayPen, [float]$plotX, [float]$yPos, [float]($plotX + $plotW), [float]$yPos)
    $valStr = "{0:0} ms" -f $val
    $g.DrawString($valStr, $axisFont, $blackBrush, [float]25, [float]($yPos - 7))
}

# Draw X Axis labels
$xStep = $plotW / ($categories.Count - 1)
$xCoords = @()
for ($i = 0; $i -lt $categories.Count; $i++) {
    $xPos = $plotX + ($i * $xStep)
    $xCoords += $xPos
    $g.DrawLine($axisPen, [float]$xPos, [float]($plotY + $plotH), [float]$xPos, [float]($plotY + $plotH + 6))
    $catText = $categories[$i]
    $g.DrawString($catText, $axisFont, $blackBrush, [float]($xPos - 45), [float]($plotY + $plotH + 12))
}

# Draw Axes
$g.DrawLine($axisPen, [float]$plotX, [float]$plotY, [float]$plotX, [float]($plotY + $plotH))
$g.DrawLine($axisPen, [float]$plotX, [float]($plotY + $plotH), [float]($plotX + $plotW), [float]($plotY + $plotH))

# Axis titles
$g.DrawString("Execution Time (ms)", $labelFont, $blackBrush, [float]25, [float]($plotY - 25))
$g.DrawString("Workload Scale (Increasing Parcels N, Van Capacity W, Nodes V)", $labelFont, $blackBrush, [float]($plotX + 120), [float]($plotY + $plotH + 38))

# Draw Series Lines and Symbols
foreach ($s in $series) {
    $color = $s.Color
    $pen = New-Object System.Drawing.Pen($color, 2.4)
    $brush = New-Object System.Drawing.SolidBrush($color)
    $pts = @()

    for ($i = 0; $i -lt $s.Values.Count; $i++) {
        $x = $xCoords[$i]
        $y = $plotY + $plotH - (($s.Values[$i] / $maxVal) * $plotH)
        $pts += (New-Object System.Drawing.PointF([float]$x, [float]$y))
    }

    # Draw lines
    for ($i = 0; $i -lt $pts.Count - 1; $i++) {
        $g.DrawLine($pen, $pts[$i], $pts[$i+1])
    }

    # Draw points
    foreach ($pt in $pts) {
        $sz = 8
        $g.FillEllipse($brush, [float]($pt.X - $sz/2), [float]($pt.Y - $sz/2), [float]$sz, [float]$sz)
        $g.DrawEllipse($whitePen, [float]($pt.X - $sz/2), [float]($pt.Y - $sz/2), [float]$sz, [float]$sz)
    }
}

# Draw Legend Box on the right
$legX = 785
$legY = 120
$legW = 300
$legH = 260
$legBoxBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(248, 249, 250))
$legBoxPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(200, 200, 200), 1)
$g.FillRectangle($legBoxBrush, $legX, $legY, $legW, $legH)
$g.DrawRectangle($legBoxPen, $legX, $legY, $legW, $legH)

$g.DrawString("Algorithmic Components:", $labelFont, $blackBrush, [float]($legX + 12), [float]($legY + 12))

$ly = $legY + 40
foreach ($s in $series) {
    $pen = New-Object System.Drawing.Pen($s.Color, 2.5)
    $brush = New-Object System.Drawing.SolidBrush($s.Color)

    $g.DrawLine($pen, [float]($legX + 15), [float]($ly + 7), [float]($legX + 45), [float]($ly + 7))
    $g.FillEllipse($brush, [float]($legX + 26), [float]($ly + 3), [float]8, [float]8)

    $g.DrawString($s.Name, $legendFont, $blackBrush, [float]($legX + 52), [float]$ly)
    $ly += 38
}

$bmp.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose()
$bmp.Dispose()
Write-Host "Generated fresh chart: $outPath"
