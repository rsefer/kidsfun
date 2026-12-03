import Testing
@testable import KidsFun

struct ImagePipelineTests {
    private let megabyte: Int64 = 1024 * 1024

    @Test func smallDevicesGetTheFiveHundredMegabyteFloor() {
        #expect(ImagePipeline.diskCacheLimit(totalStorage: 32 * 1000 * megabyte) == 500 * UInt(megabyte))
        #expect(ImagePipeline.diskCacheLimit(totalStorage: nil) == 500 * UInt(megabyte))
    }

    @Test func largeDevicesGetOnePercentOfStorage() {
        let terabyte: Int64 = 1000 * 1000 * megabyte
        #expect(ImagePipeline.diskCacheLimit(totalStorage: terabyte) == UInt(terabyte / 100))
    }
}
