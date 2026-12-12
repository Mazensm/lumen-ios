import XCTest
@testable import Lumen

final class TextStabilizerTests: XCTestCase {
    func testWaitsForStableTextThenSpeaksOnce() {
        var s = TextStabilizer()
        let sign = ["EXIT", "Stairs to Platform 2"]
        XCTAssertNil(s.ingest(sign))
        XCTAssertNil(s.ingest(sign))
        XCTAssertEqual(s.ingest(sign), "EXIT\nStairs to Platform 2")
        XCTAssertNil(s.ingest(sign), "doesn't repeat what it just said")
    }

    func testToleratesOCRJitterBetweenFrames() {
        var s = TextStabilizer()
        XCTAssertNil(s.ingest(["Take 1 tablet daily with food"]))
        XCTAssertNil(s.ingest(["Take 1 tab1et daily with food"]))
        XCTAssertNotNil(s.ingest(["Take 1 tablet daily with food"]))
    }

    func testSpeaksNewTextWhenCameraMoves() {
        var s = TextStabilizer()
        for _ in 0..<3 { _ = s.ingest(["Pharmacy"]) }
        XCTAssertEqual(s.lastSpoken, "Pharmacy")
        XCTAssertNil(s.ingest(["Restrooms on the left"]))
        XCTAssertNil(s.ingest(["Restrooms on the left"]))
        XCTAssertEqual(s.ingest(["Restrooms on the left"]), "Restrooms on the left")
    }

    func testIgnoresNoise() {
        var s = TextStabilizer()
        for _ in 0..<5 { XCTAssertNil(s.ingest(["|", "1", " ", ".."])) }
    }

    func testSimilarity() {
        XCTAssertEqual(TextStabilizer.similarity(["a", "b"], ["a", "b"]), 1)
        XCTAssertEqual(TextStabilizer.similarity(["a", "b"], ["b", "c"]), 1.0 / 3.0, accuracy: 1e-9)
        XCTAssertEqual(TextStabilizer.words("Hello, WORLD! hello"), ["hello", "world"])
    }
}

final class CurrencyTests: XCTestCase {
    func testReadsCommonBillFronts() {
        XCTAssertEqual(CurrencyReader.read(["FEDERAL RESERVE NOTE", "THE UNITED STATES OF AMERICA", "20", "TWENTY DOLLARS", "20"]), .twenty)
        XCTAssertEqual(CurrencyReader.read(["THE UNITED STATES OF AMERICA", "5", "FIVE DOLLARS"]), .five)
        XCTAssertEqual(CurrencyReader.read(["THE UNITED STATES OF AMERICA", "ONE DOLLAR", "1", "1"]), .one)
    }

    func testOneHundredIsNotOne() {
        XCTAssertEqual(CurrencyReader.read(["THE UNITED STATES OF AMERICA", "ONE HUNDRED DOLLARS", "100"]), .hundred)
    }

    func testBillBackWithMotto() {
        XCTAssertEqual(CurrencyReader.read(["IN GOD WE TRUST", "TEN DOLLARS", "10"]), .ten)
    }

    func testRejectsThingsThatAreNotBills() {
        XCTAssertNil(CurrencyReader.read(["Total 20.00", "Thank you"]), "a receipt is not a bill")
        XCTAssertNil(CurrencyReader.read(["THE UNITED STATES OF AMERICA"]), "no denomination visible")
        XCTAssertNil(CurrencyReader.read(["THIS NOTE IS LEGAL TENDER FOR ALL DEBTS"]), "TENDER is not TEN")
    }

    func testAmbiguousReadingsAreRejected() {
        XCTAssertNil(CurrencyReader.read(["UNITED STATES", "5", "10"]))
    }

    func testIgnoresSerialNumbersAndYears() {
        XCTAssertEqual(CurrencyReader.read(["FEDERAL RESERVE NOTE", "SERIES 2017", "MB 12345678 A", "FIFTY", "50"]), .fifty)
    }

    func testVoterNeedsAgreementAndDoesNotRepeat() {
        var voter = CurrencyVoter()
        XCTAssertNil(voter.vote(.twenty))
        XCTAssertEqual(voter.vote(.twenty), .twenty)
        XCTAssertNil(voter.vote(.twenty), "same bill still in view")
        XCTAssertNil(voter.vote(.five))
        XCTAssertEqual(voter.vote(.five), .five, "a different bill is announced")
    }

    func testVoterReannouncesAfterBillIsRemoved() {
        var voter = CurrencyVoter()
        _ = voter.vote(.ten)
        XCTAssertEqual(voter.vote(.ten), .ten)
        for _ in 0..<4 { XCTAssertNil(voter.vote(nil)) }
        _ = voter.vote(.ten)
        XCTAssertEqual(voter.vote(.ten), .ten)
    }

    func testFlickerDoesNotTriggerAnnouncement() {
        var voter = CurrencyVoter()
        XCTAssertNil(voter.vote(.one))
        XCTAssertNil(voter.vote(.ten))
        XCTAssertNil(voter.vote(.one))
    }
}

final class LightAndSceneTests: XCTestCase {
    func testLightLevel() {
        XCTAssertEqual(LightMeter.level([]), 0)
        XCTAssertEqual(LightMeter.level([0, 255]), 0.5, accuracy: 0.001)
        XCTAssertEqual(LightMeter.level([255, 255]), 1)
    }

    func testPitchRisesWithLight() {
        XCTAssertEqual(LightMeter.frequency(for: 0), 150, accuracy: 0.01)
        XCTAssertGreaterThan(LightMeter.frequency(for: 0.6), LightMeter.frequency(for: 0.3))
        XCTAssertEqual(LightMeter.frequency(for: 2), LightMeter.frequency(for: 1), "clamped")
        XCTAssertEqual(LightMeter.describe(0.02), "Dark")
        XCTAssertEqual(LightMeter.describe(0.9), "Very bright")
    }

    func testPrefersSpecificLabels() {
        let labels = [
            Classification(identifier: "animal", confidence: 0.95),
            Classification(identifier: "dog", confidence: 0.8),
            Classification(identifier: "grass", confidence: 0.5),
            Classification(identifier: "sky", confidence: 0.1),
        ]
        XCTAssertEqual(SceneDescriber.describe(labels), "Possibly dog and grass.")
    }

    func testFallsBackToBroadLabels() {
        XCTAssertEqual(SceneDescriber.describe([Classification(identifier: "furniture", confidence: 0.7)]), "Possibly furniture.")
        XCTAssertNil(SceneDescriber.describe([Classification(identifier: "chair", confidence: 0.1)]))
    }

    func testHumanizesAndLists() {
        let labels = [
            Classification(identifier: "dining_table", confidence: 0.7),
            Classification(identifier: "chair", confidence: 0.6),
            Classification(identifier: "window", confidence: 0.5),
        ]
        XCTAssertEqual(SceneDescriber.describe(labels), "Possibly dining table, chair, and window.")
    }

    func testPeoplePositions() {
        XCTAssertNil(SceneDescriber.describePeople(centers: []))
        XCTAssertEqual(SceneDescriber.describePeople(centers: [0.5]), "One person ahead.")
        XCTAssertEqual(SceneDescriber.describePeople(centers: [0.9, 0.1]), "Two people: on your left and on your right.")
        XCTAssertEqual(SceneDescriber.describePeople(centers: [0.45, 0.55, 0.1]), "Three people: on your left and ahead.")
    }
}
