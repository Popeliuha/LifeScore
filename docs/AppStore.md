# LifeScore: публікація в App Store

## Що вже налаштовано в проєкті
- Bundle ID: `com.popeliuhaqa.lifescore` (`project.yml`).
- Версія 1.0, збірка 1 (`MARKETING_VERSION`, `CURRENT_PROJECT_VERSION` у `project.yml`).
- Іконка 1024×1024 без прозорості.
- `PrivacyInfo.xcprivacy`: без стеження, без збору даних, UserDefaults з причиною CA92.1.
- `ITSAppUsesNonExemptEncryption = NO`: App Store Connect не питатиме про шифрування.
- Лише iPhone, лише портретна орієнтація.
- Тестові параметри запуску (`-demo`, `-screen`, `-importFrom`…) є тільки в Debug, у релізі їх немає.

## Кроки
1. Програма розробника: developer.apple.com/programs → Enroll (фізична особа), 99 $/рік.
2. Team ID (developer.apple.com → Membership) вписати в `DEVELOPMENT_TEAM` у `project.yml`,
   потім `xcodegen generate`.
3. App Store Connect → My Apps → «+» → New App:
   платформа iOS, назва (див. нижче), мова Українська, Bundle ID `com.popeliuhaqa.lifescore`, SKU `lifescore`.
4. Політика приватності: опублікувати `docs/privacy.md` (GitHub Pages, Notion, Telegraph)
   і вставити посилання в App Information → Privacy Policy URL.
5. App Privacy → Get Started → «No, we do not collect data from this app».
6. Pricing and Availability → Free, усі країни.
7. Age Rating: на всі питання «None» → 4+.
8. Сторінка версії 1.0: скріншоти, тексти (нижче), Support URL (можна `https://t.me/popeliuhaqa`).
9. Xcode: пристрій «Any iOS Device (arm64)» → Product → Archive → Distribute App → App Store Connect → Upload.
10. Коли збірка з'явиться (10–30 хв), спершу TestFlight, потім на сторінці версії вибрати збірку → Add for Review → Submit.

## Нова версія
`MARKETING_VERSION` +1 (1.0 → 1.1), `CURRENT_PROJECT_VERSION` +1, `xcodegen generate`, Archive → Upload,
у App Store Connect «+ Version». Перед зміною моделей даних — правила в `LifeScore/Models/Schema.swift`.

## Скріншоти (iPhone 6,9", 1320×2868)
Лежать у `docs/screenshots/`. Знято в симуляторі iPhone 17 Pro Max з демо-даними (`-demo showcase`):
1. Профіль — лайфскор, HP, вага, характеристики
2. Чекліст — тиждень
3. Статистика звички за місяць
4. Графік ваги
5. Звички з категоріями
6. Профіль у темній темі

Як перезняти: зібрати Debug на iPhone 17 Pro Max, встановити начисто і запускати
`xcrun simctl launch <device> com.popeliuhaqa.lifescore -demo showcase [-screen checklist|stats|habits] [-statsSubject Вага] [-darkMode YES]`,
потім `xcrun simctl io <device> screenshot файл.png`.

## Тексти для сторінки в App Store

**Назва (до 30 символів):** LifeScore
Якщо зайнята: «LifeScore: трекер звичок».

**Підзаголовок (до 30):** Звички, HP і характеристики

**Промотекст (до 170, можна міняти без нової версії):**
Прокачуй себе, як персонажа: корисні звички дають бали й HP, шкідливі забирають. Без реклами, без підписок, назавжди безкоштовно.

**Опис:**
LifeScore — трекер звичок, у якому твоє життя має рахунок.

Кожна корисна звичка додає бали, кожна шкідлива — віднімає. Біг, книги, медитація, вітаміни йдуть у плюс. Кава, цигарки, цукор — у мінус. Скільки разів — стільки й балів: дві книжки = +2, десять цигарок = −10.

ХАРАКТЕРИСТИКИ, ЯК У ГРІ
Звички прокачують п'ять характеристик: Силу, Спритність, Інтелект, Харизму й Витривалість. Силові тренування — це Сила, мови й навчання — Інтелект, біг — Спритність і Витривалість.

HP — ТВОЄ ЗДОРОВ'Я
Звички, що впливають на здоров'я, наповнюють або спустошують шкалу HP. Перевищив максимум — шкала росте разом із тобою.

ЧЕКЛІСТ НА ТИЖДЕНЬ
Усі звички й дні на одному екрані. Тап — відмітити, довгий тап — вказати кількість. Свайп — інший тиждень.

ВАГА ТА ІНШІ ПОКАЗНИКИ
Записуй вагу щодня й дивись, на скільки змінилося за тиждень і за місяць.

СТАТИСТИКА
Графіки для кожної звички й показника за місяць або рік.

ЩЕ
• Щоденне нагадування в зручний час
• Темна тема
• Експорт та імпорт усіх даних у файл
• Свої звички, бали й категорії

ЧЕСНО
LifeScore ніколи не стане платним і в ньому ніколи не буде реклами. Усі дані зберігаються лише на твоєму телефоні — ми нічого не збираємо.

**Ключові слова (до 100 символів, через кому без пробілів):**
звички,трекер,здоров'я,чекліст,вага,мотивація,цілі,rpg,hp,самодисципліна,habit,tracker

**Категорія:** Health & Fitness (основна), Lifestyle (додаткова).

**Copyright:** 2026 <твоє ім'я та прізвище>

## Що може зачепити рецензію
- Рядок про підтримку через Telegram і реквізити в Налаштуваннях. Пряму підтримку розробника
  поза In-App Purchase Apple може не пропустити (правило 3.1.1 / 3.2.1(vii)). Якщо відхилять —
  прибрати реквізити (залишити лише «пиши в Telegram») або зробити «чайові» через In-App Purchase.
- Примітка для рецензента (App Review Information → Notes), щоб не шукали акаунт:
  «No login required. All data is stored on device. Tap a circle in Checklist to mark a habit, long-press to enter a count.»
