# LifeScore — Habit Tracker

Персональний трекер звичок для iPhone. Щоденне відмічання звичок з глобальним балом життя.

## Структура проєкту

```
LifeScore/
├── LifeScoreApp.swift                # Точка входу, SwiftData контейнер
├── DefaultHabits.json                # Стандартні звички й показники українською та англійською
├── en.lproj/App.strings              # Англійські тексти інтерфейсу (ключ — український текст)
├── Models/
│   ├── Schema.swift                  # Версії схеми даних (SchemaV1), план міграцій, правила змін
│   ├── Habit.swift                   # Звичка: назва, бал, порядок
│   ├── HabitCompletion.swift         # Скільки разів звичку виконано за день
│   ├── Stat.swift                    # 5 характеристик і їхні кольори/іконки
│   ├── Metric.swift                  # Показник без балу (вага тощо)
│   └── MetricEntry.swift             # Значення показника за день
├── Views/
│   ├── RootView.swift                # Вкладки: Профіль, Чекліст, Статистика, Налаштування
│   ├── ProfileView.swift             # Лайфскор, HP, вага, характеристики
│   ├── SettingsView.swift            # Налаштування: звички та показники, нагадування, мова, тема, експорт/імпорт
│   ├── StatsView.swift               # Статистика: діаграма звички чи показника за місяць / рік
│   ├── LanguagePickerView.swift      # Вибір мови при першому запуску
│   ├── ActivityView.swift            # Системне меню «Поділитися» (для експорту)
│   ├── HabitDot.swift                # Кольорова крапка звички (кольори категорій)
│   ├── ChecklistView.swift           # Чекліст: тиждень, звички × дні, свайп між тижнями
│   ├── ScoreHeaderView.swift         # Лайфскор (від 0: сума балів усіх відміток)
│   ├── WeekNavigationView.swift      # Навігація між тижнями
│   ├── HabitListView.swift           # Звички та показники (відкривається з Налаштувань; CRUD, drag & drop)
│   ├── HabitFormView.swift           # Форма додавання/редагування звички
│   └── MetricFormView.swift          # Форма додавання/редагування показника
├── Helpers/
│   ├── Localization.swift            # Мова апки (uk/en), tr() для перекладу
│   ├── DefaultContent.swift          # Читає DefaultHabits.json, перекладає назви стандартних звичок
│   ├── Backup.swift                  # Експорт/імпорт усіх даних у JSON
│   ├── Reminder.swift                # Локальне щоденне сповіщення
│   ├── AppRouter.swift               # Відкрита вкладка; тап по сповіщенню → Чекліст
│   └── DateHelpers.swift             # Утиліти для роботи з датами
├── PrivacyInfo.xcprivacy             # Опис приватності для App Store (нічого не збираємо)
└── Assets.xcassets/                  # Іконка та кольори
```

## Запуск

1. Відкрий `LifeScore.xcodeproj` в Xcode
2. Обери iPhone або Simulator
3. Cmd+R

## Встановити на телефон

1. Підключи iPhone кабелем до Mac
2. У Xcode зверху обери свій телефон замість симулятора
3. Перший раз: Xcode → Settings → Accounts → додай Apple ID
4. У проєкті: target LifeScore → Signing & Capabilities → Team → свій Apple ID
5. Run (Cmd+R)
6. На iPhone (перший раз): Параметри → Загальні → VPN і керування пристроєм → Довіряти сертифікату розробника
7. З безкоштовним Apple ID додаток потрібно перепідписувати кожні 7 днів (підключи кабель і натисни Run). **Дані при перепідписуванні не зникають.**

## Де зберігаються дані

- SwiftData: `Library/Application Support/default.store` (звички та відмітки)
- Початковий бал: UserDefaults
- Чистка кешу iOS **не** видаляє ці дані — лише видалення самого додатка

## Збірка з CLI

```bash
xcodegen generate
xcodebuild -project LifeScore.xcodeproj -scheme LifeScore -sdk iphoneos -destination 'generic/platform=iOS' build
```

## App Store

Публікація покроково, тексти для сторінки й скріншоти: [docs/AppStore.md](docs/AppStore.md).
Політика приватності: [docs/privacy.md](docs/privacy.md).
Скріншоти для App Store (6,3", 1206×2622): [docs/screenshots/1206x2622/](docs/screenshots/1206x2622/).

## Мови

Апка українською та англійською; мова обирається при першому запуску й перемикається в Налаштуваннях.
Новий текст в інтерфейсі пишемо як `tr("Український текст")` і додаємо переклад у `LifeScore/en.lproj/App.strings`
(для чисел — `tr("Бал: %lld", score)`). Голий `Text("…")` не перекладеться.
