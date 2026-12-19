//
//  TerminalEmulator.swift
//  RunProcess PTY
//
//  一个只覆盖常见 VT100/xterm 子集的终端屏幕模型，
//  足以渲染 nano、vim 等全屏 TUI 程序的输出。
//

import Foundation
internal import AppKit

struct TerminalStyle: Equatable {
    var fg: NSColor?
    var bg: NSColor?
    var bold = false
    var dim = false
    var italic = false
    var underline = false
    var reverse = false

    static func == (lhs: TerminalStyle, rhs: TerminalStyle) -> Bool {
        lhs.bold == rhs.bold
            && lhs.dim == rhs.dim
            && lhs.italic == rhs.italic
            && lhs.underline == rhs.underline
            && lhs.reverse == rhs.reverse
            && colorEqual(lhs.fg, rhs.fg)
            && colorEqual(lhs.bg, rhs.bg)
    }

    private static func colorEqual(_ a: NSColor?, _ b: NSColor?) -> Bool {
        switch (a, b) {
        case (nil, nil): return true
        case let (x?, y?): return x.isEqual(y)
        default: return false
        }
    }
}

struct TerminalCell {
    var ch: Character = " "
    var style = TerminalStyle()
}

final class TerminalEmulator {
    private(set) var cols: Int
    private(set) var rows: Int

    private var grid: [[TerminalCell]]
    private var cursorRow = 0
    private var cursorCol = 0
    private var savedCursorRow = 0
    private var savedCursorCol = 0
    private var scrollTop = 0
    private var scrollBottom: Int
    private var style = TerminalStyle()
    private var cursorVisible = true
    private var autoWrap = true
    private var wrapPending = false

    // Alternate screen (nano / vim / less)
    private var altActive = false
    private var mainGrid: [[TerminalCell]]?
    private var mainCursorRow = 0
    private var mainCursorCol = 0
    private var mainScrollTop = 0
    private var mainScrollBottom = 0

    private enum ParseState {
        case ground
        case escape
        case csi
        case osc
        case oscEscape
        case charset
    }
    private var parseState: ParseState = .ground
    private var csiBuffer = ""
    private var utf8Buffer: [UInt8] = []
    private var utf8Expected = 0

    private let defaultFG = NSColor(calibratedWhite: 0.92, alpha: 1)
    private let defaultBG = NSColor(calibratedWhite: 0.08, alpha: 1)

    init(cols: Int = 80, rows: Int = 24) {
        self.cols = max(1, cols)
        self.rows = max(1, rows)
        self.scrollBottom = self.rows - 1
        self.grid = Self.blankGrid(cols: self.cols, rows: self.rows)
    }

    deinit {}

    private static func blankGrid(cols: Int, rows: Int) -> [[TerminalCell]] {
        Array(repeating: Array(repeating: TerminalCell(), count: cols), count: rows)
    }

    // MARK: - 生命周期

    func reset(cols: Int? = nil, rows: Int? = nil) {
        let newCols = max(1, cols ?? self.cols)
        let newRows = max(1, rows ?? self.rows)
        self.cols = newCols
        self.rows = newRows
        grid = Self.blankGrid(cols: newCols, rows: newRows)
        cursorRow = 0
        cursorCol = 0
        savedCursorRow = 0
        savedCursorCol = 0
        scrollTop = 0
        scrollBottom = newRows - 1
        style = TerminalStyle()
        cursorVisible = true
        autoWrap = true
        wrapPending = false
        altActive = false
        mainGrid = nil
        parseState = .ground
        csiBuffer = ""
        utf8Buffer = []
        utf8Expected = 0
    }

