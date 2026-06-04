# Word Streak

A daily word-puzzle game for Android. Players read a clue and fill in the hidden answer using letter tiles. The headline mechanic is a **daily challenge + streak** system that rewards consecutive days of play.

Sibling app: **Emoji Guess** (`game/`). Both apps share the same core engine architecture (JSON content loading, coin economy, hint system, ad integration, cross-promotion). Differences: puzzle mechanic (clue → word vs emoji → word) and the daily-streak retention layer.

---

## Pinned Versions

| Tool / Package       | Version             | Notes                                                         |
| -------------------- | ------------------- | ------------------------------------------------------------- |
| Flutter SDK          | **3.24.x** (stable) | Same as Emoji Guess. See `pubspec.yaml` `environment.flutter` |
| Dart SDK             | **≥3.5.0 <4.0.0**   | Pinned in `pubspec.yaml`                                      |
| `flutter_riverpod`   | **^2.5.1**          | State management                                              |
| `shared_preferences` | **^2.3.1**          | Local persistence                                             |
| `audioplayers`       | **^6.0.0**          | Sound effects + music                                         |
| `google_mobile_ads`  | **^5.1.0**          | AdMob + UMP consent                                           |
| `connectivity_plus`  | **^6.0.5**          | Connectivity check before ads                                 |
| `url_launcher`       | **^6.3.0**          | Cross-promo store links                                       |
| `installed_apps`     | **^1.4.0**          | Filters installed siblings from cross-promo                   |

> **Do not widen SDK or package constraints without verifying compatibility.**

---

## Architecture

```
lib/
  core/
    constants/     # ad_constants.dart, economy_constants.dart, streak_constants.dart
    services/      # analytics, audio, level_loader, daily_selector, cross_promo
  features/
    home/          # home screen + widgets
    daily/         # daily challenge screen (Milestone 3)
    game/          # game screen — clue, slots, keyboard, hints (Milestone 2)
    category/      # category picker (Milestone 4)
    settings/      # settings + privacy (Milestone 4)
  models/          # WordPuzzle, Difficulty, SiblingApp
assets/
  levels/          # one JSON file per practice category
  daily/           # daily.json — the daily puzzle pool
  cross_promo/     # cross_promo.json + sibling app icons
```

State management: Riverpod 2.x with manual `Provider`/`FutureProvider` (no code-gen for M1).

---

## Local Persistence — Choice and Rationale

**Package chosen: `shared_preferences`** (same as Emoji Guess)

All persisted state maps to simple key-value pairs:

| Key                      | Type              | Description                          |
| ------------------------ | ----------------- | ------------------------------------ |
| `coins`                  | int               | Current coin balance                 |
| `currentStreak`          | int               | Consecutive daily completions        |
| `lastDailyCompletedDate` | String (ISO-8601) | Local date of last daily solve       |
| `streakFreezeAvailable`  | bool              | Whether a purchased freeze is active |
| `completedLevelIds`      | String (CSV)      | Practice puzzle IDs completed        |
| `settings_sound`         | bool              | Sound effects toggle                 |
| `settings_music`         | bool              | Music toggle                         |

A typed-box library (`hive_ce`) adds complexity with no benefit at MVP scale. If the app grows to need relational queries (sorting thousands of puzzle stats), migrate to `sqflite` or `isar` at that point.

Note: the original `hive` package has been in maintenance limbo since 2022. `hive_ce` is the community fork and actively maintained, but `shared_preferences` is simpler and first-party supported for this use case.

---

## Daily Challenge & Streak System

### Daily Puzzle Selection Algorithm

Puzzles are selected **deterministically from the bundled `assets/daily/daily.json`** — no network call required.

```
epoch        = 2024-01-01 (fixed constant in StreakConstants)
today        = DateTime(now.year, now.month, now.day)  // local calendar date, time stripped
daysSince    = today.difference(epoch).inDays
index        = ((daysSince % pool.length) + pool.length) % pool.length
dailyPuzzle  = pool[index]
```

**Properties:**

- Same calendar date → same puzzle on every device (deterministic, no server needed).
- Uses local device clock; changes at local midnight.
- Timezone: users in different timezones see the puzzle for their local date. This is intentional — single-player, offline-first.
- Clock manipulation: setting the clock forward shows a "future" puzzle; backward shows a "past" puzzle. The app never crashes. Negative `daysSince` values (dates before epoch) are handled by the safe-modulo formula `((n % len) + len) % len`.

### Current Pool Size & Repeat Horizon

**MVP pool: 40 puzzles** → repeats after ~40 calendar days.

Before shipping a public release, expand to **365+ entries** so no puzzle repeats within the first year. The algorithm automatically extends the horizon as entries are added — no code change needed.

### Streak Rules

- Streak increments when the daily puzzle is completed on a new calendar day.
- Missing a day resets the streak to 0.
- **Streak Freeze**: spend `StreakConstants.streakFreezeCost` coins (default 75) to protect the streak for one missed day. The freeze is consumed on the next day the player opens the app after a miss.
- **Milestone bonuses**: completing a streak of exactly N days awards bonus coins (see `StreakConstants.milestoneRewards`).

---

## AdMob & Audience Policy

### Target Audience Decision

**MVP target audience: General (13+)**

The game content is appropriate for all ages, but for ad-serving purposes this app is classified as a **general audience** product targeting users aged 13 and over. This avoids the Play Families Policy tier and its stricter ad format restrictions for initial launch.

**If you change this decision:**

- Set `AdConstants.childDirectedTreatment = true` in `lib/core/constants/ad_constants.dart`.
- Comply with COPPA, GDPR-K, and Play Families Policy — restricts interest-based advertising and some ad formats.
- Review requirements: https://support.google.com/admob/answer/6223431

