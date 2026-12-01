import Foundation

/// The display profile sent in the existing hello. Missing screen data delays negotiation.
public struct ReceiverPanel: Equatable, Sendable {
    public let width: UInt32
    public let height: UInt32
    public let scale: UInt8
    public let maxRefreshHz: UInt16
    public let supportsHDR10: Bool
    public let supportsDisplayP3: Bool

    public init?(model: String, builtIn: Bool, nativeSize: CGSize, displayScale: CGFloat,
                 portrait: Bool, maximumFPS: Int, lowPower: Bool, hevc: Bool,
                 hdrPlayback: Bool, headroom: CGFloat, wideGamut: Bool = false,
                 thermalLimited: Bool = false) {
        guard builtIn,
              (1...16384).contains(nativeSize.width), (1...16384).contains(nativeSize.height),
              displayScale.isFinite, (1...4).contains(displayScale.rounded()),
              maximumFPS > 0 else { return nil }
        let correction = Self.zoomCorrection(for: model)
        let measured = correction ?? nativeSize
        let long = UInt32(max(measured.width, measured.height))
        let short = UInt32(min(measured.width, measured.height))
        width = portrait ? short : long
        height = portrait ? long : short
        scale = correction == nil ? UInt8(displayScale.rounded()) : 2
        maxRefreshHz = UInt16(min(maximumFPS, (lowPower || thermalLimited) ? 60 : 120))
        supportsDisplayP3 = wideGamut
        supportsHDR10 = hevc && hdrPlayback && headroom.isFinite && headroom > 1
    }

    /// On these two variants Display Zoom was observed to report a scaled backing raster.
    public static func zoomCorrection(for model: String) -> CGSize? {
        guard model == "iPad14,5" || model == "iPad14,6" else { return nil }
        return CGSize(width: 2732, height: 2048)
    }
}

/// Per-connection policy. A target selected here is not a measurement of the
/// panel's scanout or of delivered frames. Legacy peers still report size and rate.
public struct AdaptiveDisplayPolicy: Equatable, Sendable {
    public let refreshHz: Int
    public let hdr10: Bool
    public let displayP3: Bool

    public init(hello: Hello, limit: Int, hostHDR: Bool, allowHDR: Bool,
                allowDisplayP3: Bool, explicitSRGB: Bool, forcedH264: Bool) {
        refreshHz = max(1, min(120, limit, Int(hello.maxRefreshHz)))
        hdr10 = hostHDR && allowHDR && !explicitSRGB && !forcedH264 &&
            hello.supportsHDR10 && hello.codecs.contains(VideoCodec.hevc)
        displayP3 = !hdr10 && allowDisplayP3 && !explicitSRGB && hello.supportsDisplayP3
    }
}

/// Idle desktops are intentionally encoded below target. Two consecutive
/// windows of explicit transmit drops, not low FPS by itself, trigger a
/// one-way fallback for this connection.
public struct RefreshBackpressure: Sendable {
    private var lastDrops = 0
    private var badWindows = 0

    public init(initialDrops: Int = 0) { lastDrops = initialDrops }

    public mutating func shouldUseSixty(droppedFrames: Int, encodedFPS: Double) -> Bool {
        let delta = max(0, droppedFrames - lastDrops)
        lastDrops = droppedFrames
        badWindows = (delta >= 8 && encodedFPS >= 30) ? badWindows + 1 : 0
        return badWindows == 2
    }
}