    func resize(cols newCols: Int, rows newRows: Int) {
        let newCols = max(1, newCols)
        let newRows = max(1, newRows)
        guard newCols != cols || newRows != rows else { return }

        grid = Self.resized(grid, oldCols: cols, oldRows: rows, newCols: newCols, newRows: newRows)
        if let saved = mainGrid {
            mainGrid = Self.resized(saved, oldCols: cols, oldRows: rows, newCols: newCols, newRows: newRows)
        }
        cols = newCols
        rows = newRows
        scrollTop = 0
        scrollBottom = newRows - 1
        cursorRow = min(cursorRow, newRows - 1)
        cursorCol = min(cursorCol, newCols - 1)
        wrapPending = false
    }

    private static func resized(_ old: [[TerminalCell]],
                                oldCols: Int,
                                oldRows: Int,
                                newCols: Int,
                                newRows: Int) -> [[TerminalCell]] {
        var new = blankGrid(cols: newCols, rows: newRows)
        let copyRows = min(oldRows, newRows)
        let copyCols = min(oldCols, newCols)
        for r in 0..<copyRows {
            for c in 0..<copyCols {
                new[r][c] = old[r][c]
            }
        }
        return new
    }

    // MARK: - Feed

    func feed(_ data: Data) {
        for byte in data {
            process(byte)
        }
    }

    private func process(_ byte: UInt8) {
        switch parseState {
        case .ground:
            ground(byte)
        case .escape:
            escape(byte)
        case .csi:
            if byte >= 0x40 && byte <= 0x7E {
                let finalChar = Character(UnicodeScalar(byte))
                let buffer = csiBuffer
                csiBuffer = ""
                parseState = .ground
                handleCSI(final: finalChar, parameters: buffer)
            } else {
                csiBuffer.append(Character(UnicodeScalar(byte)))
            }
        case .osc:
            if byte == 0x07 {
                parseState = .ground
            } else if byte == 0x1B {
                parseState = .oscEscape
            }
        case .oscEscape:
            if byte == 0x5C {
                parseState = .ground
            } else if byte != 0x1B {
                parseState = .osc
            }
        case .charset:
            parseState = .ground
        }
    }

    private func ground(_ byte: UInt8) {
        if byte == 0x1B {
            utf8Buffer = []
            utf8Expected = 0
            parseState = .escape
            return
        }

        if byte >= 0x80 {
            handleUTF8(byte)
            return
        }

        switch byte {
        case 0x0A: // LF
            wrapPending = false
            lineFeed()
        case 0x0D: // CR
            wrapPending = false
            cursorCol = 0
        case 0x08: // BS
            wrapPending = false
            if cursorCol > 0 { cursorCol -= 1 }
        case 0x09: // TAB
            wrapPending = false
            let next = min(cols - 1, (cursorCol / 8 + 1) * 8)
            cursorCol = next
        case 0x07, 0x00, 0x0E, 0x0F, 0x7F:
            break
        default:
            if byte >= 0x20 {
                put(Character(UnicodeScalar(byte)))
            }
        }
    }

    private func handleUTF8(_ byte: UInt8) {
        if utf8Buffer.isEmpty {
            switch byte {
            case 0xC2...0xDF: utf8Expected = 2
            case 0xE0...0xEF: utf8Expected = 3
            case 0xF0...0xF4: utf8Expected = 4
            default:
                put(Character(UnicodeScalar(0xFFFD)!))
                return
            }
            utf8Buffer = [byte]
        } else {
            guard byte >= 0x80 && byte <= 0xBF else {
                utf8Buffer = []
                utf8Expected = 0
                put(Character(UnicodeScalar(0xFFFD)!))
                return
            }
            utf8Buffer.append(byte)
        }

        if utf8Buffer.count == utf8Expected {
            if let str = String(bytes: utf8Buffer, encoding: .utf8), let ch = str.first {
                put(ch)
            } else {
                put(Character(UnicodeScalar(0xFFFD)!))
            }
            utf8Buffer = []
            utf8Expected = 0
        }
    }

    // MARK: - Escape / CSI

