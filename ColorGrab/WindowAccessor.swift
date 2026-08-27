//
//  WindowAccessor.swift
//  ColorGrab
//

import AppKit
import SwiftUI

/// Exposes the NSWindow hosting a SwiftUI view, so the menu bar panel can be dismissed
/// before the eyedropper loupe appears.
struct WindowAccessor: NSViewRepresentable {
    @Binding var window: NSWindow?

    func makeNSView(context: Context) -> WindowObservingView {
        let view = WindowObservingView()
        view.onWindowChange = { newWindow in
            DispatchQueue.main.async { window = newWindow }
        }
        return view
    }

    func updateNSView(_ nsView: WindowObservingView, context: Context) {}
}

final class WindowObservingView: NSView {
    var onWindowChange: ((NSWindow?) -> Void)?

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        onWindowChange?(window)
    }
}
