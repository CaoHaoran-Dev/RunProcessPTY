//
//  TerminalView.swift
//  RunProcess PTY
//
//  交互式 PTY 终端视图：负责显示终端屏幕并把键盘输入转发给 PTY。
//

import SwiftUI
internal import AppKit

struct TerminalView: NSViewRepresentable {
    @ObservedObject var viewModel: CommandViewModel

    final class Coordinator {
        var didInitialFocus = false
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeNSView(context: Context) -> TerminalScrollView {
        let scrollView = TerminalScrollView()
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = false
        scrollView.hasHorizontalScroller = false
        scrollView.borderType = .noBorder
        scrollView.contentView.drawsBackground = false

        let view = TerminalTextView(frame: NSRect(origin: .zero, size: scrollView.contentSize))
        view.configure()
        scrollView.documentView = view
        return scrollView
    }

    func updateNSView(_ nsView: TerminalScrollView, context: Context) {
        guard let textView = nsView.documentView as? TerminalTextView else { return }
        textView.onKey = { [weak viewModel] data in
            viewModel?.sendTerminalInput(data)
        }
        textView.onResize = { [weak viewModel] cols, rows in
            // 布局阶段触发 resize，必须延后发布，避免在视图更新过程中修改 @Published。
            DispatchQueue.main.async {
                viewModel?.terminalResize(cols: cols, rows: rows)
            }
        }
        textView.onToggleInput = { [weak viewModel] in
            viewModel?.toggleTerminalInput()
        }
        textView.onAppearanceChange = { [weak viewModel] in
            DispatchQueue.main.async {
                viewModel?.refreshTerminalRendering()
            }
        }
        textView.setAttributed(viewModel.terminalAttributed)

        viewModel.terminalFocusHandler = { [weak textView] in
            textView?.focusInWindow()
        }
        if viewModel.isTerminalActive, !context.coordinator.didInitialFocus {
            context.coordinator.didInitialFocus = true
            DispatchQueue.main.async { [weak textView] in
                textView?.focusInWindow()
            }
        }
    }
}

final class TerminalScrollView: NSScrollView {
    override func layout() {
        super.layout()
        guard let textView = documentView as? TerminalTextView else { return }
        let target = contentView.bounds.size
        if textView.frame.size != target {
            textView.frame = NSRect(origin: .zero, size: target)
        }
    }
}

final class TerminalTextView: NSTextView {
    var onKey: ((Data) -> Void)?
    var onResize: ((Int, Int) -> Void)?
    var onToggleInput: (() -> Void)?
    var onAppearanceChange: (() -> Void)?

    private var lastCols = 0
    private var lastRows = 0
    private let terminalFont = NSFont.monospacedSystemFont(ofSize: 13, weight: .regular)

    func configure() {
        isEditable = false
        isSelectable = false
        isRichText = true
        drawsBackground = false
        backgroundColor = .clear
        textContainerInset = NSSize(width: 8, height: 8)
        textContainer?.lineFragmentPadding = 0
        textContainer?.widthTracksTextView = true
        textContainer?.containerSize = NSSize(
            width: 0,
            height: CGFloat.greatestFiniteMagnitude
        )
        isHorizontallyResizable = false
        isVerticallyResizable = false
        autoresizingMask = []
        font = terminalFont
    }

    override var acceptsFirstResponder: Bool { true }
    override var isOpaque: Bool { false }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        updateTerminalSize()
    }

    override func layout() {
        super.layout()
        updateTerminalSize()
    }

    func focusInWindow() {
        guard let window else { return }
        if window.firstResponder !== self {
            window.makeFirstResponder(self)
        }
    }

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(self)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        onAppearanceChange?()
        needsDisplay = true
    }

    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.modifierFlags.contains(.command),
           event.charactersIgnoringModifiers?.lowercased() == "i" {
            onToggleInput?()
            return true
        }
        return super.performKeyEquivalent(with: event)
    }

    override func keyDown(with event: NSEvent) {
        let modifiers = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if modifiers.contains(.command) {
            let key = event.charactersIgnoringModifiers?.lowercased() ?? ""
            if key == "v" {
                if let text = NSPasteboard.general.string(forType: .string), !text.isEmpty {
                    onKey?(Data(text.utf8))
                }
                return
            }
            if key == "c" {
                let pb = NSPasteboard.general
                pb.clearContents()
                pb.setString(string, forType: .string)
                return
            }
            super.keyDown(with: event)
            return
        }
        if let data = TerminalKeyEncoder.encode(event) {
            onKey?(data)
        } else {
            super.keyDown(with: event)
        }
    }

    func setAttributed(_ attributed: NSAttributedString) {
        guard let storage = textStorage else { return }
        if !storage.isEqual(to: attributed) {
            storage.setAttributedString(attributed)
            needsDisplay = true
        }
    }

    private func updateTerminalSize() {
        let inset = textContainerInset
        let width = max(1, bounds.width - inset.width * 2)
        let height = max(1, bounds.height - inset.height * 2)
        textContainer?.containerSize = NSSize(width: width, height: .greatestFiniteMagnitude)
        let charWidth = max(1, ("M" as NSString).size(withAttributes: [.font: terminalFont]).width)
        let lineHeight = max(1, ceil(terminalFont.ascender - terminalFont.descender + terminalFont.leading))
        let cols = max(20, Int(floor(width / charWidth)))
        let rows = max(5, Int(floor(height / lineHeight)))
        guard cols != lastCols || rows != lastRows else { return }
        lastCols = cols
        lastRows = rows
        onResize?(cols, rows)
    }
}

enum TerminalKeyEncoder {
    static func encode(_ event: NSEvent) -> Data? {
        let modifiers = event.modifierFlags.intersection(.deviceIndependentFlagsMask)

        if modifiers.contains(.control) {
            if let chars = event.charactersIgnoringModifiers?.lowercased(),
               chars.count == 1,
               let scalar = chars.unicodeScalars.first {
                let value = scalar.value
                if value >= 97 && value <= 122 { // a-z
                    return Data([UInt8(value - 96)])
                }
                switch chars {
                case "[": return Data([0x1B])
                case "\\": return Data([0x1C])
                case "]": return Data([0x1D])
                case "^": return Data([0x1E])
                case "_": return Data([0x1F])
                case "@": return Data([0x00])
                case " ": return Data([0x00])
                case "?": return Data([0x7F])
                default: break
                }
            }
        }

        switch event.keyCode {
        case 36, 76: // Return / Enter
            return Data([0x0D])
        case 48: // Tab
            return Data([0x09])
        case 51: // Delete (Backspace)
            return Data([0x7F])
        case 53: // Escape
            return Data([0x1B])
        case 117: // Forward Delete
            return Data("\u{1B}[3~".utf8)
        case 123: // Left
            return Data("\u{1B}[D".utf8)
        case 124: // Right
            return Data("\u{1B}[C".utf8)
        case 125: // Down
            return Data("\u{1B}[B".utf8)
        case 126: // Up
            return Data("\u{1B}[A".utf8)
        case 115: // Home
            return Data("\u{1B}[H".utf8)
        case 119: // End
            return Data("\u{1B}[F".utf8)
        case 116: // Page Up
            return Data("\u{1B}[5~".utf8)
        case 121: // Page Down
            return Data("\u{1B}[6~".utf8)
        default:
            break
        }

        if modifiers.contains(.option), let chars = event.characters, !chars.isEmpty {
            return Data(("\u{1B}" + chars).utf8)
        }
        if let chars = event.characters, !chars.isEmpty {
            return Data(chars.utf8)
        }
        return nil
    }
}
