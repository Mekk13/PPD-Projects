$param1 = $args[0]
$param2 = $args[1]
$param3 = $args[2]
$param4 = $args[3]

$suma = 0

if (!(Test-Path runsC.csv)){
    Set-Content runsC.csv 'Tip Matrice,Nr threads,Rulare,Timp executie,Corect'
}

for ($i = 0; $i -lt $param4; $i++){
    Write-Host "Rulare" ($i+1)
    $a = @(cmd /c .\$param1 $param2 $param3 2`>`&1)
    $corect = "da"
    if ($a -contains "WRONG RESULT") {
        Write-Host "WRONG RESULT"
        $corect = "nu"
    }
    Write-Host $a[$a.length-1]
    $suma += [double]$a[$a.length-1]
    Add-Content runsC.csv "$($param2),$($param3),$($i+1),$($a[$a.length-1]),$($corect)"
    Write-Host ""
}
$media = $suma / $i
Write-Host "Timp de executie mediu:" $media

if (!(Test-Path outC.csv)){
    New-Item outC.csv -ItemType File
    Set-Content outC.csv 'Tip Matrice,Nr threads,Timp executie'
}

Add-Content outC.csv "$($param2),$($param3),$($media)"
