# Healer

Вертикальный срез инди-игры: третьеличная 3D RPG-детектив в карантинной средневековой русской деревне.

Полный дизайн: [`DESIGN.md`](DESIGN.md).

## Движок

- **Godot 4.7.2** (GDScript)
- Лицензия движка: MIT (бесплатно, без роялти)

## Запуск

1. Установи [Godot 4.7.x](https://godotengine.org/download) (Standard, не обязательно Mono).
2. Открой папку `healer` как проект.
3. F5 / Play — сцена `scenes/main.tscn`.

Из консоли (Windows, путь к Godot подставь свой):

```powershell
& "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe" --path "H:\healer"
```

## Управление (срез)

| Клавиша | Действие |
|---------|----------|
| WASD / стрелки | Ходьба |
| Мышь | Камера (ЛКМ захватывает курсор) |
| Esc | Курсор / захват |
| E | Разговор / осмотр места |
| J | Журнал улик |
| C | Сход (выносы) |
| R | Съесть паёк |
| T | Спать до утра |
| Shift | Бег |
| F1 | Debug overlay (seed, source, culprits) |

## Что есть в MVP (§11 брифа)

- Third-person контроллер + серая деревня-заглушка
- 8–10 NPC ядра + социальный граф-заготовка
- `CaseGen` v0: `well` / `food`, 1 виновный, 3 hard clues, 2 red herrings, IntegrityCheck
- Журнал + модульные допросы из KnowledgeMap
- Время суток, голод, сон, риск заражения ГГ
- Событие паники (вмешался / нет)
- Сход: 2 выноса (источник + виновный), частичное принятие
- Debug overlay

## Заметки

- Сюжет **не** LLM: детерминированный генератор от seed.
- Истина материальна; «порча» — язык страха деревни.
- Портативность: относительные пути, UTF-8; без linux-only скриптов.
