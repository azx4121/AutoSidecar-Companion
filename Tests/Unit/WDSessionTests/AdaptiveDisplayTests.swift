import XCTest
import WDSession

final class AdaptiveDisplayTests: XCTestCase {
    private func peer(rate: UInt16 = 120, hdr: Bool = false, p3: Bool = false, hevc: Bool = true) -> Hello {
        Hello(role: .client, deviceName: "Test panel", pixelWidth: 2732, pixelHeight: 2048,
              scale: 2, maxRefreshHz: rate, codecs: hevc ? [.h264, .hevc] : [.h264],
              supportsHDR10: hdr, supportsDisplayP3: p3)
    }

    private func policy(_ hello: Hello, cap: Int = 120, hostHDR: Bool = true, allowHDR: Bool = true,
                        p3: Bool = true, srgb: Bool = false, h264: Bool = false) -> AdaptiveDisplayPolicy {
        AdaptiveDisplayPolicy(hello: hello, limit: cap, hostHDR: hostHDR, allowHDR: allowHDR,
                              allowDisplayP3: p3, explicitSRGB: srgb, forcedH264: h264)
    }

    func testHDRAndP3AreNegotiatedNotImpliedByRefresh() {
        XCTAssertTrue(policy(peer(hdr: true, p3: true)).hdr10)
        XCTAssertFalse(policy(peer(hdr: true, p3: true)).displayP3)
        XCTAssertTrue(policy(peer(rate: 60, p3: true)).displayP3)
        XCTAssertEqual(policy(peer(rate: 60, p3: true)).refreshHz, 60)
        XCTAssertFalse(policy(peer(rate: 120)).displayP3)
        XCTAssertEqual(policy(peer(rate: 120)).refreshHz, 120)
        XCTAssertEqual(policy(peer(rate: 120), cap: 60).refreshHz, 60)
        XCTAssertEqual(policy(peer(rate: 48), cap: 60).refreshHz, 48)
    }

    func testFallbacksAndExplicitSRGB() {
        let advertised = peer(hdr: true, p3: true)
        XCTAssertTrue(policy(advertised, hostHDR: false).displayP3)
        XCTAssertTrue(policy(advertised, allowHDR: false).displayP3)
        XCTAssertFalse(policy(advertised, allowHDR: false, p3: false).displayP3)
        XCTAssertFalse(policy(advertised, srgb: true).hdr10)
        XCTAssertFalse(policy(advertised, srgb: true).displayP3)
        XCTAssertFalse(policy(advertised, h264: true).hdr10)
        XCTAssertFalse(policy(peer(hdr: true, hevc: false)).hdr10)
    }

    func testLegacyAndNewWireProfiles() throws {
        let old = peer()
        let wide = peer(p3: true)
        let before = SessionCodec.encode(.hello(old))
        let after = SessionCodec.encode(.hello(wide))
        XCTAssertEqual(before.count, after.count)
        XCTAssertEqual(zip(before, after).filter { $0.0 != $0.1 }.count, 1)
        XCTAssertEqual(try SessionCodec.decodeControl(before), .hello(old))
        XCTAssertEqual(try SessionCodec.decodeControl(after), .hello(wide))
        var config = StreamConfig(pixelWidth: 2732, pixelHeight: 2048, pointWidth: 1366,
                                  pointHeight: 1024, refreshHz: 120, codec: .hevc)
        XCTAssertEqual(SessionCodec.encode(.streamConfig(config)).last, VideoCodec.hevc.rawValue)
        config.displayP3 = true
        XCTAssertEqual(try SessionCodec.decodeControl(SessionCodec.encode(.streamConfig(config))), .streamConfig(config))
        config.hdr10 = true
        XCTAssertThrowsError(try SessionCodec.decodeControl(SessionCodec.encode(.streamConfig(config))))
    }

    func testSustainedDropsNotIdleOrOneOffSpike() {
        var backpressure = RefreshBackpressure(initialDrops: 50)
        XCTAssertFalse(backpressure.shouldUseSixty(droppedFrames: 70, encodedFPS: 1))
        XCTAssertFalse(backpressure.shouldUseSixty(droppedFrames: 80, encodedFPS: 70))
        XCTAssertFalse(backpressure.shouldUseSixty(droppedFrames: 80, encodedFPS: 90))
        XCTAssertFalse(backpressure.shouldUseSixty(droppedFrames: 90, encodedFPS: 70))
        XCTAssertTrue(backpressure.shouldUseSixty(droppedFrames: 98, encodedFPS: 70))
    }

    func testThermalLimitAndGamutAreIndependent() throws {
        let profile = try XCTUnwrap(ReceiverPanel(model: "", builtIn: true,
            nativeSize: CGSize(width: 2064, height: 2752), displayScale: 2, portrait: true,
            maximumFPS: 120, lowPower: false, hevc: true, hdrPlayback: false, headroom: 1,
            wideGamut: true, thermalLimited: true))
        XCTAssertEqual(profile.width, 2064)
        XCTAssertEqual(profile.height, 2752)
        XCTAssertEqual(profile.maxRefreshHz, 60)
        XCTAssertTrue(profile.supportsDisplayP3)
        XCTAssertFalse(profile.supportsHDR10)
    }
}
