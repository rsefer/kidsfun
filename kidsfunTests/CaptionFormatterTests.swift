import Testing
@testable import KidsFun

struct CaptionFormatterTests {
    @Test func stripsTagsAndDecodesEntities() {
        let html = #"A <a href="/wiki/Lion">lion</a> &amp; cub &#8211; resting&nbsp;in the <b>shade</b>&#39;s edge"#
        #expect(CaptionFormatter.plainText(fromHTML: html) == "A lion & cub – resting in the shade's edge")
    }

    @Test func prefersTheEnglishBlockOfMultilingualDescriptions() {
        let html = #"<div class="description de" lang="de">Ein Löwe</div><div class="description en" lang="en">A lion</div>"#
        #expect(CaptionFormatter.plainText(fromHTML: html) == "A lion")
    }

    @Test func fallsBackToTheObjectNameWhenTheDescriptionIsMissingOrAFilename() {
        #expect(CaptionFormatter.caption(description: nil, objectName: "Male_lion_resting") == "Male lion resting")
        #expect(CaptionFormatter.caption(description: "IMG_1234.jpg", objectName: "Mountain gorilla") == "Mountain gorilla")
        #expect(CaptionFormatter.caption(description: "<p> </p>", objectName: "Zebra") == "Zebra")
    }

    @Test func truncatesLongCaptionsAtAWordBoundary() {
        let long = String(repeating: "elephant ", count: 40)
        let caption = CaptionFormatter.caption(description: long, objectName: nil)
        #expect(caption.hasSuffix("…"))
        #expect(caption.count <= CaptionFormatter.maxCaptionLength + 1)
        #expect(!caption.dropLast().hasSuffix(" "))
    }

    @Test func buildsCreditLinesWithoutTheLicense() {
        #expect(CaptionFormatter.credit(artistHTML: #"<a href="x">Jane Doe</a>"#) == "Photo: Jane Doe")
        #expect(CaptionFormatter.credit(artistHTML: nil) == nil)
        #expect(CaptionFormatter.credit(artistHTML: "") == nil)
    }
}