    private func escape(_ byte: UInt8) {
        parseState = .ground
        switch byte {
        case 0x5B: // [
            csiBuffer = ""
            parseState = .csi
        case 0x5D: // ]
            parseState = .osc
        case 0x28, 0x29, 0x2A, 0x2B: // ( ) * +
            parseState = .charset
        case 0x37: // 7
            saveCursor()
        case 0x38: // 8
            restoreCursor()
        case 0x4D: // M reverse index
            reverseIndex()
        case 0x44: // D index
            lineFeed()
        case 0x45: // E next line
            cursorCol = 0
            lineFeed()
        case 0x63: // c reset
            reset(cols: cols, rows: rows)
        default:
            break
        }
    }

    private func handleCSI(final: Character, parameters buffer: String) {
        wrapPending = false
        var privateMode = false
        var body = buffer
        if let first = body.first, first == "?" || first == ">" || first == "=" {
            privateMode = first == "?"
            body.removeFirst()
        }
        let values: [Int] = body
            .split(separator: ";", omittingEmptySubsequences: false)
            .map { part in
                Int(part.trimmingCharacters(in: CharacterSet(charactersIn: ":"))) ?? 0
            }
        let p0 = values.first ?? 0
        let p1 = values.count > 1 ? values[1] : 0

        switch final {
        case "A": moveRow(-max(1, p0))
        case "B": moveRow(max(1, p0))
        case "C": moveCol(max(1, p0))
        case "D": moveCol(-max(1, p0))
        case "E":
            moveRow(max(1, p0))
            cursorCol = 0
        case "F":
            moveRow(-max(1, p0))
            cursorCol = 0
        case "G":
            cursorCol = clamp(max(1, p0) - 1, 0, cols - 1)
        case "d":
            cursorRow = clamp(max(1, p0) - 1, 0, rows - 1)
        case "H", "f":
            cursorRow = clamp(max(1, p0) - 1, 0, rows - 1)
            cursorCol = clamp(max(1, p1) - 1, 0, cols - 1)
        case "J":
            eraseDisplay(p0)
        case "K":
            eraseLine(p0)
        case "L":
            insertLines(max(1, p0))
        case "M":
            deleteLines(max(1, p0))
        case "P":
            deleteChars(max(1, p0))
        case "@":
            insertChars(max(1, p0))
        case "S":
            scrollUp(max(1, p0))
        case "T":
            scrollDown(max(1, p0))
        case "X":
            eraseChars(max(1, p0))
        case "m":
            applySGR(values)
        case "s":
            saveCursor()
        case "u":
            restoreCursor()
        case "r":
            let top = max(1, values.first ?? 1) - 1
            let bottom = max(1, values.count > 1 ? values[1] : rows) - 1
            if top < bottom && bottom < rows {
                scrollTop = top
                scrollBottom = bottom
                cursorRow = top
                cursorCol = 0
            }
        case "h", "l":
            setModes(values, privateMode: privateMode, enable: final == "h")
        default:
            break
        }
    }

    private func setModes(_ values: [Int], privateMode: Bool, enable: Bool) {
        guard privateMode else { return }
        for value in values {
            switch value {
            case 7:
                autoWrap = enable
            case 25:
                cursorVisible = enable
            case 47, 1047, 1049:
                if enable {
                    enterAlternateScreen()
                } else {
                    leaveAlternateScreen()
                }
            default:
                break
            }
        }
    }

    private func enterAlternateScreen() {
        guard !altActive else { return }
        altActive = true
        mainGrid = grid
        mainCursorRow = cursorRow
        mainCursorCol = cursorCol
        mainScrollTop = scrollTop
        mainScrollBottom = scrollBottom
        grid = Self.blankGrid(cols: cols, rows: rows)
        cursorRow = 0
        cursorCol = 0
        scrollTop = 0
        scrollBottom = rows - 1
        style = TerminalStyle()
    }

