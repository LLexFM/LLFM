# Start Nexus: daily pre-flight checks, then Claude Code in the project folder.
# Only reads and reports. Never commits, pushes, deletes or changes files.
# Usage: double-click "Start Nexus.bat", or: powershell -ExecutionPolicy Bypass -File start-nexus.ps1

param(
    [string]$Project = "",
    [switch]$NoTests,
    [switch]$NoClaude
)

$ErrorActionPreference = "Continue"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

function Ok($t)   { Write-Host "  [ok]   $t" -ForegroundColor Green }
function Warn($t) { Write-Host "  [!]    $t" -ForegroundColor Yellow; $script:warnings++ }
function Bad($t)  { Write-Host "  [X]    $t" -ForegroundColor Red; $script:errors++ }
$script:warnings = 0
$script:errors = 0

# --- Project folder ---------------------------------------------------------
if (-not $Project) {
    $candidates = @(
        (Split-Path -Parent $PSScriptRoot),
        (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)),
        (Join-Path $HOME "Documents\nexus-project")
    )
    foreach ($c in $candidates) {
        if ($c -and (Test-Path (Join-Path $c "nexus\manifest.json"))) { $Project = $c; break }
    }
}
if (-not $Project -or -not (Test-Path (Join-Path $Project "nexus\manifest.json"))) {
    Write-Host "Папка проекта Nexus не найдена. Укажите её: start-nexus.ps1 -Project <путь>" -ForegroundColor Red
    Read-Host "Enter — закрыть"
    exit 1
}
Set-Location $Project

Write-Host ""
Write-Host "=== Nexus: утренняя проверка ===" -ForegroundColor Cyan
Write-Host "  Папка: $Project"
Write-Host ""

# --- Tools ------------------------------------------------------------------
$node = Get-Command node -ErrorAction SilentlyContinue
if ($node) {
    $v = (& node -v) -replace '^v', ''
    $major = [int]($v.Split('.')[0])
    if ($major -ge 22) { Ok "Node.js $v" } else { Warn "Node.js $v — плагину modern-web-guidance нужен 22 или новее (https://nodejs.org)" }
} else { Bad "Node.js не найден (https://nodejs.org)" }

if (Get-Command git -ErrorAction SilentlyContinue) { Ok "git есть" } else { Bad "git не найден" }
if (Get-Command claude -ErrorAction SilentlyContinue) { Ok "Claude Code есть" } else { Warn "команда claude не найдена — запустите сеанс из приложения Claude (вкладка Code)" }

# --- Signing key must never be committed ------------------------------------
if (Test-Path "nexus.pem") {
    & git check-ignore -q nexus.pem 2>$null
    if ($LASTEXITCODE -eq 0) { Ok "nexus.pem исключён из git" } else { Bad "nexus.pem НЕ в .gitignore — не сохраняйте шаги, пока не исправите" }
}
$inHistory = & git log --all --format= --name-only -- "*.pem" "*.crx" 2>$null | Where-Object { $_ } | Sort-Object -Unique
if ($inHistory) { Bad "ключ или .crx есть в истории git: $($inHistory -join ', ') — ничего не отправляйте, напишите в облачный чат" }
else { Ok "в истории git нет файлов .pem и .crx" }

# --- Git state ---------------------------------------------------------------
$branch = (& git rev-parse --abbrev-ref HEAD 2>$null)
if ($branch) { Ok "ветка: $branch" }
$dirty = & git status --porcelain 2>$null
if ($dirty) {
    Warn "есть несохранённые изменения ($(@($dirty).Count) файл.) — прошлый сеанс мог не закончить шаг:"
    @($dirty) | Select-Object -First 10 | ForEach-Object { Write-Host "           $_" }
} else { Ok "несохранённых изменений нет" }

$remote = & git remote 2>$null
if ($remote) {
    $url = & git remote get-url (@($remote)[0]) 2>$null
    if ($url -match 'github\.com') { $where = "GitHub" } else { $where = "удалённый репозиторий ($url)" }
    $ahead = & git rev-list --count "@{u}..HEAD" 2>$null
    if ($LASTEXITCODE -eq 0) {
        if ([int]$ahead -gt 0) { Warn "$ahead шаг(ов) не отправлено в $where (git push)" } else { Ok "всё отправлено в $where" }
    } else { Warn "у ветки нет связи с $where (upstream не задан)" }
    if ($where -ne "GitHub") { Warn "резервная копия не на GitHub — при поломке ноутбука может пропасть" }
} else { Warn "нет репозитория на GitHub — у проекта нет резервной копии" }

$last = & git log -1 "--date=format:%d.%m.%Y %H:%M" "--format=%h %ad: %s" 2>$null
if ($last) { Write-Host "  Последний шаг: $last" }

# --- Tests -------------------------------------------------------------------
if (-not $NoTests -and $node -and (Test-Path "tests\run_all.js")) {
    Write-Host ""
    Write-Host "  Проверки (node tests/run_all.js)..." -ForegroundColor Cyan
    $out = & node tests/run_all.js 2>&1
    $code = $LASTEXITCODE
    $summary = @($out) | Where-Object { $_ -match 'прошло|passed|FAIL' } | Select-Object -Last 5
    $summary | ForEach-Object { Write-Host "           $_" }
    if ($code -eq 0) { Ok "все проверки прошли" } else { Bad "проверки упали (код $code) — начните сеанс с их разбора" }
}

# --- HANDOVER ----------------------------------------------------------------
if (Test-Path "docs\HANDOVER.md") {
    $ts = & git log -1 --format=%ct -- docs/HANDOVER.md 2>$null
    if ($ts) { $when = ([DateTimeOffset]::FromUnixTimeSeconds([int64]$ts)).LocalDateTime }
    else { $when = (Get-Item "docs\HANDOVER.md").LastWriteTime }
    $age = (Get-Date) - $when
    if ($age.TotalDays -gt 3) { Warn ("HANDOVER не обновлялся {0:N0} дн." -f $age.TotalDays) } else { Ok "HANDOVER на месте" }
} else { Bad "нет docs\HANDOVER.md" }

# --- Summary -----------------------------------------------------------------
Write-Host ""
if ($script:errors -gt 0) {
    Write-Host "Итог: ошибок $($script:errors), предупреждений $($script:warnings). Разберитесь с [X] прежде чем работать." -ForegroundColor Red
} elseif ($script:warnings -gt 0) {
    Write-Host "Итог: предупреждений $($script:warnings). Работать можно, но посмотрите на [!]." -ForegroundColor Yellow
} else {
    Write-Host "Итог: всё в порядке." -ForegroundColor Green
}
Write-Host ""
Write-Host "Напоминание: в Chrome — chrome://extensions → Nexus → «Обновить», если код менялся."
Write-Host "Контекст сеанса ~250 тыс. → «Обнови HANDOVER и журнал, сохрани шаг» → новый сеанс."
Write-Host ""

if ($NoClaude) { exit 0 }
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) { Read-Host "Enter — закрыть"; exit 0 }

$answer = Read-Host "Запустить Claude Code здесь? [Enter — да / n — нет, закрыть]"
if ($answer -match '^(n|н)') { exit 0 }

$prompt = "Прочитай docs/HANDOVER.md, раздел «Состояние сейчас». Перескажи в 3–5 строках, где мы остановились и какой следующий шаг, и жди моей команды. Ничего не меняй."
& claude $prompt
