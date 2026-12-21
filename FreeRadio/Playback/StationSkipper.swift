import Foundation

/// Steps playback through the pinned stations for the system next/previous commands.
/// Calls its collaborators directly because car buttons arrive while the app is in the
/// background, where SwiftUI change handlers may not run.
@MainActor
final class StationSkipper {
    private let library: StationLibrary
    private let playback: PlaybackSession

    init(library: StationLibrary, playback: PlaybackSession) {
        self.library = library
        self.playback = playback
    }

    func skip(_ direction: SkipDirection) {
        guard let station = library.pin(direction, from: playback.station) else { return }
        library.select(station)
        playback.select(station)
        refreshAvailability()
    }

    func refreshAvailability() {
        playback.setSkipEnabled(library.pin(.next, from: playback.station) != nil)
    }
}