### AdMob Compliance Checklist (verify before release)

- [ ] Replace all `TODO_REPLACE_*` constants in `lib/core/constants/ad_constants.dart`
- [ ] Add live App ID to `android/app/src/main/AndroidManifest.xml`
- [ ] UMP consent flow tested on EEA device/emulator
- [ ] "Privacy options" button in Settings re-opens the UMP consent form
- [ ] Privacy Policy URL points to a real hosted page (not a placeholder)
- [ ] Only test ad unit IDs used in debug builds
- [ ] `childDirectedTreatment` value confirmed and documented
- [ ] Interstitial ads are never shown around the daily puzzle solve moment

### Privacy Policy

Google Play requires a publicly hosted privacy policy for any app using ads or the advertising ID. Settings opens `AdConstants.privacyPolicyUrl` — replace the placeholder before submitting.

### Interstitial Ad Placement

Interstitials are shown after every `EconomyConstants.interstitialAfterEveryN` completed **practice** levels, between puzzles only. They are **never** shown around the daily puzzle solve — the streak moment must remain uninterrupted.

---

## iOS ATT Hook

iOS is not implemented in the MVP. When iOS is added:

1. Add the `app_tracking_transparency` package.
2. Before calling `MobileAds.instance.initialize()`, request ATT:
   ```dart
   await AppTrackingTransparency.requestTrackingAuthorization();
   ```
3. Wire the ATT prompt in the iOS-specific init path, before UMP consent.
4. Add `NSUserTrackingUsageDescription` to `ios/Runner/Info.plist`.
5. Replace `AdConstants.iosAppId` placeholder with your live iOS App ID.

---

## Level Data Schema

```json
{
  "id": 1,
  "category": "Animals",
  "clue": "A flightless seabird with black and white feathers that swims expertly in cold ocean waters",
  "answer": "PENGUIN",
  "difficulty": "easy"
}
```

| Field        | Type    | Rules                                                                                   |
| ------------ | ------- | --------------------------------------------------------------------------------------- |
| `id`         | integer | Globally unique across **all** files. See ID range table in `CONTENT_GUIDELINES.md`.    |
| `category`   | string  | Display name (e.g. `"Animals"` for `animals.json`).                                     |
| `clue`       | string  | Original descriptive sentence. Never copied verbatim from a copyrighted source.         |
| `answer`     | string  | **Uppercase A–Z and spaces only.** Spaces mark word breaks; the engine auto-fills them. |
| `difficulty` | string  | `"easy"` \| `"medium"` \| `"hard"`                                                      |

### Answer & Keyboard Mechanics

- **Normalisation:** answers are stored and compared uppercase + trimmed. Internal spaces preserved for multi-word answers.
- **Comparison ignores spaces:** player types only letters; the slot engine auto-advances past space positions. `"POLAR BEAR"` requires typing 9 letters.
- **Answer slots:** one slot per letter. Multi-word answers render with a visible gap between words.
- **Keyboard tiles:** unique answer letters + `EconomyConstants.keyboardDecoyCount` (default 6) decoys drawn randomly from the remaining alphabet, capped at `EconomyConstants.keyboardMaxTiles` (default 18). If the answer has more unique letters than `keyboardMaxTiles - 1`, the cap is overridden to always include all answer letters.
- **Tap tile:** fills the next empty slot. **Tap filled slot:** clears that slot and returns the tile.

---

## Coin Economy

All values are in `lib/core/constants/economy_constants.dart` and `streak_constants.dart`.

| Event                      | Coins |
| -------------------------- | ----- |
| Starting balance           | +100  |
| Daily puzzle solved        | +15   |
| Practice level solved      | +10   |
| Streak milestone (7 days)  | +50   |
| Streak milestone (30 days) | +150  |
| Complete a difficulty pack | +100  |
| Watch rewarded ad          | +20   |
| Reveal one letter          | −25   |
| Remove wrong letters       | −50   |
| Skip puzzle                | −100  |
| Streak Freeze              | −75   |

---

## Build Milestones

| Milestone              | Status      | Contents                                                                                    |
| ---------------------- | ----------- | ------------------------------------------------------------------------------------------- |
| M1 — Foundation        | ✅ **Done** | Models, schema, level loader, daily selector, ~85 practice puzzles + ~40 daily pool, README |
| M2 — Game screen       | ✅ **Done** | Clue display, answer slots, keyboard, decoy algorithm, normalization, win detection, hint stubs |
| M3 — Daily + streak    | ✅ **Done** | StorageService, StreakNotifier, DailyScreen, StreakCelebrationOverlay, DailyLockedWidget, StreakDisplay, freeze logic |
| M4 — Economy + screens | ✅ **Done** | CoinNotifier, SplashScreen, HomeScreen, LevelSelectScreen, SettingsScreen — full coin economy, hint deduction, practice award, interstitial counter |
| M5 — Ads + cross-promo | ✅ **Done** | AdMobAdService (rewarded + interstitial, pre-load, retry), UmpConsentService, consent-gated init, interstitial between practice levels, Watch Ad hint path, Privacy Options wired to UMP |

---

## Getting Started

```bash
# 1. Ensure Flutter 3.24.x is installed
flutter --version

# 2. Generate platform files (first time only)
flutter create --org com.yourstudio --project-name word_streak .

# 3. Install packages
flutter pub get

# 4. Run (Android device or emulator)
flutter run
```

> The `android/` directory stub is committed. Run `flutter create` once to generate the full platform project files before building.
