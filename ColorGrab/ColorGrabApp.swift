//
//  ColorGrabApp.swift
//  ColorGrab
//

import SwiftUI

@main
struct ColorGrabApp: App {
    @State private var store = ColorStore()

    var body: some Scene {
        MenuBarExtra {
            PickerMenuView(store: store)
        } label: {
            Image(systemName: "eyedropper.halffull")
                .accessibilityLabel("ColorGrab")
        }
        .menuBarExtraStyle(.window)
    }
}
