import Foundation
import Testing
@testable import KidsFun

struct WikipediaClientTests {
    @Test func leadImagesFollowNormalizationAndRedirects() async throws {
        let json = """
        {"query": {
          "normalized": [{"from": "polar bear", "to": "Polar bear"}],
          "redirects": [{"from": "Hippo", "to": "Hippopotamus"}],
          "pages": [
            {"title": "Hippopotamus", "thumbnail": {"source": "https://thumb.example/hippo.jpg"}},
            {"title": "Polar bear", "thumbnail": {"source": "https://thumb.example/bear.jpg"}},
            {"title": "Gorilla"}
          ]}}
        """
        let client = WikipediaClient(transport: StubTransport { request in
            #expect(request.queryValue("prop") == "pageimages")
            #expect(request.queryValue("titles") == "Hippo|polar bear|Gorilla")
            return Data(json.utf8)
        })
        let urls = try await client.leadImages(for: ["Hippo", "polar bear", "Gorilla"])
        #expect(urls["Hippo"]?.absoluteString == "https://thumb.example/hippo.jpg")
        #expect(urls["polar bear"]?.absoluteString == "https://thumb.example/bear.jpg")
        #expect(urls["Gorilla"] == nil)
    }

    @Test func photoPoolKeepsOnlyLargePhotosAndBuildsCaptions() async throws {
        let listing = """
        {"query": {"pages": [{"title": "Lion", "images": [
          {"title": "File:Lion roaring.jpg"}, {"title": "File:Lion tiny.jpg"}, {"title": "File:Lion.svg"},
          {"title": "File:Lion range map.jpg"}, {"title": "File:Commons-logo.svg"}, {"title": "File:Lion cub.JPG"}
        ]}]}}
        """
        let info = """
        {"query": {"pages": [
          {"title": "File:Lion roaring.jpg", "imageinfo": [{
            "width": 3000, "height": 2000, "mime": "image/jpeg",
            "thumburl": "https://thumb.example/lion-roaring-1280.jpg",
            "extmetadata": {
              "ImageDescription": {"value": "A lion <i>roaring</i> at dawn"},
              "Artist": {"value": "<a href=\\"u\\">Jane</a>"},
              "LicenseShortName": {"value": "CC BY 4.0"}}}]},
          {"title": "File:Lion tiny.jpg", "imageinfo": [{"width": 200, "height": 150, "mime": "image/jpeg", "thumburl": "https://thumb.example/tiny.jpg"}]},
          {"title": "File:Lion cub.JPG", "imageinfo": [{
            "width": 1600, "height": 1200, "mime": "image/jpeg", "url": "https://upload.example/cub.jpg",
            "extmetadata": {"ObjectName": {"value": "Lion cub"}}}]}
        ]}}
        """
        let client = WikipediaClient(transport: StubTransport { request in
            Data((request.queryValue("prop") == "images" ? listing : info).utf8)
        })
        let pool = try await client.photoPool(for: Animal(name: "Lion", articles: ["Lion"]))

        #expect(pool.map(\.id) == ["File:Lion cub.JPG", "File:Lion roaring.jpg"])
        let roaring = try #require(pool.last)
        #expect(roaring.caption == "A lion roaring at dawn")
        #expect(roaring.credit == "Photo: Jane · CC BY 4.0")
        #expect(roaring.imageURL.absoluteString == "https://thumb.example/lion-roaring-1280.jpg")
        #expect(pool.first?.caption == "Lion cub")
    }

    /// Wikipedia articles list relatives, fossils and look-alikes; only photos mentioning the animal should win.
    @Test func photoPoolPrefersPhotosThatMentionTheAnimal() async throws {
        func json(count: Int, offTopic: Int) -> (listing: String, info: String) {
            let names = (1...count).map { "File:Lion \($0).jpg" } + (1...offTopic).map { "File:Okapi \($0).jpg" }
            let listing = #"{"query": {"pages": [{"title": "Lion", "images": [\#(names.map { #"{"title": "\#($0)"}"# }.joined(separator: ","))]}]}}"#
            let pages = names.map {
                #"{"title": "\#($0)", "imageinfo": [{"width": 1600, "height": 1000, "mime": "image/jpeg", "thumburl": "https://thumb.example/x.jpg"}]}"#
            }
            return (listing, #"{"query": {"pages": [\#(pages.joined(separator: ","))]}}"#)
        }
        let lion = Animal(name: "Lion", articles: ["Lion"])

        let plenty = json(count: 12, offTopic: 5)
        let strict = WikipediaClient(transport: StubTransport { Data(($0.queryValue("prop") == "images" ? plenty.listing : plenty.info).utf8) })
        let filtered = try await strict.photoPool(for: lion)
        #expect(filtered.count == 12)
        #expect(filtered.allSatisfy { $0.id.contains("Lion") })

        let sparse = json(count: 4, offTopic: 8)
        let lenient = WikipediaClient(transport: StubTransport { Data(($0.queryValue("prop") == "images" ? sparse.listing : sparse.info).utf8) })
        #expect(try await lenient.photoPool(for: lion).count == 12, "off-topic photos fill a sparse pool")
    }

    @Test func photoPoolThrowsWhenNothingSuitableIsFound() async {
        let client = WikipediaClient(transport: StubTransport { _ in
            Data(#"{"query": {"pages": [{"title": "Lion", "images": [{"title": "File:Lion.svg"}]}]}}"#.utf8)
        })
        await #expect(throws: WikipediaError.noPhotos) {
            try await client.photoPool(for: Animal(name: "Lion", articles: ["Lion"]))
        }
    }

    @Test func requestsAreCacheableAndIdentifyThemselves() async throws {
        let client = WikipediaClient(transport: StubTransport { request in
            #expect(request.queryValue("maxage") == "86400")
            #expect(request.queryValue("formatversion") == "2")
            #expect(request.value(forHTTPHeaderField: "User-Agent")?.hasPrefix("SeferKidsFun") == true)
            return Data(#"{"query": {"pages": []}}"#.utf8)
        })
        _ = try await client.leadImages(for: ["Lion"])
    }

    @Test(arguments: [
        ("File:Gorilla 036.jpg", true),
        ("File:Gorilla group.jpeg", true),
        ("File:Gorilla.svg", false),
        ("File:Gorilla.png", false),
        ("File:Gorilla range map.jpg", false),
        ("File:Gorilla skeleton.jpg", false),
        ("File:Commons-logo.jpg", false),
        ("File:Lion hunt of Ashurbanipal relief.jpg", false),
    ])
    func filtersLikelyPhotosByFileName(title: String, expected: Bool) {
        #expect(WikipediaClient.isLikelyPhoto(title) == expected)
    }
}
