import MediaPlayer
import XCTest
@testable import FreeRadio

@MainActor
final class StationSkipperTests: XCTestCase {
    func testSkipSelectsRemembersAndStartsStation() {
        let (library, playback, skipper) = makeSkipper(pinning: ["a", "b"], playing: "a")
        defer { playback.stop() }
        playback.pause()

        skipper.skip(.next)

        XCTAssertEqual(playback.station?.id, "b")
        XCTAssertEqual(library.lastSelected?.id, "b")
        XCTAssertEqual(playback.state, .loading)
    }

    func testRapidSkipsStepFromLatestStation() {
        let (_, playback, skipper) = makeSkipper(pinning: ["a", "b", "c"], playing: "a")
        defer { playback.stop() }

        skipper.skip(.next)
        skipper.skip(.next)

        XCTAssertEqual(playback.station?.id, "c")
    }

    func testSkipUsesCurrentPins() {
        let (library, playback, skipper) = makeSkipper(pinning: ["a", "b"], playing: "a")
        defer { playback.stop() }
        library.togglePin(station("c"))
        library.togglePin(station("b"))

        skipper.skip(.next)

        XCTAssertEqual(playback.station?.id, "c")
    }

    func testCommandsEnabledOnlyWithSomewhereToGo() {
        let (library, playback, skipper) = makeSkipper(pinning: ["a"], playing: "a")
        defer { playback.stop() }

        skipper.refreshAvailability()
        assertCommands(enabled: false)

        library.togglePin(station("b"))
        skipper.refreshAvailability()
        assertCommands(enabled: true)
    }

    func testSkippingOntoOnlyPinDisablesCommands() {
        let (_, playback, skipper) = makeSkipper(pinning: ["a"], playing: "x")
        defer { playback.stop() }
        skipper.refreshAvailability()
        assertCommands(enabled: true)

        skipper.skip(.next)

        XCTAssertEqual(playback.station?.id, "a")
        assertCommands(enabled: false)
    }

    private func assertCommands(enabled: Bool, line: UInt = #line) {
        let commands = MPRemoteCommandCenter.shared()
        XCTAssertEqual(commands.nextTrackCommand.isEnabled, enabled, line: line)
        XCTAssertEqual(commands.previousTrackCommand.isEnabled, enabled, line: line)
    }

    private func makeSkipper(pinning ids: [String], playing id: String)
        -> (StationLibrary, PlaybackSession, StationSkipper) {
        let library = StationLibrary(storage: MemoryLibraryStorage())
        ids.forEach { library.togglePin(station($0)) }
        let playback = PlaybackSession()
        playback.select(station(id))
        return (library, playback, StationSkipper(library: library, playback: playback))
    }

    private func station(_ id: String) -> Station {
        Station(id: id, name: "Station \(id)", streamURL: URL(string: "http://127.0.0.1:9/\(id)")!)
    }
}
