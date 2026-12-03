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
              "Artist": {"value": "<a href=\\"u\\">Jane</a>"}}}]},
          {"title": "File:Lion tiny.jpg", "imageinfo": [{"width": 200, "height": 150, "mime": "image/jpeg", "thumburl": "https://thumb.example/tiny.jpg"}]},
          {"title": "File:Lion cub.JPG", "imageinfo": [{
            "width": 1600, "height": 1200, "mime": "image/jpeg", "url": "https://upload.example/cub.jpg",
            "extmetadata": {"ObjectName": {"value": "Lion cub"}}}]}
        ]}}
        """
        let client = WikipediaClient(transport: StubTransport { request in
            Data((request.queryValue("prop") == "images" ? listing : info).utf8)
        })
        let pool = try await client.photoPool(for: Subject(name: "Lion", articles: ["Lion"]))

        #expect(pool.map(\.id) == ["File:Lion cub.JPG", "File:Lion roaring.jpg"])
        let roaring = try #require(pool.last)
        #expect(roaring.caption == "A lion roaring at dawn")
        #expect(roaring.credit == "Photo: Jane")
        #expect(roaring.imageURL.absoluteString == "https://thumb.example/lion-roaring-1280.jpg")
        #expect(pool.first?.caption == "Lion cub")
    }

    /// Wikipedia articles list relatives, fossils and look-alikes; only photos mentioning the subject should win.
    @Test func photoPoolPrefersPhotosThatMentionTheSubject() async throws {
        func json(count: Int, offTopic: Int) -> (listing: String, info: String) {
            let names = (1...count).map { "File:Lion \($0).jpg" } + (1...offTopic).map { "File:Okapi \($0).jpg" }
            let listing = #"{"query": {"pages": [{"title": "Lion", "images": [\#(names.map { #"{"title": "\#($0)"}"# }.joined(separator: ","))]}]}}"#
            let pages = names.map {
                #"{"title": "\#($0)", "imageinfo": [{"width": 1600, "height": 1000, "mime": "image/jpeg", "thumburl": "https://thumb.example/x.jpg"}]}"#
            }
            return (listing, #"{"query": {"pages": [\#(pages.joined(separator: ","))]}}"#)
        }
        let lion = Subject(name: "Lion", articles: ["Lion"])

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
            try await client.photoPool(for: Subject(name: "Lion", articles: ["Lion"]))
        }
    }

    @Test func leadImagesAreRequestedInBatchesOfFifty() async throws {
        let titles = (1...120).map { "Article \($0)" }
        let batchSizes = BatchRecorder()
        let client = WikipediaClient(transport: StubTransport { request in
            batchSizes.record(request.queryValue("titles")?.split(separator: "|").count ?? 0)
            return Data(#"{"query": {"pages": []}}"#.utf8)
        })
        _ = try await client.leadImages(for: titles)
        #expect(batchSizes.sizes.sorted() == [20, 50, 50])
    }

    @Test func paleoartPoolsKeepSkeletonsAndPNGRestorations() async throws {
        let listing = """
        {"query": {"pages": [{"title": "Triceratops", "images": [
          {"title": "File:Triceratops skeleton.jpg"}, {"title": "File:Triceratops restoration.png"},
          {"title": "File:Triceratops tooth.jpg"}, {"title": "File:Triceratops.svg"}
        ]}]}}
        """
        func page(_ title: String, mime: String) -> String {
            #"{"title": "\#(title)", "imageinfo": [{"width": 1600, "height": 1000, "mime": "\#(mime)", "thumburl": "https://thumb.example/x.jpg"}]}"#
        }
        let info = #"{"query": {"pages": [\#(page("File:Triceratops skeleton.jpg", mime: "image/jpeg")),\#(page("File:Triceratops restoration.png", mime: "image/png"))]}}"#
        let client = WikipediaClient(transport: StubTransport { Data(($0.queryValue("prop") == "images" ? listing : info).utf8) })
        let triceratops = Subject(name: "Triceratops", articles: ["Triceratops"], style: .paleoart)

        let pool = try await client.photoPool(for: triceratops)
        #expect(pool.map(\.id) == ["File:Triceratops restoration.png", "File:Triceratops skeleton.jpg"])
    }

    @Test func categorySubjectsMixEveryCategoryAndSkipTheKeywordFilter() async throws {
        let restorations = #"{"query": {"categorymembers": [{"title": "File:Art one.jpg"}, {"title": "File:Triceratops bone.jpg"}]}}"#
        let models = #"{"query": {"categorymembers": [{"title": "File:Model one.jpg"}]}}"#
        let info = #"""
        {"query": {"pages": [
          {"title": "File:Art one.jpg", "imageinfo": [{"width": 1600, "height": 1000, "mime": "image/jpeg", "thumburl": "https://thumb.example/a.jpg"}]},
          {"title": "File:Model one.jpg", "imageinfo": [{"width": 1600, "height": 1000, "mime": "image/jpeg", "thumburl": "https://thumb.example/m.jpg"}]}
        ]}}
        """#
        let client = WikipediaClient(transport: StubTransport { request in
            guard request.queryValue("list") == "categorymembers" else { return Data(info.utf8) }
            #expect(request.url?.host() == "commons.wikimedia.org", "Commons categories are not visible on en.wikipedia.org")
            return Data((request.queryValue("cmtitle") == "Category:Triceratops life restorations" ? restorations : models).utf8)
        })
        let subject = Subject(
            name: "Triceratops", articles: ["Triceratops"], style: .paleoart,
            commonsCategories: ["Triceratops life restorations", "Triceratops models"]
        )
        // Neither file name mentions "triceratops", yet both belong: the category already says so.
        #expect(try await client.photoPool(for: subject).map(\.id) == ["File:Art one.jpg", "File:Model one.jpg"])
    }

    @Test func fileImagesResolveCommonsTitlesToThumbnails() async throws {
        let client = WikipediaClient(transport: StubTransport { request in
            #expect(request.queryValue("titles") == "File:Trexg.jpg|File:Missing.jpg")
            return Data(#"{"query": {"pages": [{"title": "File:Trexg.jpg", "imageinfo": [{"thumburl": "https://thumb.example/trex.jpg"}]}, {"title": "File:Missing.jpg", "missing": true}]}}"#.utf8)
        })
        let urls = try await client.fileImages(for: ["File:Trexg.jpg", "File:Missing.jpg"])
        #expect(urls["File:Trexg.jpg"]?.absoluteString == "https://thumb.example/trex.jpg")
        #expect(urls["File:Missing.jpg"] == nil)
    }

    @Test func subjectLeadImagesUseCuratedFilesWhenSet() async throws {
        let client = WikipediaClient(transport: StubTransport { request in
            if request.queryValue("prop") == "pageimages" {
                return Data(#"{"query": {"pages": [{"title": "Lion", "thumbnail": {"source": "https://thumb.example/lion.jpg"}}]}}"#.utf8)
            }
            return Data(#"{"query": {"pages": [{"title": "File:Trexg.jpg", "imageinfo": [{"thumburl": "https://thumb.example/trex.jpg"}]}]}}"#.utf8)
        })
        let lion = Subject(name: "Lion", articles: ["Lion"])
        let trex = Subject(name: "T. rex", articles: ["Tyrannosaurus"], style: .paleoart, leadFile: "File:Trexg.jpg")

        let urls = try await client.leadImages(for: [lion, trex])
        #expect(urls[lion.id]?.absoluteString == "https://thumb.example/lion.jpg")
        #expect(urls[trex.id]?.absoluteString == "https://thumb.example/trex.jpg")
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
}
