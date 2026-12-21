# Car Support Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Forward/back buttons in a car change station through the pinned list.

**Architecture:** `StationLibrary` decides the neighboring pin. `PlaybackSession` owns the system next/previous commands and reports presses through a callback. `StationSkipper` connects the two directly, not through SwiftUI `onChange`, because presses arrive while the app is in the background.

**Tech Stack:** Swift 5, SwiftUI, MediaPlayer, XCTest

**Spec:** `docs/superpowers/specs/2026-12-16-car-support-design.md`

## Global Constraints

- iOS 18.0 minimum; no third-party dependencies.
- No car-specific code, CarPlay UI or new in-app buttons.
- Run `python3 scripts/generate-project.py` after adding a Swift file.
- Test command (TEST): `xcodebuild test -project FreeRadio.xcodeproj -scheme FreeRadio -destination 'platform=iOS Simulator,name=iPhone 17'`. Needs full Xcode; prefix with `DEVELOPER_DIR=<Xcode.app>/Contents/Developer` if command line tools are selected. Substitute an installed iPhone simulator if needed.
- Commit only if the user has authorized commits.

## Review Focus

- Only pin is already selected: no target, commands disabled (Tasks 1, 2).
- Current station was unpinned while playing: forward gives first pin, back gives last (Task 1).
- Pins added, removed or reordered after launch: next press uses the current list (Task 2).
- Skip while paused: new station starts loading (Task 2).
- Rapid presses: each steps from the latest station, last one wins (Task 2).

---

### Task 1: Choose the neighboring pin

**Files:** Modify `FreeRadio/Services/StationLibrary.swift`; test `FreeRadioTests/LibraryTests.swift`

**Interfaces produced:**
- `enum SkipDirection { case next, previous }`
- `StationLibrary.pin(_ direction: SkipDirection, from current: Station?) -> Station?`

- [ ] **Step 1: Write failing tests** using the existing `MemoryLibraryStorage` and `station(_:)` helpers.
  - `testSkipFollowsPinnedOrderAndWraps`, pins a, b, c: next from a is b; next from c is a; previous from b is a; previous from a is c.
  - `testSkipFromUnpinnedOrMissingStationEntersAtEnds`, pins a, b, c: from x and from nil, next is a and previous is c.
  - `testSkipNeedsAnotherPin`: no pins gives nil; pins [a] from a gives nil both ways; pins [a] from x gives a both ways.
- [ ] **Step 2: Run TEST.** Expect a compile failure: no `pin(_:from:)`.
- [ ] **Step 3: Implement.** Match stations by `id`; return nil when the result would be the current station.
- [ ] **Step 4: Run TEST.** Expect all pass.
- [ ] **Step 5: Commit** `feat: choose neighboring pinned station`.

### Task 2: Connect the car buttons

**Files:** Create `FreeRadio/Playback/StationSkipper.swift` and `FreeRadioTests/StationSkipperTests.swift`; modify `FreeRadio/Playback/PlaybackSession.swift`, `FreeRadio/Views/RootView.swift`, the generated project

**Interfaces:**
- Consumes Task 1's `SkipDirection` and `pin(_:from:)`.
- `PlaybackSession.onSkip: (@MainActor (SkipDirection) -> Void)?`, observation-ignored
- `PlaybackSession.setSkipEnabled(_ enabled: Bool)` sets `isEnabled` on both `nextTrackCommand` and `previousTrackCommand`
- `@MainActor final class StationSkipper`: `init(library: StationLibrary, playback: PlaybackSession)`, `func skip(_ direction: SkipDirection)`, `func refreshAvailability()`

- [ ] **Step 1: Write failing tests.** Use `http://127.0.0.1:9/<id>` stream URLs so no test leaves the machine; call `playback.stop()` at the end of each.
  - `testSkipSelectsRemembersAndStartsStation`, pins a, b, playing a then `pause()`: after `skip(.next)`, `playback.station` and `library.lastSelected` are b and `playback.state` is `.loading`.
  - `testRapidSkipsStepFromLatestStation`, pins a, b, c from a: two `.next` skips land on c.
  - `testSkipUsesCurrentPins`, pins a, b from a: pin c, unpin b; `.next` lands on c.
  - `testCommandsEnabledOnlyWithSomewhereToGo`, reading `MPRemoteCommandCenter.shared()`: pins [a] on a, after `refreshAvailability()` both disabled; pin b and refresh, both enabled; pins [a] on unpinned x enabled, then `skip(.next)` disables both.
- [ ] **Step 2: Regenerate the project and run TEST.** Expect a compile failure: no `StationSkipper`.
- [ ] **Step 3: Implement commands in `PlaybackSession`.** Register both in `configureRemoteCommands()` in the existing style, calling `onSkip`; start disabled.
- [ ] **Step 4: Implement `StationSkipper`.** `skip` resolves the pin from `playback.station`, calls `library.select`, `playback.select`, then `refreshAvailability()`; nil target does nothing.
- [ ] **Step 5: Wire `RootView`.** Hold the skipper in `@State`, created in the existing `.task` after `restoreSelection`. Set `playback.onSkip` to call it, then refresh availability. Also refresh on changes to `library.pins` and `playback.station`. Skipping must not change the visible tab.
- [ ] **Step 6: Regenerate and run TEST.** Expect all pass.
- [ ] **Step 7: Commit** `feat: change station with next and previous commands`.

### Task 3: Keep the station name visible

**Files:** Modify `FreeRadio/Playback/PlaybackSession.swift`, `README.md`; test `FreeRadioTests/PlaybackTests.swift`

**Interface produced:** `PlaybackSession.nowPlayingText(station: Station, metadata: TrackMetadata?) -> [String: Any]`, static, returning title, artist and album

- [ ] **Step 1: Write failing test** `testNowPlayingKeepsStationNameWithTrack`. Station "KEXP" with title "Song", artist "Band": title "Song", artist "Band", album "KEXP". With nil metadata: title "KEXP", artist "Live Radio", album "KEXP".
- [ ] **Step 2: Run TEST.** Expect a compile failure: no `nowPlayingText`.
- [ ] **Step 3: Implement** using `MPMediaItemPropertyAlbumTitle`; `updateNowPlaying` builds its dictionary from this. Keep the existing fallbacks, live-stream flag, rate and artwork.
- [ ] **Step 4: Add README feature bullet:** "**Car and headphone buttons** — forward/back steps through your pinned stations."
- [ ] **Step 5: Run TEST.** Expect all pass.
- [ ] **Step 6: Commit** `feat: show station name in now playing album field`.

## Check in the Jeep (user)

With three pins and the phone locked: forward and back change station and wrap; the display updates; pause then forward starts the next station.
