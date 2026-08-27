//
//  PickerMenuView.swift
//  ColorGrab
//

import SwiftUI

/// The panel shown when the menu bar icon is clicked.
struct PickerMenuView: View {
    var store: ColorStore

    @State private var eyedropper = Eyedropper()
    @State private var hostWindow: NSWindow?
    @State private var copiedHex: String?
    @State private var copiedResetTask: Task<Void, Never>?

    var body: some View {
        VStack(spacing: 0) {
            Button(action: pickColor) {
                Label("Pick a Color", systemImage: "eyedropper")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(12)

            Divider()

            if store.colors.isEmpty {
                emptyState
            } else {
                recentList
            }

            Divider()

            HStack {
                Button("Clear History") { store.clear() }
                    .disabled(store.colors.isEmpty)
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }
            }
            .buttonStyle(.borderless)
            .controlSize(.small)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .frame(width: 260)
        .background(WindowAccessor(window: $hostWindow))
    }

    private var recentList: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("Recent")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
                .padding(.top, 8)
                .padding(.bottom, 4)

            ForEach(store.colors) { color in
                ColorRow(color: color, isCopied: copiedHex == color.hex) {
                    copy(color)
                }
                .contextMenu {
                    Button("Copy \(color.hex)") { copy(color) }
                    Divider()
                    Button("Remove", role: .destructive) { store.remove(color) }
                }
            }
        }
        .padding(.horizontal, 6)
        .padding(.bottom, 6)
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "eyedropper")
                .font(.title2)
                .foregroundStyle(.tertiary)
            Text("No colors yet")
                .font(.callout)
                .foregroundStyle(.secondary)
            Text("Pick a color to start your list.")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    private func pickColor() {
        // Hide the panel so the loupe isn't obscured and clicks aren't swallowed.
        hostWindow?.close()
        eyedropper.pick { color in
            guard let color, let picked = store.add(color) else { return }
            Clipboard.copy(picked.hex)
        }
    }

    private func copy(_ color: PickedColor) {
        Clipboard.copy(color.hex)
        copiedHex = color.hex
        copiedResetTask?.cancel()
        copiedResetTask = Task {
            try? await Task.sleep(for: .seconds(1.2))
            guard !Task.isCancelled else { return }
            copiedHex = nil
        }
    }
}

/// One swatch + hex row. Click copies the hex to the clipboard.
private struct ColorRow: View {
    let color: PickedColor
    let isCopied: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(color.color)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(.primary.opacity(0.15))
                    )
                    .frame(width: 22, height: 22)

                Text(color.hex)
                    .font(.body.monospaced())

                Spacer()

                if isCopied {
                    Label("Copied", systemImage: "checkmark")
                        .font(.caption)
                        .foregroundStyle(.green)
                        .transition(.opacity)
                } else if isHovered {
                    Image(systemName: "doc.on.doc")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .contentShape(Rectangle())
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isHovered ? Color.primary.opacity(0.08) : .clear)
            )
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(.easeInOut(duration: 0.15), value: isCopied)
        .accessibilityLabel("\(color.hex), copy to clipboard")
    }
}

#Preview {
    let store = ColorStore(defaults: UserDefaults(suiteName: "preview")!)
    store.add(NSColor(hex: "#FF6B35")!)
    store.add(NSColor(hex: "#1B998B")!)
    store.add(NSColor(hex: "#2E294E")!)
    return PickerMenuView(store: store)
}
