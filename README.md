# Utilz Hub — offline calculator & study toolkit

Utilz Hub is a lightweight Flutter app with **90+ calculators, converters and study tools**, designed first for students. It runs **100% offline**: no ads, no accounts, no analytics, and no internet permission.

<p>
  <img src="store/screenshots/phone/01_home.png" width="200" alt="Home">
  <img src="store/screenshots/phone/02_calculator.png" width="200" alt="Calculator">
  <img src="store/screenshots/phone/03_attendance.png" width="200" alt="Attendance">
  <img src="store/screenshots/phone/08_history.png" width="200" alt="History">
</p>

## Features

**Student essentials**

| Tool | What it does |
|---|---|
| Scientific calculator | DEG/RAD trig and inverses, log/ln, powers and roots, `n!`, nCr/nPr, `Ans`, live preview, history |
| Attendance tracker | Per-subject Present/Absent counters and "you can miss N / attend next N" for any target % |
| Marks & grades | Subject-wise percentage and grade, plus the score needed in the final exam |
| GPA / CGPA | Semester CGPA and CGPA ↔ % |
| Equation solver | Quadratic (real and complex roots); 2×2 and 3×3 linear systems |
| Statistics | Mean, median, mode, SD and variance (population and sample), quartiles, IQR |
| Matrix calculator | det, inverse, transpose, A±B, A×B, A² (up to 4×4) |
| HCF, LCM & primes | Prime factors, divisors, exact nCr/nPr/n! (BigInt) |
| Study timer | Pomodoro with configurable lengths and daily/weekly totals |
| Periodic table | 118 elements (mass, group, period, block, configuration, electronegativity) |
| Science constants | CODATA 2022 physical constants and maths constants, tap to copy |
| My Formulas | Save formulas like `0.5*m*v^2`; inputs are detected automatically |

**Everything else:** unit converters with an "in every unit" table, maths and geometry, dates and time, finance (EMI, SIP, interest, GST and more), health (BMI and calories), engineering and digital tools.

**App-wide**
- Automatic **History** of every result, plus bookmarked **Saved** results with notes
- Home screen with search, student quick grid, favourites and recently used tools
- **My Space** with favourites and custom folders
- Tools grouped by role (school, college and professions)
- Pin any tool to the phone's home screen
- Light, dark and automatic themes
- All data stays on the device and can be reset from Settings

## Project layout

```
lib/
  app/            app root, theme, settings, app info + privacy text
  core/
    logic/        pure-Dart maths: expression evaluator, statistics, matrices, solvers…
    data/         generated periodic table + constants (tool/gen_data.py)
    services/     local storage: history, saved results, favourites, prefs
    widgets/      CalculatorScaffold (auto-history), history sheet, inputs
  features/
    home/         app shell, home, category list, tool router
    student/      the student tools
    calculators/  converters/  history/  my_space/  professions/  saved/  settings/
test/             logic unit tests + widget tests that open every tool
integration_test/ end-to-end test on a device (also captures store screenshots)
store/            Play Store listing text, icon, feature graphic, screenshots
tool/             CI emulator script, icon + data generators
```

## Develop

```bash
flutter pub get
flutter run
flutter test                      # unit + widget tests (every tool)
flutter test integration_test     # on a connected device/emulator
```

## Release build

See **[RELEASE.md](RELEASE.md)** for signing and Play Store upload steps. CI (`.github/workflows/build.yml`) analyses, tests, builds the AAB and APK, runs the app on an Android emulator (release-build smoke and monkey tests, plus the integration suite), and publishes the outputs to the `ci-builds` branch.

## Privacy

See [PRIVACY_POLICY.md](PRIVACY_POLICY.md). In short, nothing is collected and nothing leaves the phone.