    private func leaveAlternateScreen() {
        guard altActive else { return }
        altActive = false
        if let mainGrid {
            grid = mainGrid
            cursorRow = clamp(mainCursorRow, 0, rows - 1)
            cursorCol = clamp(mainCursorCol, 0, cols - 1)
            scrollTop = mainScrollTop
            scrollBottom = mainScrollBottom
        }
        mainGrid = nil
        style = TerminalStyle()
    }

    // MARK: - 光标 / 打印

    private func put(_ ch: Character) {
        if wrapPending {
            wrapPending = false
            cursorCol = 0
            lineFeed()
        }
        guard cursorRow >= 0, cursorRow < rows, cursorCol >= 0, cursorCol < cols else { return }
        grid[cursorRow][cursorCol] = TerminalCell(ch: ch, style: style)
        if cursorCol + 1 >= cols {
            if autoWrap { wrapPending = true }
        } else {
            cursorCol += 1
        }
    }

    private func lineFeed() {
        if cursorRow == scrollBottom {
            scrollUp(1)
        } else if cursorRow < rows - 1 {
            cursorRow += 1
        }
    }

    private func reverseIndex() {
        if cursorRow == scrollTop {
            scrollDown(1)
        } else if cursorRow > 0 {
            cursorRow -= 1
        }
    }

    private func moveRow(_ delta: Int) {
        cursorRow = clamp(cursorRow + delta, 0, rows - 1)
    }

    private func moveCol(_ delta: Int) {
        cursorCol = clamp(cursorCol + delta, 0, cols - 1)
    }

    private func eraseDisplay(_ mode: Int) {
        switch mode {
        case 0:
            eraseLine(0)
            if cursorRow + 1 < rows {
                for r in (cursorRow + 1)..<rows {
                    grid[r] = Array(repeating: TerminalCell(), count: cols)
                }
            }
        case 1:
            eraseLine(1)
            if cursorRow > 0 {
                for r in 0..<cursorRow {
                    grid[r] = Array(repeating: TerminalCell(), count: cols)
                }
            }
        default:
            grid = Self.blankGrid(cols: cols, rows: rows)
        }
    }

    private func eraseLine(_ mode: Int) {
        guard cursorRow >= 0, cursorRow < rows else { return }
        switch mode {
        case 0:
            if cursorCol < cols {
                for c in cursorCol..<cols { grid[cursorRow][c] = TerminalCell() }
            }
        case 1:
            if cursorCol >= 0 {
                for c in 0...cursorCol where c < cols { grid[cursorRow][c] = TerminalCell() }
            }
        default:
            for c in 0..<cols { grid[cursorRow][c] = TerminalCell() }
        }
    }

    private func eraseChars(_ count: Int) {
        guard cursorRow >= 0, cursorRow < rows else { return }
        let end = min(cols, cursorCol + max(1, count))
        for c in cursorCol..<end { grid[cursorRow][c] = TerminalCell() }
    }

    private func insertChars(_ count: Int) {
        guard cursorRow >= 0, cursorRow < rows else { return }
        let n = max(1, count)
        for _ in 0..<n {
            grid[cursorRow].insert(TerminalCell(), at: cursorCol)
            grid[cursorRow].removeLast()
        }
    }

    private func deleteChars(_ count: Int) {
        guard cursorRow >= 0, cursorRow < rows else { return }
        let n = max(1, count)
        for _ in 0..<n where cursorCol < grid[cursorRow].count {
            grid[cursorRow].remove(at: cursorCol)
            grid[cursorRow].append(TerminalCell())
        }
    }

    private func insertLines(_ count: Int) {
        guard cursorRow >= scrollTop, cursorRow <= scrollBottom else { return }
        let n = min(max(1, count), scrollBottom - cursorRow + 1)
        let blank = Array(repeating: TerminalCell(), count: cols)
        for _ in 0..<n {
            grid.insert(blank, at: cursorRow)
            grid.remove(at: scrollBottom + 1)
        }
    }

