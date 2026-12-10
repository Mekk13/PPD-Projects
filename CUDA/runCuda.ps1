param([int]$n)

if ($n -notin @(10, 1000, 10000)) {
    throw "Enter 10, 1000, or 10000."
}

$size = "${n}x${n}"

if ($n -eq 10) {
    $chunks = @(1, 4, 10)
} elseif ($n -eq 1000) {
    $chunks = @(1, 4, 16, 64, 256)
} else {
    $chunks = @(4, 16, 64, 256, 512)
}

$runs = 10

if (!(Test-Path ".\cuda.exe")) {
    throw "Build cuda.exe first."
}

if (!(Test-Path ".\sequential\cpu.exe")) {
    throw "Build sequential\cpu.exe first."
}

# Generate the input only if it is missing.
if (!(Test-Path ".\data\date_${size}.txt")) {
    if (!(Test-Path ".\generator\generator.exe")) {
        throw "Build generator\generator.exe first."
    }

    Push-Location .\generator
    try {
        .\generator.exe
        if ($LASTEXITCODE -ne 0) {
            throw "Generator failed."
        }
    }
    finally {
        Pop-Location
    }

    if (!(Test-Path ".\data\date_${size}.txt")) {
        throw "Generator did not create date_${size}.txt."
    }
}

# Run the sequential version 10 times.
$cpuResults = @()
$cpuSum = 0.0

Push-Location .\sequential
try {
    for ($i = 1; $i -le $runs; $i++) {
        $output = @(& .\cpu.exe $size 0)

        if ($LASTEXITCODE -ne 0) {
            throw "Sequential run $i failed."
        }

        $time = [double]::Parse(
            [string]$output[-1],
            [cultureinfo]::InvariantCulture
        )

        $cpuSum += $time
        $cpuResults += [pscustomobject]@{
            Matrix = $size
            Run = $i
            TimeMs = $time
        }
    }
}
finally {
    Pop-Location
}

$cpuAverage = $cpuSum / $runs
Write-Host "$size, sequential average = $cpuAverage ms"
$cpuResults | Export-Csv "cpu_runs_${size}.csv" -NoTypeInformation

# Run the CUDA version 10 times for each b.
$cudaResults = @()

foreach ($b in $chunks) {
    $sum = 0.0

    for ($i = 1; $i -le $runs; $i++) {
        $output = @(& .\cuda.exe $size $b)

        if ($LASTEXITCODE -ne 0 -or $output -contains "WRONG RESULT") {
            throw "CUDA failed: $size, b=$b, run=$i."
        }

        $time = [double]::Parse(
            [string]$output[-1],
            [cultureinfo]::InvariantCulture
        )

        $sum += $time
        $cudaResults += [pscustomobject]@{
            Matrix = $size
            b = $b
            Run = $i
            TimeMs = $time
        }
    }

    $cudaAverage = $sum / $runs
    Write-Host "$size, b=$b, average = $cudaAverage ms"
}

$cudaResults | Export-Csv "cuda_runs_${size}.csv" -NoTypeInformation