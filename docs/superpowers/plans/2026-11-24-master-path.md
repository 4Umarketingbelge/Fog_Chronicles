# Путь мастера — план реализации

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Мирный путь мастера с участком, ремеслом, заказами, ценами и отдельным финалом «Огни над туманом».

**Architecture:** Всё в существующих `main.gd` (логика, отрисовка), `data.gd` (предметы, рецепты, заказы, огни), `art.gd` (новые тайлы). Патчи — Python-скриптами с проверкой числа совпадений. Проверка пути мастера — режим `--mastertest`, вызывающий игровые функции подряд и печатающий `MASTERTEST OK`.

**Tech Stack:** Godot 4.7.2, GDScript.

**Spec:** `docs/superpowers/specs/2026-11-24-master-path-design.md`

## Global Constraints
- Godot: `E:/02/tools/godot/Godot_v4.7.2-stable_win64_console.exe --path .`
- Парсинг: `--headless --quit-after 5` без строк `SCRIPT ERROR`.
- Путь воина не меняется: `--autotest` печатает `AUTOTEST OK`.
- Все тексты на русском. Сохранения старых версий загружаются (новые поля через `d.get(..., default)`).

## Review Focus
- Старое сохранение без поля `mode` → загружается как воин.
- Мастер подходит к мини-боссу/Маре → бой не начинается, подсказка «возьми меч».
- Воин подходит к калитке участка → вход закрыт с объяснением.
- Полные сумки при сборе урожая/заказе → не теряются предметы, сообщение.
- Огонь без нужного ранга/репутации → перечислены недостающие условия.

---

### Task 1: Режим и выбор у Старейшины
**Files:** `main.gd` (vars, talk_elder, encounter, talk_npc, save/load), `data.gd` (QUESTS «fires»)
**Interfaces — Produces:** `var mode := "warrior"`, `func is_master_peace() -> bool` (master и нет `flags["sword"]`), `func east_open() -> bool` (`boss_defeated or flags.has("bridge")`).
- [ ] Первый разговор со Старейшиной → `ask` с «Путь воина» / «Путь мастера»; мастер получает удочку, верстак, семена, квест `fires`.
- [ ] `encounter()` и бой с `mon`-NPC (кроме `cat`) блокируются при `is_master_peace()`.
- [ ] Старейшина мастеру: прогресс огней + «Взять меч» (кинжал, `quests.main=1`, `flags.sword`).
- [ ] Ворота на восток, Купчиха, страж — через `east_open()`.

### Task 2: Участок мастера
**Files:** `main.gd` (`PLOT`, build_plot, region, warps, interact, draw), `art.gd` (тайлы `soil`, `hive`, `coop`, `board`, `beacon`, `pgate`)
**Interfaces — Produces:** `const PLOT := Rect2i(116, 41, 30, 14)`, `var beds := {}` (Vector2i → {"seed": String, "stage": int}), `var plot_lv := 0`, тайлы: `R` грядка, `J` улей, `A` курятник, `H` доска, `l` основание огня, `m` калитка.
- [ ] Участок с забором, прудом `~`, камнями/ягодником как `nodes` (`plot: true`), калитка у дома (вход только мастеру).
- [ ] Посадка (ask из имеющихся семян), рост по `stage`, сбор урожая 2–4.
- [ ] Улучшения в «Хозяйстве» только для мастера: `land1`(12 грядок), `land2`(16), `hive`, `coop` с требованием ранга.

### Task 3: Дни, ранг, товары, заказы, цены
**Files:** `main.gd`, `data.gd`
**Interfaces — Produces:** `var day := 1`, `var cxp := 0`, `func rank() -> int` (0..3, пороги 0/80/250/600), `func gain_cxp(n: int)`, `func new_day()`, `var orders := {}` (village → Array[{id,n,gold,cxp,who}]), `func price_mult(id) -> float`.
- [ ] `sleep_home` → `new_day()`: рост грядок, улей/курятник, точки сбора, новые заказы. Каждые 180 с в мире — шаг роста.
- [ ] Товары `kind: "goods"` и рецепты COMBINE по рангам; при успехе крафта товара — опыт ремесла; рецепты нового ранга выучиваются при повышении.
- [ ] Доска заказов `H` в 4 деревнях: 3 заказа/день, выполнение даёт монеты, репутацию, опыт.
- [ ] Продажа товаров: полная цена × множитель деревни; у бродячих торговцев ×1.3.

### Task 4: Мост, огни, Сердце рассвета, финал
**Files:** `main.gd`, `data.gd` (`BEACONS`, `BRIDGE`, `DAWN`)
**Interfaces — Produces:** `func beacon_lit(v) -> bool`, `func try_project(kind, v)`, `func dawn_finale()`.
- [ ] Мост у стража (проект) → `flags.bridge`, страж уходит, Купчиха появляется.
- [ ] Основание огня `l` в каждой деревне: требования (предметы, ранг, репутация), зажжённый огонь — анимация пламени.
- [ ] Все 4 огня + ранг 3 → на верстаке «Сердце рассвета» → финальная сцена, титры со статистикой, `flags.dawn`; достижения «Огни над туманом» и «Два пути».

### Task 5: Проверка
- [ ] Парсинг чистый.
- [ ] `--mastertest` → `MASTERTEST OK` (выбор, посадка/сон/сбор, крафт товара, заказ, ранг, мост, 4 огня, финал).
- [ ] Скриншоты `--uishot` (участок, доска, огонь, финал).
- [ ] `--autotest` → `AUTOTEST OK`.
