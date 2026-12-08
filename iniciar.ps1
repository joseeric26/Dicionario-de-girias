$ErrorActionPreference = 'Stop'

$jdkPeloCaminho = Get-Command javac.exe -ErrorAction SilentlyContinue
$jdkDoUsuario = Get-ChildItem -LiteralPath (Join-Path $env:USERPROFILE '.jdks') -Directory -ErrorAction SilentlyContinue
$candidatos = @($env:JAVA_HOME) + @($jdkDoUsuario.FullName)
if ($jdkPeloCaminho) {
    $candidatos += Split-Path -Parent (Split-Path -Parent $jdkPeloCaminho.Source)
}

$jdk = foreach ($pasta in ($candidatos | Where-Object { $_ } | Select-Object -Unique)) {
    $compilador = Join-Path $pasta 'bin\javac.exe'
    if (Test-Path -LiteralPath $compilador) {
        $versao = & $compilador -version 2>$null
        if ($versao -match '^javac (\d+)' -and [int]$Matches[1] -ge 17) {
            $pasta
            break
        }
    }
}

if (!$jdk) {
    throw 'JDK 17 ou superior ausente. Instale um JDK e configure JAVA_HOME.'
}
$maven = Get-Command mvn.cmd -ErrorAction SilentlyContinue
if (!$maven) {
    throw 'Maven ausente. Adicione a pasta bin do Maven ao PATH.'
}

$javaAnterior = $env:JAVA_HOME
$senhaAnterior = $env:DB_PASSWORD
$raizTemporaria = (Get-Item -LiteralPath ([System.IO.Path]::GetTempPath())).FullName.TrimEnd('\')
$pastaBuild = New-Item -ItemType Directory -Path (Join-Path $raizTemporaria ("falatorio-build-" + [guid]::NewGuid()))
try {
    $env:JAVA_HOME = $jdk
    $projeto = Join-Path $PSScriptRoot 'api\pom.xml'
    & $maven.Source -f $projeto "-Dfalatorio.build.directory=$($pastaBuild.FullName)" package
    if ($LASTEXITCODE -ne 0) {
        throw "O Maven falhou com codigo $LASTEXITCODE. Veja o primeiro erro acima."
    }

    if ([string]::IsNullOrEmpty($env:DB_PASSWORD)) {
        $usuarioBanco = if ($env:DB_USER) { $env:DB_USER } else { 'falatorio_app' }
        $senhaBanco = Read-Host "Senha do PostgreSQL para $usuarioBanco" -AsSecureString
        $env:DB_PASSWORD = [System.Net.NetworkCredential]::new('', $senhaBanco).Password
    }

    $java = Join-Path $jdk 'bin\java.exe'
    $jar = Join-Path $pastaBuild.FullName 'falatorio-api-0.0.1-SNAPSHOT.jar'
    & $java -jar $jar --server.address=127.0.0.1
    if ($LASTEXITCODE -ne 0) {
        throw "A aplicacao encerrou com codigo $LASTEXITCODE. Confira o erro acima."
    }
} finally {
    $env:JAVA_HOME = $javaAnterior
    $env:DB_PASSWORD = $senhaAnterior
    if ($pastaBuild.Parent.FullName -eq $raizTemporaria) {
        Remove-Item -LiteralPath $pastaBuild.FullName -Recurse -Force -ErrorAction SilentlyContinue
    }
}
