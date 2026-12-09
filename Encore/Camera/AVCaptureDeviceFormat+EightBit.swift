import AVFoundation

extension AVCaptureDevice.Format {
    /// The ordinary 8-bit 4:2:0 video formats, not the 10-bit HDR (HLG) ones: the cameras pick their picture
    /// only among these, so the colours look the same everywhere.
    nonisolated var isEightBit: Bool {
        let subtype = CMFormatDescriptionGetMediaSubType(formatDescription)
        return subtype == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
            || subtype == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
    }
}