    private func deleteLines(_ count: Int) {
        guard cursorRow >= scrollTop, cursorRow <= scrollBottom else { return }
        let n = min(max(1, count), scrollBottom - cursorRow + 1)
        let blank = Array(repeating: TerminalCell(), count: cols)
        for _ in 0..<n {
            grid.remove(at: cursorRow)
            grid.insert(blank, at: scrollBottom)
        }
    }

    private func scrollUp(_ count: Int) {
        guard scrollTop < scrollBottom else { return }
        let n = min(max(1, count), scrollBottom - scrollTop + 1)
        let blank = Array(repeating: TerminalCell(), count: cols)
        for _ in 0..<n {
            grid.remove(at: scrollTop)
            grid.insert(blank, at: scrollBottom)
        }
    }

    private func scrollDown(_ count: Int) {
        guard scrollTop < scrollBottom else { return }
        let n = min(max(1, count), scrollBottom - scrollTop + 1)
        let blank = Array(repeating: TerminalCell(), count: cols)
        for _ in 0..<n {
            grid.remove(at: scrollBottom)
            grid.insert(blank, at: scrollTop)
        }
    }

    private func saveCursor() {
        savedCursorRow = cursorRow
        savedCursorCol = cursorCol
    }

    private func restoreCursor() {
        cursorRow = clamp(savedCursorRow, 0, rows - 1)
        cursorCol = clamp(savedCursorCol, 0, cols - 1)
        wrapPending = false
    }

    // MARK: - SGR

    private func applySGR(_ values: [Int]) {
        let params = values.isEmpty ? [0] : values
        var i = 0
        while i < params.count {
            let code = params[i]
            switch code {
            case 0:
                style = TerminalStyle()
            case 1:
                style.bold = true
            case 2:
                style.dim = true
            case 3:
                style.italic = true
            case 4:
                style.underline = true
            case 7:
                style.reverse = true
            case 22:
                style.bold = false
                style.dim = false
            case 23:
                style.italic = false
            case 24:
                style.underline = false
            case 27:
                style.reverse = false
            case 30...37:
                style.fg = Self.ansiColor(code - 30)
            case 39:
                style.fg = nil
            case 40...47:
                style.bg = Self.ansiColor(code - 40)
            case 49:
                style.bg = nil
            case 90...97:
                style.fg = Self.ansiColor(code - 90 + 8)
            case 100...107:
                style.bg = Self.ansiColor(code - 100 + 8)
            case 38, 48:
                guard i + 1 < params.count else {
                    i = params.count
                    continue
                }
                let mode = params[i + 1]
                if mode == 5, i + 2 < params.count {
                    let color = Self.color256(params[i + 2])
                    if code == 38 { style.fg = color } else { style.bg = color }
                    i += 2
                } else if mode == 2, i + 4 < params.count {
                    let r = CGFloat(clamp(params[i + 2], 0, 255)) / 255
                    let g = CGFloat(clamp(params[i + 3], 0, 255)) / 255
                    let b = CGFloat(clamp(params[i + 4], 0, 255)) / 255
                    let color = NSColor(calibratedRed: r, green: g, blue: b, alpha: 1)
                    if code == 38 { style.fg = color } else { style.bg = color }
                    i += 4
                } else {
                    i += 1
                }
            default:
                break
            }
            i += 1
        }
    }

