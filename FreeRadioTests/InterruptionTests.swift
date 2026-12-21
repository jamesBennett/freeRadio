import AVFoundation
import Observation
import XCTest
@testable import FreeRadio

/// Posts synthetic audio-session notifications; plays a generated local file, not a live stream.
@MainActor
final class InterruptionTests: XCTestCase {
    func testInterruptionWhileLoadingPausesThenResumes() async throws {
        let playback = PlaybackSession()
        defer { playback.stop() }
        playback.select(try silentStation("a"))
        XCTAssertEqual(playback.state, .loading)

        post(.began)
        try await Task.sleep(for: .seconds(2))
        XCTAssertEqual(playback.state, .paused, "The item becoming ready must not undo the interruption")

        post(.ended, options: .shouldResume)
        try await waitForPlaying(playback)
    }

    func testStationChosenDuringInterruptionRestartsWhenItEnds() async throws {
        let playback = PlaybackSession()
        defer { playback.stop() }
        playback.select(try silentStation("a"))
        try await waitForPlaying(playback)
        post(.began)
        try await Task.sleep(for: .milliseconds(200))
        playback.select(try silentStation("b"))
        try await waitForPlaying(playback)

        let restarted = expectation(description: "Playback starts again after the interruption")
        withObservationTracking { _ = playback.state } onChange: { restarted.fulfill() }
        post(.ended, options: .shouldResume)
        await fulfillment(of: [restarted], timeout: 3)

        try await waitForPlaying(playback)
        XCTAssertEqual(playback.station?.id, "b")
    }

    func testPauseDuringInterruptionStaysPaused() async throws {
        let playback = PlaybackSession()
        defer { playback.stop() }
        playback.select(try silentStation("a"))
        try await waitForPlaying(playback)
        post(.began)
        try await Task.sleep(for: .milliseconds(200))
        playback.pause()

        post(.ended, options: .shouldResume)
        try await Task.sleep(for: .seconds(1))

        XCTAssertEqual(playback.state, .paused)
    }

    func testOutputDisconnectDuringInterruptionCancelsResume() async throws {
        let playback = PlaybackSession()
        defer { playback.stop() }
        playback.select(try silentStation("a"))
        try await waitForPlaying(playback)
        post(.began)
        try await Task.sleep(for: .milliseconds(200))

        NotificationCenter.default.post(name: AVAudioSession.routeChangeNotification, object: nil, userInfo: [
            AVAudioSessionRouteChangeReasonKey: AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue
        ])
        try await Task.sleep(for: .milliseconds(200))
        post(.ended, options: .shouldResume)
        try await Task.sleep(for: .seconds(1))

        XCTAssertEqual(playback.state, .paused, "Radio must not resume on the phone speaker after the car disconnects")
    }

    private func post(_ type: AVAudioSession.InterruptionType,
                      options: AVAudioSession.InterruptionOptions = []) {
        NotificationCenter.default.post(name: AVAudioSession.interruptionNotification, object: nil, userInfo: [
            AVAudioSessionInterruptionTypeKey: type.rawValue,
            AVAudioSessionInterruptionOptionKey: options.rawValue
        ])
    }

    private func waitForPlaying(_ playback: PlaybackSession, line: UInt = #line) async throws {
        for _ in 0..<100 where playback.state != .playing {
            try await Task.sleep(for: .milliseconds(50))
        }
        XCTAssertEqual(playback.state, .playing, line: line)
    }

    private func silentStation(_ id: String) throws -> Station {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).caf")
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        let format = try XCTUnwrap(AVAudioFormat(standardFormatWithSampleRate: 8000, channels: 1))
        let buffer = try XCTUnwrap(AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 8000 * 30))
        buffer.frameLength = buffer.frameCapacity
        try AVAudioFile(forWriting: url, settings: format.settings).write(from: buffer)
        return Station(id: id, name: "Station \(id)", streamURL: url)
    }
}
