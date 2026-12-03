import Testing
@testable import KidsFun

struct PhotoStyleTests {
    @Test(arguments: [
        ("File:Gorilla 036.jpg", true),
        ("File:Gorilla group.jpeg", true),
        ("File:Gorilla.svg", false),
        ("File:Gorilla.png", false),
        ("File:Gorilla range map.jpg", false),
        ("File:Gorilla skeleton.jpg", false),
        ("File:Commons-logo.jpg", false),
        ("File:Lion hunt of Ashurbanipal relief.jpg", false),
        ("File:Lion (1896) plate 4.jpg", false),
    ])
    func photographsAcceptOnlyJPEGPhotos(title: String, expected: Bool) {
        #expect(PhotoStyle.photographs.accepts(fileTitle: title) == expected)
    }

    @Test(arguments: [
        ("File:Tyrannosaurus Sue skeleton.jpg", true),
        ("File:Triceratops restoration.png", true),
        ("File:Stegosaurus fossil mount.JPG", true),
        ("File:Stegosaurus.svg", false),
        ("File:Tyrannosaurus size comparison.png", false),
        ("File:Triceratops skeletal diagram.png", false),
        ("File:Allosaurus tooth.jpg", false),
        ("File:Diplodocus vertebra.jpg", false),
        ("File:Dinosaur range map.png", false),
        ("File:Triceratops spiral horns.jpg", false),
        ("File:Stegosaurus BW sketch.png", false),
        ("File:The dinosaurs of North America (1896).jpg", false),
    ])
    func paleoartAllowsSkeletonsAndArtwork(title: String, expected: Bool) {
        #expect(PhotoStyle.paleoart.accepts(fileTitle: title) == expected)
    }

    @Test func mimeTypesFollowTheStyle() {
        #expect(PhotoStyle.photographs.accepts(mimeType: "image/jpeg"))
        #expect(!PhotoStyle.photographs.accepts(mimeType: "image/png"))
        #expect(PhotoStyle.paleoart.accepts(mimeType: "image/png"))
        #expect(!PhotoStyle.paleoart.accepts(mimeType: "image/svg+xml"))
        #expect(!PhotoStyle.paleoart.accepts(mimeType: nil))
    }
}