    private static func ansiColor(_ index: Int) -> NSColor {
        switch index {
        case 0: return NSColor(calibratedRed: 0.12, green: 0.12, blue: 0.12, alpha: 1)
        case 1: return NSColor(calibratedRed: 0.80, green: 0.22, blue: 0.22, alpha: 1)
        case 2: return NSColor(calibratedRed: 0.30, green: 0.72, blue: 0.30, alpha: 1)
        case 3: return NSColor(calibratedRed: 0.85, green: 0.68, blue: 0.25, alpha: 1)
        case 4: return NSColor(calibratedRed: 0.30, green: 0.50, blue: 0.85, alpha: 1)
        case 5: return NSColor(calibratedRed: 0.72, green: 0.32, blue: 0.72, alpha: 1)
        case 6: return NSColor(calibratedRed: 0.30, green: 0.75, blue: 0.78, alpha: 1)
        case 7: return NSColor(calibratedWhite: 0.82, alpha: 1)
        case 8: return NSColor(calibratedWhite: 0.45, alpha: 1)
        case 9: return NSColor(calibratedRed: 0.95, green: 0.35, blue: 0.35, alpha: 1)
        case 10: return NSColor(calibratedRed: 0.45, green: 0.85, blue: 0.45, alpha: 1)
        case 11: return NSColor(calibratedRed: 0.95, green: 0.82, blue: 0.40, alpha: 1)
        case 12: return NSColor(calibratedRed: 0.45, green: 0.65, blue: 0.98, alpha: 1)
        case 13: return NSColor(calibratedRed: 0.85, green: 0.45, blue: 0.85, alpha: 1)
        case 14: return NSColor(calibratedRed: 0.45, green: 0.88, blue: 0.90, alpha: 1)
        default: return NSColor(calibratedWhite: 0.95, alpha: 1)
        }
    }

    private static func color256(_ index: Int) -> NSColor {
        if index < 16 { return ansiColor(index) }
        if index >= 232 {
            let level = CGFloat(8 + (index - 232) * 10) / 255
            return NSColor(calibratedRed: level, green: level, blue: level, alpha: 1)
        }
        let cubeIndex = max(0, min(215, index - 16))
        let levels: [CGFloat] = [0, 95, 135, 175, 215, 255]
        let r = levels[cubeIndex / 36] / 255
        let g = levels[(cubeIndex / 6) % 6] / 255
        let b = levels[cubeIndex % 6] / 255
        return NSColor(calibratedRed: r, green: g, blue: b, alpha: 1)
    }

    // MARK: - Render

    func render() -> NSAttributedString {
        let result = NSMutableAttributedString()
        for r in 0..<rows {
            var runText = ""
            var runStyle: TerminalStyle?
            func flush() {
                guard !runText.isEmpty, let runStyle else { return }
                result.append(NSAttributedString(
                    string: runText,
                    attributes: attributes(for: runStyle)
                ))
                runText = ""
            }
            for c in 0..<cols {
                var cell = grid[r][c]
                if cursorVisible && r == cursorRow && c == cursorCol {
                    cell.style.reverse.toggle()
                }
                if runStyle == nil || runStyle! != cell.style {
                    flush()
                    runStyle = cell.style
                }
                runText.append(cell.ch == " " ? " " : cell.ch)
            }
            flush()
            if r < rows - 1 {
                result.append(NSAttributedString(
                    string: "\n",
                    attributes: attributes(for: TerminalStyle())
                ))
            }
        }
        return result
    }

    private func attributes(for style: TerminalStyle) -> [NSAttributedString.Key: Any] {
        let size: CGFloat = 13
        let weight: NSFont.Weight = style.bold ? .bold : .regular
        var font = NSFont.monospacedSystemFont(ofSize: size, weight: weight)
        if style.italic {
            let descriptor = font.fontDescriptor.withSymbolicTraits(.italic)
            font = NSFont(descriptor: descriptor, size: size) ?? font
        }

        var fg = style.fg ?? defaultFG
        var bg = style.bg
        if style.reverse {
            let newBg = fg
            let newFg = bg ?? defaultBG
            fg = newFg
            bg = newBg
        }
        if style.dim {
            fg = fg.withAlphaComponent(0.65)
        }

        var attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: fg
        ]
        if let bg {
            attrs[.backgroundColor] = bg
        }
        if style.underline {
            attrs[.underlineStyle] = NSUnderlineStyle.single.rawValue
        }
        return attrs
    }

    private func clamp(_ value: Int, _ lower: Int, _ upper: Int) -> Int {
        min(max(value, lower), upper)
    }
}
