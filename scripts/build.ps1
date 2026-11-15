$repoDir = Split-Path -Parent $PSScriptRoot
$compilersDir = Join-Path (Split-Path -Parent $repoDir) "compilers"
$image = "iwillpinchu/judge0-four:master-local"

Write-Host "Building the four-language compiler image..."
docker build -t judge0-compilers-four:latest -f (Join-Path $compilersDir "Dockerfile.four-languages") $compilersDir
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Building the Judge0 application image..."
docker build --target production --build-arg COMPILER_IMAGE=judge0-compilers-four:latest -t $image $repoDir
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "Starting Judge0 on http://localhost:2358..."
$previousImage = $env:JUDGE0_IMAGE
try {
    $env:JUDGE0_IMAGE = $image
    docker compose -f (Join-Path $repoDir "docker-compose.yml") up -d
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
} finally {
    $env:JUDGE0_IMAGE = $previousImage
}
