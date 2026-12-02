# Changelog

## 3.0.0 — Student edition (December 2026)

**New**
- Student Essentials: scientific calculator, attendance tracker, marks & grades, equation solver, statistics, matrix calculator, HCF/LCM & primes, study timer, periodic table, science constants
- My Formulas: save and solve your own formulas (replaces the "Custom Tool Builder, coming soon" placeholder)
- Automatic history for every tool, a History tab, and per-tool history sheets
- New home screen with search, student quick grid, favourites and recently used tools
- Settings: Auto/Light/Dark theme (persisted), degrees/radians, haptics, data reset, in-app privacy policy
- Unit converters show the value in every unit
- Big-O cheat sheet; College Students role grouping

**Changed**
- Lighter, flat Material 3 design; bottom tabs are now Home · Calculator · History · My Space
- Fully offline: removed live currency, gold, silver and fuel rates, along with the `http` and `path_provider` dependencies
- Removed the "coming soon" document tools and the dosage calculator
- Android: application id `com.madhavp.utilzhub`, app name "Utilz Hub", new adaptive and themed icon, targetSdk 36, release signing

**Fixed**
- Crashes when typing a malformed number (EMI, GST, discount, tip, percentage)
- EMI crash with an empty tenure in "years" mode, and NaN at 0% interest
- % change dividing by zero
- Age calculator now gives calendar-accurate years, months and days
- Shortcut taps while the app is already open now open the tool
- Big-O sheet best-case values
