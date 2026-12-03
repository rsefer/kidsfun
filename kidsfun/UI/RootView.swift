import SwiftUI

struct RootView: View {
    @State private var mode = FunMode.default

    var body: some View {
        switch mode {
        case .photos:
            PhotosHomeView()
        }
    }
}

#Preview {
    RootView()
}
