import SwiftUI

@main
struct KidsFunApp: App {
    init() {
        ImagePipeline.configure()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
