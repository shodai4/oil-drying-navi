import Foundation

/// フォント（TrueType）の name / cmap テーブルを読む小さなヘルパー。
/// レトロUIのドット絵フォントが、狙った PostScript 名で・日本語込みで入っているかを自己テストで確かめる。

struct TrueTypeFont {
    let data: Data

    init?(data: Data) {
        guard data.count > 12, data[0] == 0x00, data[1] == 0x01 else { return nil }
        self.data = data
    }

    private func be16(_ offset: Int) -> Int {
        let high = Int(data[offset]) << 8
        return high | Int(data[offset + 1])
    }

    private func be32(_ offset: Int) -> Int {
        let b0 = Int(data[offset]) << 24
        let b1 = Int(data[offset + 1]) << 16
        let b2 = Int(data[offset + 2]) << 8
        let b3 = Int(data[offset + 3])
        return b0 | b1 | b2 | b3
    }

    private func table(_ tag: String) -> (offset: Int, length: Int)? {
        let numTables = be16(4)
        for index in 0..<numTables {
            let record = 12 + 16 * index
            guard record + 16 <= data.count else { return nil }
            let name = String(bytes: data[record..<(record + 4)], encoding: .ascii) ?? ""
            if name == tag {
                return (be32(record + 8), be32(record + 12))
            }
        }
        return nil
    }

    /// name テーブルから指定 ID の文字列（Windows/Unicode の英語名を優先）を取る。
    func name(id: Int) -> String? {
        guard let table = table("name"), table.offset + 6 <= data.count else { return nil }
        let count = be16(table.offset + 2)
        let storage = table.offset + be16(table.offset + 4)

        var best: String?
        for index in 0..<count {
            let record = table.offset + 6 + 12 * index
            guard record + 12 <= data.count else { break }
            let platform = be16(record)
            let language = be16(record + 4)
            let nameID = be16(record + 6)
            let length = be16(record + 8)
            let offset = be16(record + 10)
            guard nameID == id else { continue }

            let start = storage + offset
            guard start + length <= data.count else { continue }
            let raw = data[start..<(start + length)]

            let text: String?
            if platform == 3 || platform == 0 {
                text = String(data: raw, encoding: .utf16BigEndian)
            } else {
                text = String(data: raw, encoding: .isoLatin1)
            }
            guard let value = text, !value.isEmpty else { continue }
            if platform == 3 && language == 0x0409 { return value }
            if best == nil { best = value }
        }
        return best
    }

    /// cmap（format 4 / 12）にその文字が入っているか。
    func hasGlyph(_ scalar: Unicode.Scalar) -> Bool {
        guard let cmap = table("cmap"), cmap.offset + 4 <= data.count else { return false }
        let count = be16(cmap.offset + 2)
        let codepoint = Int(scalar.value)

        for index in 0..<count {
            let record = cmap.offset + 4 + 8 * index
            guard record + 8 <= data.count else { break }
            let subtable = cmap.offset + be32(record + 4)
            guard subtable + 4 <= data.count else { continue }
            let format = be16(subtable)

            if format == 4, codepoint <= 0xFFFF {
                let segCount = be16(subtable + 6) / 2
                let endTable = subtable + 14
                let startTable = endTable + segCount * 2 + 2
                for segment in 0..<segCount {
                    let end = be16(endTable + segment * 2)
                    let start = be16(startTable + segment * 2)
                    if codepoint >= start && codepoint <= end { return true }
                }
            } else if format == 12 {
                let groups = be32(subtable + 12)
                let groupTable = subtable + 16
                for group in 0..<groups {
                    let base = groupTable + group * 12
                    guard base + 12 <= data.count else { break }
                    let start = be32(base)
                    let end = be32(base + 4)
                    if codepoint >= start && codepoint <= end { return true }
                }
            }
        }
        return false
    }
}
