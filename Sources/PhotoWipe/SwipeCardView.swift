import SwiftUI
import Photos

struct SwipeCardView: View {
    let card: AssetCard
    let onSwipeLeft: () -> Void
    let onSwipeRight: () -> Void

    @State private var image: UIImage?
    @State private var offset: CGSize = .zero
    @State private var rotation: Double = 0
    @State private var opacity: Double = 1

    private let fetcher = PhotoFetcher()

    var body: some View {
        ZStack(alignment: .top) {
            Group {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .clipped()
            .cornerRadius(20)
            .shadow(radius: 10)
            .overlay(overlayLabel.padding(16),
                     alignment: offset.width > 0 ? .topLeading : .topTrailing)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .onAppear {
            let s = UIScreen.main.bounds.size
            fetcher.requestImage(for: card.asset,
                                 targetSize: CGSize(width: s.width * 2, height: s.height * 2)) { img in
                self.image = img
            }
        }
        .offset(x: offset.width, y: offset.height)
        .rotationEffect(.degrees(rotation))
        .opacity(opacity)
        .gesture(
            DragGesture()
                .onChanged { value in
                    offset = value.translation
                    rotation = Double(value.translation.width / 20)
                }
                .onEnded { value in
                    let threshold: CGFloat = 120
                    if value.translation.width > threshold {
                        animateOut(to: 800) { onSwipeRight() }
                    } else if value.translation.width < -threshold {
                        animateOut(to: -800) { onSwipeLeft() }
                    } else {
                        withAnimation(.spring()) {
                            offset = .zero
                            rotation = 0
                        }
                    }
                }
        )
        .animation(.spring(), value: offset)
    }

    @ViewBuilder
    private var overlayLabel: some View {
        if offset.width > 40 {
            Text("ОСТАВИТЬ")
                .font(.headline).padding(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(lineWidth: 3))
        } else if offset.width < -40 {
            Text("УДАЛИТЬ")
                .font(.headline).padding(8)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(lineWidth: 3))
        }
    }

    private func animateOut(to x: CGFloat, completion: @escaping () -> Void) {
        withAnimation(.easeIn(duration: 0.2)) {
            offset = CGSize(width: x, height: 0)
            rotation = Double(x / 20)
            opacity = 0.6
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2, execute: completion)
    }
}
