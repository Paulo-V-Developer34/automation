# Teste básico de funcionamento do PowerShell

Write-Host "`n=== Teste de Funcionamento do PowerShell ===" -ForegroundColor Cyan

# Teste de variável
$nome = "PowerShell"
Write-Host "✓ Variável atribuída: nome = $nome" -ForegroundColor Green

# Teste de estrutura condicional
if ($nome -eq "PowerShell") {
    Write-Host "✓ Estrutura condicional funcionando corretamente" -ForegroundColor Green
} else {
    Write-Host "✗ Erro na estrutura condicional" -ForegroundColor Red
}

# Teste de loop
Write-Host "`n→ Testando loop for:"
for ($i = 1; $i -le 3; $i++) {
    Write-Host "  - Contador: $i"
}

# Teste de comando externo
Write-Host "`n→ Testando comando externo (Get-Date):"
$dataAtual = Get-Date
Write-Host "  - Data atual: $dataAtual"

# Teste de acesso ao sistema de arquivos
Write-Host "`n→ Testando acesso ao sistema de arquivos:"
$arquivoTeste = "$env:TEMP\teste-powershell.txt"
"Teste de funcionamento do PowerShell" | Out-File -FilePath $arquivoTeste -Encoding UTF8
if (Test-Path $arquivoTeste) {
    Write-Host "✓ Arquivo criado com sucesso em: $arquivoTeste" -ForegroundColor Green
} else {
    Write-Host "✗ Falha ao criar arquivo" -ForegroundColor Red
}

Write-Host "`n=== Teste concluído ===`n" -ForegroundColor Cyan
