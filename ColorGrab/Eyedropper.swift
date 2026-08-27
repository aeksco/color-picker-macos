//
//  Eyedropper.swift
//  ColorGrab
//

import AppKit

/// Wraps the system color sampler (the screen loupe) and keeps it alive while it's on screen.
@MainActor
final class Eyedropper {
    private var sampler: NSColorSampler?

    /// Shows the loupe. `completion` receives nil if the user cancels (Esc).
    func pick(completion: @escaping @MainActor (NSColor?) -> Void) {
        let sampler = NSColorSampler()
        self.sampler = sampler
        sampler.show { [weak self] color in
            MainActor.assumeIsolated {
                self?.sampler = nil
                completion(color)
            }
        }
    }
}
