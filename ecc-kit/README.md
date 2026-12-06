# Комплект для Nexus (из ECC и Superpowers)

Небольшая выборка из [ECC](https://github.com/affaan-m/ECC) (лицензия MIT, см. `LICENSE-ECC`)
и три правила из [Superpowers](https://github.com/obra/superpowers) (лицензия MIT, см. `LICENSE-SUPERPOWERS`),
переведённая на русский и адаптированная под расширение Chrome.
Без хуков и без MCP-серверов: ничего не запускается само.

Отдельно ставится официальный плагин Google Chrome
[modern-web-guidance](https://github.com/GoogleChrome/modern-web-guidance) (Apache 2.0):
справочник по современному веб-коду и навык `chrome-extensions` с правилами для Manifest V3.

## Что внутри

| Файл | Что делает |
|---|---|
| `.claude/agents/planner.md` | Составляет план перед большой правкой. Код не пишет. |
| `.claude/agents/code-reviewer.md` | Проверяет правку перед сохранением: ошибки, безопасность, поломки других сайтов. |
| `.claude/agents/build-error-resolver.md` | Чинит упавшие проверки и ошибки загрузки расширения минимальными правками. |
| `.claude/commands/plan-step.md` | Команда `/plan-step <задача>`: план → ждёт вашего «да». |
| `.claude/commands/check.md` | Команда `/check`: проверки + ревью перед сохранением шага. |
| `.claude/rules/ecc-coding.md` | Общие правила кода и безопасности (загружаются в каждый сеанс). |
| `.claude/rules/superpowers-rules.md` | Три правила работы: «сначала причина, потом правка», «готово — только с доказательством», «проверяй замечания, прежде чем исправлять» (загружаются в каждый сеанс). |

Во всех файлах сказано: правила из `CLAUDE.md` проекта важнее.

## Как установить (на ноутбуке)

### Шаг 1. Плагин Google Chrome

1. Проверьте Node.js: в PowerShell выполните `node -v`. Нужна версия **22 или новее**
   (если меньше — обновите с https://nodejs.org).
2. По желанию отключите анонимную статистику, которую плагин отправляет в Google
   (имя агента, какие справки открывались, поисковые запросы Claude к справочнику; ваш код и сообщения не отправляются):
   ```powershell
   setx DISABLE_TELEMETRY 1
   ```
   После этого закройте и заново откройте терминал и Claude Code.
3. В Claude Code введите по очереди:
   ```
   /plugin marketplace add GoogleChrome/modern-web-guidance
   /plugin install modern-web-guidance@googlechrome
   /reload-plugins
   ```

### Шаг 2. Комплект

Откройте Claude Code в папке `Documents\nexus-project` и вставьте:

> Возьми комплект из ветки `claude/integration-dev-tool-4q3bxj` репозитория
> https://github.com/LLexFM/LLFM, папка `ecc-kit/`. Скопируй содержимое `ecc-kit/.claude/`
> в `.claude/` этого проекта (существующие файлы не перезаписывай — если имя совпадает, спроси меня),
> а `ecc-kit/LICENSE-ECC` и `ecc-kit/LICENSE-SUPERPOWERS` — в `.claude/`. Сверь оба файла из `rules/` с `CLAUDE.md`
> и покажи мне противоречия, если есть. В `CLAUDE.md` добавь короткий раздел
> «Порядок работы: /plan-step → правка → /check → сохранение». Проверь, что плагин
> modern-web-guidance установлен и навык `chrome-extensions` доступен. Затем пройдись по
> «Output Checklist» из навыка `chrome-extensions` по коду Nexus и покажи мне список найденного —
> **ничего не исправляй**, только отчёт. Потом сохрани установку комплекта отдельным шагом в историю.

## Как пользоваться

1. `/plan-step добавить поддержку сайта X` — получите план, ответьте «да».
2. Claude делает шаг.
3. `/check` — проверки и ревью. Если вердикт «можно сохранять» — шаг сохраняется в историю.
