# Changelog

## 1.0.0 (2026-12-19)

First release.

### Features
- Habits with a name, color and icon; check them off for today with one tap or a swipe.
- Current and longest streaks, a 12-week chart and a month calendar per habit. Tap a past day to fix a missed check-in.
- Habits can repeat every day or only on chosen weekdays. Days a habit isn't due never break its streak.
- Statistics for the last 7, 30 or 90 days: check-ins per day, completion rate per habit and perfect days.
- Optional reminders, only on the days a habit is due.
- Home Screen widgets (small and medium, with check buttons) and Lock Screen widgets.
- Runs on iPhone, iPad and Mac. All data stays on the device.

### Reliability
- Check-ins are matched by calendar day, so they stay on the right day across time zone and daylight saving changes.
- The list refreshes at midnight, and reminders are restored after a reinstall.
- The app opens with an empty list and a message, instead of crashing, if its data can't be loaded.

### Tests
- 30 unit tests (Swift Testing) for streaks, schedules, day keys, check-ins and statistics.
