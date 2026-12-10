$exe = "x64\Release\cpp.exe"
$runs = 10

$cases = @(
    @{ name = "10x10"; threads = @(2) },
    @{ name = "1000x1000"; threads = @(2, 4, 8, 16) },
    @{ name = "10000x10000"; threads = @(2, 4, 8, 16) }
)

foreach ($c in $cases) {
    Write-Host "=== $($c.name) sequential ==="
    .\runC.ps1 $exe $c.name 0 $runs

    foreach ($p in $c.threads) {
        Write-Host "=== $($c.name) $p ==="
        .\runC.ps1 $exe $c.name $p $runs
    }
}
