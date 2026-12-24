# FluxBloom

> Turn the pipes. Water the garden.

A calm pipe puzzle built with Flutter: 1,000 levels, hand-drawn animation in code, and a colour palette the player mixes.

## Table of Contents

- [Project Name](#project-name)
- [Overview](#overview)
- [Project Objectives](#project-objectives)
- [Features](#features)
- [Technologies Used](#technologies-used)
- [UI/UX Design](#uiux-design)
- [Project Architecture](#project-architecture)
- [Installation](#installation)
- [Getting Started](#getting-started)
- [Project Structure](#project-structure)
- [Configuration](#configuration)
- [Screenshots & Preview](#screenshots--preview)
- [Video Presentation](#video-presentation)
- [Performance & Optimization](#performance--optimization)
- [Responsive Design](#responsive-design)
- [Security](#security)
- [Future Improvements](#future-improvements)
- [Author](#author)
- [License](#license)

## Project Name

**FluxBloom** joins *flux*, the moving water, with *bloom*, the flowers it feeds. The wordmark shows the same idea: the U in "FLUX" is a pipe with water running through it, and the first O in "BLOOM" is an open flower.

## Overview

FluxBloom is a single-player puzzle game for Android, iOS and the web, written entirely in Flutter and Dart. Each level is a grid of pipe tiles around a spring. Tapping a tile turns it a quarter clockwise. Water runs through every connected pipe, and the level is won when it reaches every flower bud.

The game has no account system and no backend. Progress and settings are stored on the device.

## Project Objectives

- Offer a relaxing puzzle that can be learned with a single gesture.
- Provide a long, consistent progression in which every level can be solved.
- Let players personalise the whole interface without ever losing readability.
- Keep the game rules independent of the interface, so they are simple to test and maintain.
- Adapt one codebase to phones, tablets and wide screens.

## Features

### Gameplay

| Feature | Description |
| --- | --- |
| 1,000 levels | Generated from the level number, so every device gets the same boards |
| Growing boards | From 3 × 3 tiles in the first levels to 6 × 8 from level 601 |
| Live water flow | Water travels tile by tile, and buds open when it arrives |
| Par and stars | Three stars at par or better, two within one and a half times par, otherwise one |
| Undo | Steps back through the moves made since the last hint or restart |
| Hints | Three per attempt; each one fixes the wrong tile closest to the spring |
| Restart | Resets the board, the move count and the hints |
| Level browser | Swipeable pages of 20 levels, unlocked one after another |

### Personalisation

- Five adjustable colours: water, blooms, leaves, sunlight and pipes.
- A colour wheel with a saturation and brightness square, plus exact hex entry.
- Six ready-made palettes: Meadow, Lagoon, Iris, Orchard, Dusk and Firefly.
- Day and night modes, a random palette button and a one-tap reset.
- Separate switches for sound and vibration.

### Accessibility

- Every tile is described to screen readers by position, type, openings and water state.
- Animations follow the system's reduced-motion setting.
- Buttons support keyboard focus and activation.

## Technologies Used

| Technology | Version | Purpose |
| --- | --- | --- |
| [Flutter](https://flutter.dev) | 3.27.3 | User interface, rendering and builds |
| [Dart](https://dart.dev) | 3.6.1 or later, below 4.0 | Application language |
| [provider](https://pub.dev/packages/provider) | 6.1.5+1 | State management and dependency injection |
| [shared_preferences](https://pub.dev/packages/shared_preferences) | 2.5.3 | Saving progress and settings on the device |
| [audioplayers](https://pub.dev/packages/audioplayers) | 6.6.0 | Sound effects |
| flutter_test | Flutter SDK | Unit, flow and layout tests |
| [flutter_lints](https://pub.dev/packages/flutter_lints) | 5.0.0 | Static analysis rules |
| Python 3 (optional) | Standard library only | Regenerating the sound effects |

The typeface is Fredoka, bundled with its SIL Open Font License text in `assets/fonts`.

## UI/UX Design

- **Visual language:** soft pools of colour, drifting leaves, warm panels and chunky buttons that sink when pressed.
- **Artwork in code:** the pipes, water, flowers, logo and launcher icon are drawn with Flutter's canvas, so they stay sharp at any size and follow the player's palette.
- **Meaningful motion:** pipes turn, water fills in the direction it flows, buds spring open and stars arrive one by one on the win card.
- **Continuity:** the garden backdrop stays still while pages cross-fade above it.
- **Feedback:** seven sound effects and matching vibration support key actions.
- **Readable by design:** all interface colours are derived from the five chosen ones. Automated tests check text and icon contrast across the presets, extreme colours and 400 random palettes.

## Project Architecture

The code is organised by feature, with shared services, theme and widgets in `core`. State lives in `ChangeNotifier` controllers supplied by `provider`.

```mermaid
flowchart TD
    Main[main.dart] --> App[FluxBloomApp]
    App --> Palette[PaletteController]
    App --> Feedback[FeedbackService]
    App --> Progress[ProgressController]
    Palette --> Store[KeyValueStore]
    Feedback --> Store
    Progress --> Store
    Feedback --> Sound[SoundPlayer]
    App --> Screens[Home, Levels, Game, Palette]
    Screens --> Game[GameController]
    Game --> Domain[Level, LevelGenerator, WaterFlow, Pipes]
```

| Layer | Responsibility |
| --- | --- |
| Domain | Pure Dart rules: pipe rotation, level generation and water tracing |
| State | Moves, undo, hints and wins; progress; active palette |
| Services | Storage, sound and vibration; storage and sound sit behind interfaces that tests replace |
| Presentation | Screens, reusable widgets and custom painters |

## Installation

### Prerequisites

- Flutter 3.27 or later, with Dart 3.6.1 or later
- Android Studio with the Android SDK for Android builds
- macOS with Xcode for iOS builds
- Google Chrome to run the web version in development

### Steps

From the project folder, check the toolchain and install the dependencies:

```bash
flutter doctor
flutter pub get
```

## Getting Started

### Run in development

```bash
# Connected device or emulator
flutter run

# Browser
flutter run -d chrome
```

### Build

```bash
flutter build apk --debug     # Android test build
flutter build web --release   # Web build, written to build/web
flutter build ios             # Requires macOS and Xcode
```

To check the web build locally, serve it over HTTP, then open `http://localhost:8080`:

```bash
python -m http.server 8080 --directory build/web
```

### Test and analyse

```bash
flutter analyze
flutter test
```

The 30 tests in `test/` cover:

| File | Coverage |
| --- | --- |
| `domain_test.dart` | Rotation, moves, undo, hints and stars; proves all 1,000 levels solvable |
| `flow_test.dart` | Complete journeys through play, winning, levels, palette and saved settings |
| `layout_test.dart` | Six screen sizes, each at two text scales |
| `theme_test.dart` | Colour contrast and palette storage |

## Project Structure

```text
fluxbloom/
├── android/                  Android project
├── ios/                      iOS project
├── web/                      Web shell, manifest and icons
├── assets/
│   ├── fonts/                Fredoka and its license
│   └── sfx/                  Sound effects
├── lib/
│   ├── main.dart             Entry point
│   ├── app/                  Providers and MaterialApp
│   ├── core/
│   │   ├── services/         Storage, sound and vibration
│   │   ├── theme/            Palette, derived colours and typography
│   │   └── widgets/          Buttons, page shell, logo and background
│   └── features/
│       ├── game/
│       │   ├── domain/       Pipes, levels and water flow
│       │   ├── state/        Game controller
│       │   └── view/         Board, painters, game screen and win card
│       ├── home/             Home screen
│       ├── levels/           Level browser
│       ├── palette/          Colour wheel and palette screen
│       └── progress/         Stars and unlocking
├── test/                     Unit, flow and layout tests
├── tool/                     Screenshot, icon and sound generators
├── analysis_options.yaml
└── pubspec.yaml
```

## Configuration

No environment variables or API keys are needed.

| Setting | Location | Current value |
| --- | --- | --- |
| App version | `pubspec.yaml` | `1.0.0+1` |
| Android application ID | `android/app/build.gradle` | `com.fluxbloom.fluxbloom` |
| Android SDK levels | Flutter defaults | Minimum 21, target 35 |
| iOS deployment target | `ios/Runner.xcodeproj` | 12.0 |
| Colour presets | `lib/core/theme/flux_palette.dart` | Six palettes, Meadow by default |
| Hints per attempt | `lib/features/game/state/game_controller.dart` | 3 |
| Level count and board sizes | `lib/features/game/domain/level_generator.dart` | 1,000 levels |

> [!IMPORTANT]
> Saved stars depend on the level generator. Changing it alters existing boards, which is why `domain_test.dart` pins a sample of them with a hash.

> [!NOTE]
> The Android release build is currently signed with the debug key. Set up your own signing key before publishing.

Launcher icons and sound effects can be regenerated from code:

```bash
flutter test tool/render_icons_test.dart
python tool/make_sounds.py
```

## Screenshots & Preview

Screenshots are generated from the real interface rather than stored in the project:

```bash
flutter test tool/screens_test.dart
```

The command writes 28 PNG files to `build/screens`, showing seven views in each of four setups:

| File prefix | Setup | Palette |
| --- | --- | --- |
| `phone` | 390 × 844 | Meadow |
| `night` | 390 × 844 | Dusk |
| `land` | 740 × 360 | Iris |
| `tablet` | 1180 × 820 | Lagoon |

The views are home, game, pipes turning, hint, win card, levels and palette. The `build` folder is ignored by Git.

## Video Presentation

The project does not include a presentation video yet. To see the game in motion, run it locally by following [Getting Started](#getting-started).

## Performance & Optimization

- Levels are built on demand and cached in memory, with nothing to download.
- The board animates through its painter, so the surrounding widgets are not rebuilt on every frame.
- Repaint boundaries separate the board, the background glow and the drifting leaves.
- Each sound loads on first use, and its player is then reused.
- Palette changes are saved once the colour wheel rests, not on every movement.
- With reduced motion enabled, idle animation stops.

## Responsive Design

| Context | Behaviour |
| --- | --- |
| Portrait | Status, board and controls are stacked; levels use four columns |
| Landscape | Status and controls move beside the board so it can use the full height |
| Wide screens | Level columns increase, and the palette screen uses two columns when space allows |

Layout tests run at 320 × 568, 390 × 844, 430 × 932, 740 × 360, 820 × 1180 and 1280 × 800, at normal and 1.6× text size. Safe areas around notches and system bars are respected.

## Security

- The app has no accounts, analytics, advertising or backend.
- Only stars, the palette, and the sound and vibration choices are saved, all on the device.
- The main Android manifest requests no permissions; internet access is declared only for development builds.
- Saved data is validated when loaded, and a damaged palette falls back to the default.
- Hex colour input accepts only six hexadecimal digits.
- On the web, Flutter's default build downloads its rendering engine and a fallback font from Google's servers.

Local data is not encrypted, as it contains no sensitive information.

## Future Improvements

These are possible next steps, not existing features:

- Test sound, vibration and frame rate on a range of physical devices.
- Set up release signing and store listings.
- Resume an unfinished level after closing the app.
- Translate the interface into more languages.
- Add screenshots and a presentation video to the repository.

## Author

Dhia Eddine Saied - Full Stack Developer and UI/UX Designer

* GitHub: [@dhiasaied](https://github.com/dhiasaied)
* LinkedIn: [saied-dhia](https://www.linkedin.com/in/saied-dhia)
* TikTok: [@devdhia](https://www.tiktok.com/@devdhia)

## License

© Dhia Eddine Saied — All Rights Reserved.
