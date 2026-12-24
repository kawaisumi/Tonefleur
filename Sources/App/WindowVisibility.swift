import AppKit
import SwiftUI

extension View {
    /// 追蹤所在的視窗是否真的看得見，用來在看不見時暫停定時重畫。
    ///
    /// 不能靠 view 是否存在或 `onDisappear` 判斷：選單列面板收起、視窗關閉時，
    /// SwiftUI 只是把視窗藏起來，裡面的 view 還在，`TimelineView` 會繼續重畫。
    func trackWindowVisibility(_ isVisible: Binding<Bool>) -> some View {
        background(WindowVisibilityReader(isVisible: isVisible))
    }
}

private struct WindowVisibilityReader: NSViewRepresentable {
    @Binding var isVisible: Bool

    func makeNSView(context: Context) -> ReaderView {
        let view = ReaderView()
        view.onChange = { isVisible = $0 }
        return view
    }

    func updateNSView(_ view: ReaderView, context: Context) {
        view.onChange = { isVisible = $0 }
    }

    final class ReaderView: NSView {
        var onChange: ((Bool) -> Void)?
        private var observer: NSObjectProtocol?
        private var lastReported: Bool?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            observer.map(NotificationCenter.default.removeObserver)
            observer = nil
            if let window {
                // 收起、關閉、縮到 Dock、被其他視窗完全蓋住時都會送出這個通知。
                observer = NotificationCenter.default.addObserver(
                    forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: .main
                ) { [weak self] _ in
                    self?.report()
                }
            }
            // 這裡可能正在 SwiftUI 更新畫面的途中，不能直接改 @State。
            DispatchQueue.main.async { [weak self] in self?.report() }
        }

        private func report() {
            let visible = window?.occlusionState.contains(.visible) ?? false
            guard visible != lastReported else { return }
            lastReported = visible
            onChange?(visible)
        }

        deinit {
            observer.map(NotificationCenter.default.removeObserver)
        }
    }
}
