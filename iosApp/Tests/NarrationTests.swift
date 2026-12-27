import Foundation
import XCTest
@testable import Catecismo

final class NarrationTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    // MARK: - Sleep timer countdown

    func testTimedOptionsEndAfterTheirMinutes() {
        XCTAssertEqual(SpeechReader.deadline(for: .minutes5, from: now), now.addingTimeInterval(5 * 60))
        XCTAssertEqual(SpeechReader.deadline(for: .minutes15, from: now), now.addingTimeInterval(15 * 60))
        XCTAssertEqual(SpeechReader.deadline(for: .minutes30, from: now), now.addingTimeInterval(30 * 60))
        XCTAssertEqual(SpeechReader.deadline(for: .minutes45, from: now), now.addingTimeInterval(45 * 60))
        XCTAssertEqual(SpeechReader.deadline(for: .minutes60, from: now), now.addingTimeInterval(60 * 60))
    }

    func testEveryTimedOptionMatchesItsMinutes() {
        for option in SleepTimerOption.allCases {
            guard let minutes = option.minutes else { continue }
            XCTAssertEqual(SpeechReader.deadline(for: option, from: now), now.addingTimeInterval(TimeInterval(minutes * 60)), option.id)
        }
    }

    func testOffHasNoCountdown() {
        XCTAssertNil(SpeechReader.deadline(for: .off, from: now))
        XCTAssertNil(SleepTimerOption.off.minutes)
    }

    func testEndOfChapterHasNoCountdown() {
        XCTAssertNil(SpeechReader.deadline(for: .endOfChapter, from: now))
        XCTAssertNil(SleepTimerOption.endOfChapter.minutes)
    }

    func testSleepTimerIdsAreUnique() {
        let ids = SleepTimerOption.allCases.map(\.id)
        XCTAssertEqual(Set(ids).count, ids.count)
        XCTAssertEqual(ids.count, 7)
    }

    func testSleepTimerDefaultsToOffWithoutDeadline() {
        let reader = SpeechReader(defaults: freshDefaults(#function))
        XCTAssertEqual(reader.sleepTimer, .off)
        XCTAssertNil(reader.sleepDeadline)
    }

    func testChoosingATimerWhileIdleWaitsForPlayback() {
        let reader = SpeechReader(defaults: freshDefaults(#function))
        reader.setSleepTimer(.minutes15)
        XCTAssertEqual(reader.sleepTimer, .minutes15)
        // Nothing is playing, so the countdown has not started.
        XCTAssertNil(reader.sleepDeadline)
    }

    func testStopClearsTheSleepTimer() {
        let reader = SpeechReader(defaults: freshDefaults(#function))
        reader.setSleepTimer(.endOfChapter)
        reader.stop()
        XCTAssertEqual(reader.sleepTimer, .off)
        XCTAssertNil(reader.sleepDeadline)
    }

    // MARK: - Continuing into the next chapter

    func testChapterEndAdvancesOnlyWhenEverythingAllows() {
        XCTAssertTrue(SpeechReader.shouldAutoAdvance(isLastParagraph: true, hasNextChapter: true, autoAdvance: true, timer: .off))
        XCTAssertFalse(SpeechReader.shouldAutoAdvance(isLastParagraph: false, hasNextChapter: true, autoAdvance: true, timer: .off))
        XCTAssertFalse(SpeechReader.shouldAutoAdvance(isLastParagraph: true, hasNextChapter: false, autoAdvance: true, timer: .off))
        XCTAssertFalse(SpeechReader.shouldAutoAdvance(isLastParagraph: true, hasNextChapter: true, autoAdvance: false, timer: .off))
    }

    func testEndOfChapterTimerStopsAtTheChapterEnd() {
        XCTAssertFalse(SpeechReader.shouldAutoAdvance(isLastParagraph: true, hasNextChapter: true, autoAdvance: true, timer: .endOfChapter))
    }

    func testRunningCountdownDoesNotStopTheNextChapter() {
        XCTAssertTrue(SpeechReader.shouldAutoAdvance(isLastParagraph: true, hasNextChapter: true, autoAdvance: true, timer: .minutes30))
    }

    // MARK: - Helpers

    private func freshDefaults(_ name: String) -> UserDefaults {
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }
}
