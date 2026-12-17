param(
  [Parameter(ValueFromRemainingArguments = $true)]
  [string[]]$FlutterArguments
)

$ErrorActionPreference = 'Stop'
$projectDirectory = $PSScriptRoot
$configPath = Join-Path $projectDirectory 'stock_agent.private.json'

if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
  throw 'Missing stock_agent.private.json. Copy stock_agent.private.example.json, then add the n8n Webhook Header Auth value.'
}

try {
  $config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
} catch {
  throw 'stock_agent.private.json is not valid JSON.'
}

if ([string]::IsNullOrWhiteSpace([string]$config.STOCK_AGENT_API_KEY)) {
  throw 'STOCK_AGENT_API_KEY is empty in stock_agent.private.json.'
}

Push-Location -LiteralPath $projectDirectory
try {
  & flutter run "--dart-define-from-file=$configPath" @FlutterArguments
  exit $LASTEXITCODE
} finally {
  Pop-Location
}
