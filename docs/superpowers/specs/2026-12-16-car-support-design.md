# Car support: change station with forward/back

Status: approved 2026-12-16.

**Intent.** Change station from the car's forward/back buttons. Reference car: 2017 Jeep Grand Cherokee; should work in most cars.

**Today.** `PlaybackSession` registers only play, pause and stop remote commands, so forward/back do nothing.

## Behavior

- Forward/back steps through pinned stations in pinned order, wrapping at the ends.
- Current station not pinned (or none selected): forward goes to the first pin, back to the last.
- Skipping while paused starts the new station.
- Commands are disabled when there is no other pinned station to go to.
- The new station is remembered, same as tapping it.
- Now Playing carries the station name in the album field, so it stays visible alongside song info.

## Approaches

1. **System next/previous commands over pinned stations (picked).** Standard commands; also covers steering wheel buttons, headphones, lock screen and CarPlay Now Playing.
2. Step through search results. Rejected: unpredictable while driving.
3. Full CarPlay app. Deferred: needs Apple's entitlement and a CarPlay-capable car.

## Non-goals

Car-specific code, CarPlay browsing UI, new in-app skip buttons.

## Verification

Unit tests for stepping logic; full test suite on the simulator. Physical button check in the Jeep is the user's.

## Left to the builder

Type names, and how the library is wired to the playback session.
