<#
.SYNOPSIS
    Script de Configuração de Ambiente de Desenvolvimento no Windows.

.DESCRIPTION
    Detecta privilégios de administrador, instala/verifica Node.js via NVM, PostgreSQL, Git,
    configura variáveis de ambiente e registra log de execução.

.PARAMETER InstallPostgres
    Se informado (-InstallPostgres), instala PostgreSQL sem prompt interativo.

.EXAMPLE
    .\setup-dev.ps1 -InstallPostgres
#>

param(
    [switch]$InstallPostgres
)

# Inicia registro de atividades
Start-Transcript -Path "$env:TEMP\setup-dev.log" -Force

# Função para verificar se está executando como Admin
function Test-Administrator {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal   = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Verifica privilégios de administrador
if (-not (Test-Administrator)) {
    Write-Warning "Este script precisa ser executado como Administrador!"
    Write-Warning "Abra o PowerShell como Administrador e execute novamente."
    Stop-Transcript
    return
}

Write-Host "`n=== Configuração de Ambiente de Desenvolvimento ===`n" -ForegroundColor Cyan

# Etapa 1: Verificar Node.js
Write-Host "[1/5] Verificando instalação do Node.js..." -ForegroundColor Yellow
try {
    $nodeVersion = node --version 2>$null
    if ($nodeVersion) {
        Write-Host "✓ Node.js já instalado: $nodeVersion" -ForegroundColor Green
        $skipNodeInstall = $true
    } else {
        throw
    }
} catch {
    Write-Host "✗ Node.js não encontrado" -ForegroundColor Red
    $skipNodeInstall = $false
}
Write-Host ""

# Etapa 2: Instalar/verificar NVM e Node.js
if (-not $skipNodeInstall) {
    Write-Host "[2/5] Verificando NVM for Windows..." -ForegroundColor Yellow
    try {
        $nvmVersion = nvm version 2>$null
        if (-not $nvmVersion) { throw }
        Write-Host "✓ NVM instalado: $nvmVersion" -ForegroundColor Green
    } catch {
        Write-Host "✗ NVM não encontrado. Instalando..." -ForegroundColor Red

        $nvmVersion = "1.1.12"
        $nvmUrl     = "https://github.com/coreybutler/nvm-windows/releases/download/$nvmVersion/nvm-setup.exe"
        $nvmInstaller = "$env:TEMP\nvm-setup.exe"

        Write-Host "Baixando NVM v$nvmVersion..." -ForegroundColor Cyan
        Invoke-WebRequest -Uri $nvmUrl -OutFile $nvmInstaller -UseBasicParsing

        Write-Host "Instalando NVM..." -ForegroundColor Cyan
        Start-Process -FilePath $nvmInstaller -ArgumentList "/S" -Wait

        # Importa o módulo NVM para a sessão atual
        Import-Module "$env:APPDATA\nvm\nvm.ps1" -ErrorAction SilentlyContinue

        Write-Host "✓ NVM instalado com sucesso!" -ForegroundColor Green
    }

    Write-Host "Instalando Node.js v22.19.0 via NVM..." -ForegroundColor Cyan
    nvm install 22.19.0
    nvm use 22.19.0

    # Atualiza variáveis de ambiente no processo atual
    if (Get-Command refreshenv -ErrorAction SilentlyContinue) {
        refreshenv | Out-Null
    }

    $nodeVersion = node --version 2>$null
    Write-Host "✓ Node.js instalado: $nodeVersion" -ForegroundColor Green
} else {
    Write-Host "[2/5] Pulando instalação do Node.js (já instalado)" -ForegroundColor Green
}
Write-Host ""

# Etapa 3: PostgreSQL
Write-Host "[3/5] PostgreSQL" -ForegroundColor Yellow
if (-not $InstallPostgres) {
    $answer = Read-Host "Deseja instalar o PostgreSQL? (S/N)"
    $InstallPostgres = $answer -match '^[Ss]'
}

if ($InstallPostgres) {
    Write-Host "Verificando PostgreSQL..." -ForegroundColor Cyan

    $postgresInstalled = Get-ChildItem 'C:\Program Files\PostgreSQL\*\bin\psql.exe' -ErrorAction SilentlyContinue

    if ($postgresInstalled) {
        Write-Host "✓ PostgreSQL já está instalado" -ForegroundColor Green
    } else {
        Write-Host "Instalando PostgreSQL via Chocolatey..." -ForegroundColor Cyan

        if (-not (Get-Command choco -ErrorAction SilentlyContinue)) {
            Write-Host "Instalando Chocolatey..." -ForegroundColor Cyan
            Set-ExecutionPolicy Bypass -Scope Process -Force
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            Invoke-Expression ((New-Object Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
        }

        choco install postgresql -y
        Write-Host "✓ PostgreSQL instalado com sucesso!" -ForegroundColor Green

        # Garante que o serviço esteja iniciado
        Start-Service postgresql -ErrorAction SilentlyContinue
    }
} else {
    Write-Host "✓ Instalação do PostgreSQL ignorada" -ForegroundColor Yellow
}
Write-Host ""

# Etapa 4: Git
Write-Host "[4/5] Verificando Git..." -ForegroundColor Yellow
try {
    $gitVersion = git --version 2>$null
    if (-not $gitVersion) { throw }
    Write-Host "✓ Git já instalado: $gitVersion" -ForegroundColor Green
} catch {
    Write-Host "✗ Git não encontrado. Instalando via Chocolatey..." -ForegroundColor Red

    if (-not (Get-Command choco -ErrorAction SilentlyContinue)) {
        Write-Host "Instalando Chocolatey..." -ForegroundColor Cyan
        Set-ExecutionPolicy Bypass -Scope Process -Force
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-Expression ((New-Object Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))
    }

    choco install git -y

    # Atualiza variáveis de ambiente na sessão
    if (Get-Command refreshenv -ErrorAction SilentlyContinue) {
        refreshenv | Out-Null
    }

    $gitVersion = git --version 2>$null
    Write-Host "✓ Git instalado: $gitVersion" -ForegroundColor Green
}
Write-Host ""

# Etapa 5: Configuração das Variáveis de Ambiente
Write-Host "[5/5] Verificando variáveis de ambiente..." -ForegroundColor Yellow

$pathMachine = [Environment]::GetEnvironmentVariable("Path", "Machine")
$pathsToAdd  = @()

# Git
$gitPath = "C:\Program Files\Git\cmd"
if (Test-Path $gitPath -PathType Container) {
    if ($pathMachine -notlike "*$gitPath*") {
        $pathsToAdd += $gitPath
        Write-Host "→ Adicionando Git ao PATH" -ForegroundColor Cyan
    } else {
        Write-Host "✓ Git PATH já configurado" -ForegroundColor Green
    }
}

# PostgreSQL
$postgresBin = Get-ChildItem 'C:\Program Files\PostgreSQL\*\bin' -Directory -ErrorAction SilentlyContinue |
               Select-Object -First 1 -ExpandProperty FullName
if ($postgresBin) {
    if ($pathMachine -notlike "*$postgresBin*") {
        $pathsToAdd += $postgresBin
        Write-Host "→ Adicionando PostgreSQL ao PATH" -ForegroundColor Cyan
    } else {
        Write-Host "✓ PostgreSQL PATH já configurado" -ForegroundColor Green
    }
}

# NVM
$nvmPath = "$env:APPDATA\nvm"
if (Test-Path $nvmPath) {
    if ($pathMachine -notlike "*$nvmPath*") {
        $pathsToAdd += $nvmPath
        Write-Host "→ Adicionando NVM ao PATH" -ForegroundColor Cyan
    } else {
        Write-Host "✓ NVM PATH já configurado" -ForegroundColor Green
    }
}

# Node via NVM
try {
    $nodeExe = Get-Command node | Select-Object -ExpandProperty Source
    Write-Host "✓ Node executável encontrado em: $nodeExe" -ForegroundColor Green
} catch {
    Write-Host "⚠ Não foi possível localizar o node via NVM automaticamente" -ForegroundColor Yellow
}

# Aplica alterações no PATH de máquina
if ($pathsToAdd.Count -gt 0) {
    $newPath = $pathMachine + ";" + ($pathsToAdd -join ";")
    [Environment]::SetEnvironmentVariable("Path", $newPath, "Machine")
    Write-Host "✓ Variáveis de ambiente atualizadas no Machine PATH" -ForegroundColor Green
    Write-Warning "Reinicie o terminal ou faça logoff/login para aplicar as mudanças."
} else {
    Write-Host "✓ Todas as variáveis de ambiente já estavam configuradas" -ForegroundColor Green
}

Write-Host "`n=== Configuração Concluída ===`n" -ForegroundColor Cyan
Write-Host "Resumo:" -ForegroundColor White
Write-Host "  - Node.js: Configurado" -ForegroundColor Green
Write-Host "  - Git: Configurado" -ForegroundColor Green
if ($InstallPostgres) {
    Write-Host "  - PostgreSQL: Configurado" -ForegroundColor Green
}
Write-Host ""

Write-Host "Pressione qualquer tecla para sair..." -NoNewline
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")

Stop-Transcript

