# Streaky 🔥

A habit tracker for **iPhone and Mac**, built with SwiftUI and SwiftData from a single codebase.

Check off your habits every day, keep your streak alive, and see your progress over time.

<p align="center">
  <img src="docs/iphone-home.png" width="200" alt="Habit list with today's progress">
  <img src="docs/iphone-detail.png" width="200" alt="Habit detail with streaks and history">
  <img src="docs/iphone-stats.png" width="200" alt="Statistics with check-in charts">
  <img src="docs/iphone-widget.png" width="200" alt="Home Screen widget with today's habits">
</p>

## Features

- **Daily check-off**: tap once to mark a habit done today, with a progress bar for the day
- **Streaks**: current streak and longest streak, calculated automatically
- **Repeat on chosen days**: a habit can be every day or only some weekdays (say Mon, Wed, Fri); days it isn't due never break the streak
- **Monthly calendar**: see which days you completed, and tap a past day to fix a missed check-in
- **Statistics** with Swift Charts: check-ins per day, completion rate per habit, perfect days (7, 30 or 90 days)
- **12-week chart** for each habit
- **Home Screen widget**: today's progress ring and best streak, plus a medium size that lets you check off habits right from the Home Screen. Lock Screen widgets show today's count and what's left
- **Reminders**: an optional local notification per habit at a time you choose, only on the days it's due
- **Customizable habits**: 10 colors and 24 SF Symbols icons
- **Multiplatform**: the same code runs natively on iOS and macOS
- Works fully offline, data stays on the device

## Tech stack

| Area | Technology |
| --- | --- |
| UI | SwiftUI (`NavigationSplitView`, `Form`, `LazyVGrid`, symbol effects) |
| Persistence | SwiftData (`@Model`, `@Query`, cascade relationships) |
| Charts | Swift Charts |
| Notifications | UserNotifications (`UNCalendarNotificationTrigger`) |
| Widget | WidgetKit + App Intents (interactive check button), data shared through an App Group |
| Language | Swift |

## Project structure

```
Streaky/             # The app
├── Views/           # List row, form, detail, calendar, stats and charts
├── Support/         # ReminderScheduler, preview data
├── ContentView.swift
└── StreakyApp.swift
Shared/              # Used by both the app and the widget
├── Models/          # Habit, HabitLog, HabitColor (SwiftData models)
├── SharedStore.swift        # SwiftData store in the App Group
├── StreakCalculator.swift
└── ToggleHabitIntent.swift  # App Intent behind the widget's check button
StreakyWidget/       # WidgetKit extension (Home Screen and Lock Screen widgets)
StreakyTests/        # Unit tests (Swift Testing)
```

A few design choices:

- **Streak logic is pure Swift** (`StreakCalculator`), separate from SwiftData and the UI, so it is easy to test.
- A streak stays alive until the day ends: if today isn't checked yet, counting starts from yesterday.
- Every model property has a default value and relationships are optional, so the store is ready for **iCloud sync with CloudKit**.

## Getting started

1. Clone the repo and open `Streaky.xcodeproj` in Xcode.
2. Pick **My Mac** or an iPhone simulator as the run destination.
3. Press **⌘R**.

The widget reads habits from the App Group `group.com.sultanzhalifa.Streaky`. That works in the iPhone simulator as is. To run on a real iPhone, or to give the Mac widget your data, pick your team under **Signing & Capabilities** for both the `Streaky` and `StreakyWidgetExtension` targets (a free Apple ID works) and add the App Groups capability on the Mac.

## Tests

Unit tests use Swift Testing and live in `StreakyTests/`. Run them with ⌘U in Xcode, or:

```bash
xcodebuild test -project Streaky.xcodeproj -scheme Streaky -destination 'platform=macOS'
```

## Roadmap

- [x] Habits, daily check-off, streaks, calendar
- [x] Statistics with Swift Charts and daily reminders
- [x] Home Screen widget
- [x] Habits on chosen weekdays
- [x] Lock Screen widgets
- [ ] iCloud sync between iPhone and Mac
- [ ] App icon, onboarding and animations polish
- [x] Unit tests for streak logic

## License

MIT. See [LICENSE](LICENSE).

## Author

Made by **Sultan Zhalifunnas Musyaffa** · [GitHub](https://github.com/SultanZhalifa)
