# Разработка: структура, FSM, деплой

## Дерево (коротко)

```text
lua/
├── autorun/server/sv_geminibots_loader.lua  -- порядок загрузки
├── autorun/client/cl_geminibots_loader.lua
└── geminibots/
    ├── sh_config.lua, sh_convars.lua, sh_bot_names.lua, sh_skill_presets.lua
    ├── client/  cl_settings.lua (окно), cl_qmenu.lua (кнопка в Q),
    │            cl_theme.lua, cl_icons.lua, cl_arsenal.lua, cl_esp.lua,
    │            cl_trajectory.lua, cl_avatars.lua, cl_navwarn.lua
    └── server/
        ├── core/        менеджер, лодаут, скилл, внешность, админ, ESP,
        │               команды, имена, логгер
        ├── chat/        паки, чат, дуэли
        ├── navigation/  навмеш (A*), навигатор
        ├── perception/  зрение/слух, память, NPC-адаптеры (+npcs/)
        ├── combat/      прицел, селектор, подбор (scavenger), бой,
        │               адаптеры (+packs/), читеры
        ├── compat/      murder, hl2mp, swcs, c4, drones, lvs
        └── brain/       FSM, кастомные состояния, states/:
                        idle, wander, combat, flee, investigate, plant, defuse
                         enter_vehicle, drive_vehicle, repair_vehicle (compat/sv_lvs.lua)
                         evade_vehicle (compat/sv_lvs_tactics.lua)
```

## Свои FSM-состояния (способ для пользователей)

Файл-возврат таблицы в `data/geminibots/states/<имя>.lua` (пример `_example.lua` создается сам, файлы с `_` не грузятся):

```lua
local State = {}
function State:Enter(bot) end
function State:Update(bot, dt)
    -- GeminiBots.FSM:SetState(bot, "combat")
end
function State:Exit(bot) end
return State
```

Имя встроенного состояния его перекроет. Тумблеры — раздел «Состояния FSM» в админке (выкл = уход в `idle`, сам `idle` заблокирован), конвар `geminibots_disabled_states`. Команды: `geminibots_states_list`, `_reload`, `geminibots_bot_state <ник> <состояние>`.

Правка `stateFiles` в загрузчике — способ для разработчиков (состояния из кода аддона).

## Деплой и Lua

После изменений аддона выполняем проверки и деплой в локальную установку Garry's Mod. Это постоянное пожелание пользователя; правила для агента записаны в `AGENTS.md`. Служебные папки `.git`, `.zcode`, `tools` и файл `AGENTS.md` в игровой аддон не копируем.

`tools/deploy_to_gmod.bat` ищет установку (реестр Steam → `libraryfolders.vdf` → диски), вручную путь задаётся переменной `GEMINIBOTS_GMOD_ADDON`. Затем `deploy_files.ps1` проверяет конечную папку `garrysmod/addons/geminibots`, наличие `gameinfo.txt` и отсутствие перенаправляющих ссылок в назначении. Копируются только `lua`, `materials`, `data`, `thirdparty` и корневые файлы аддона; удаления файлов назначения нет. Каждый файл сверяется по SHA256, ошибка возвращает ненулевой код. Серверный и клиентский Lua применяется после смены карты. Заметки по движку: Lua-паттерны без `|`; `SetBool` реплицированных конваров на клиенте падает (писать через `RunConsoleCommand`); `net.WriteTable` переполняется на больших паках (чанки); поле порядка ESP сервер↔клиент обязано совпадать.

## Перфоманс

Трейсы — главная валюта: конус зрения считается до LOS, LOS кэшируется на тик, гейт наводки — только в тики выстрела, сканы ботов рассинхронизированы джиттером, трейс приседа — каждый 3-й тик, списки NPC/стволов — кэши на 1–2 сек.

## Проверка синтаксиса

Стоковый Lua 5.1 (берется с lua.org, нужны `lua`/`luac`): `continue` из GLua гасится предобработкой, скрипт — локальный `tools/check_syntax.lua` (папка `tools/` только для разработки, в гит не едет):
```console
lua tools/check_syntax.lua
lua tools/check_lvs.lua
lua tools/check_lvs_types.lua
lua tools/check_drones.lua
lua tools/check_lifecycle.lua
lua tools/check_loadout.lua
```
(аргументом можно дать другой путь к `lua/`). Пустая или отсутствующая папка считается ошибкой. Синтаксический прогон заменяет `continue`, поэтому не проверяет семантику GLua и API движка. Для деплоя также должны пройти поведенческие проверки; игровые сценарии проверяются отдельно.

`check_lvs_types.lua` также загружает модуль тактики и проверяет команды, союзы, отключение характеров, выбор оружия против авиации и брони, ограничения дистанции, отступление, таран, торможение и эвакуацию, обычные пассажирские места и запрет посадки к противнику. Физику конкретного транспорта, полёт и работу C-меню проверять в игре после смены карты.

Дополнительно проверяются массовое назначение команды, быстрые индивидуальные назначения, приоритет явной команды над джаггернаутом и чат-приказы союзникам (следовать, ждать, подойти, атаковать, отменить), смена союза и истечение приказа. ESP использует 4 бита для состояния; после данных читера передаются строки тактики LVS и приказа, одинаково на сервере и клиенте.
