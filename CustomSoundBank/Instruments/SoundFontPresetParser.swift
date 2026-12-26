import Foundation

struct SoundFontPreset: Identifiable, Codable, Equatable, Hashable, Sendable {
    var name: String
    var program: UInt8
    var bank: UInt16

    var id: String { "\(bank)-\(program)-\(name)" }

    var displayName: String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return "Bank \(bank) Program \(program)"
        }
        return trimmed
    }
}

/// Reads preset names from a SoundFont `pdta` / `phdr` chunk.
enum SoundFontPresetParser {
    static func presets(at url: URL) throws -> [SoundFontPreset] {
        try SoundFontFile.validate(at: url)
        let data = try Data(contentsOf: url, options: [.mappedIfSafe])
        return presets(in: data)
    }

    static func presets(in data: Data) -> [SoundFontPreset] {
        guard data.count >= 12,
              data.prefix(4) == Data("RIFF".utf8),
              data.subdata(in: 8..<12) == Data("sfbk".utf8) else {
            return []
        }

        guard let pdta = firstList(in: data, form: "pdta", start: 12, end: data.count) else {
            return []
        }
        guard let phdr = firstChunk(in: data, id: "phdr", start: pdta.start, end: pdta.end) else {
            return []
        }

        let recordSize = 38
        guard phdr.count >= recordSize else { return [] }

        var presets: [SoundFontPreset] = []
        var offset = phdr.start
        while offset + recordSize <= phdr.end {
            let nameData = data.subdata(in: offset..<(offset + 20))
            let name = String(bytes: nameData.prefix { $0 != 0 }, encoding: .ascii)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let program = UInt8(readUInt16(data, offset: offset + 20) & 0x7F)
            let bank = readUInt16(data, offset: offset + 22)
            offset += recordSize

            if name.uppercased() == "EOP" {
                break
            }
            presets.append(SoundFontPreset(name: name, program: program, bank: bank))
        }
        return presets
    }

    private static func firstList(in data: Data, form: String, start: Int, end: Int) -> (start: Int, end: Int)? {
        var offset = start
        while let chunk = nextChunk(in: data, offset: offset, limit: end) {
            if chunk.id == "LIST", chunk.dataStart + 4 <= chunk.dataEnd {
                let listForm = String(bytes: data.subdata(in: chunk.dataStart..<(chunk.dataStart + 4)), encoding: .ascii)
                if listForm == form {
                    return (chunk.dataStart + 4, chunk.dataEnd)
                }
            }
            offset = chunk.nextOffset
        }
        return nil
    }

    private static func firstChunk(in data: Data, id: String, start: Int, end: Int) -> (start: Int, end: Int, count: Int)? {
        var offset = start
        while let chunk = nextChunk(in: data, offset: offset, limit: end) {
            if chunk.id == id {
                return (chunk.dataStart, chunk.dataEnd, chunk.dataEnd - chunk.dataStart)
            }
            offset = chunk.nextOffset
        }
        return nil
    }

    private struct Chunk {
        let id: String
        let dataStart: Int
        let dataEnd: Int
        let nextOffset: Int
    }

    private static func nextChunk(in data: Data, offset: Int, limit: Int) -> Chunk? {
        guard offset + 8 <= limit, offset + 8 <= data.count else { return nil }
        let id = String(bytes: data.subdata(in: offset..<(offset + 4)), encoding: .ascii) ?? ""
        let size = Int(readUInt32(data, offset: offset + 4))
        let dataStart = offset + 8
        let dataEnd = dataStart + size
        guard size >= 0, dataEnd <= data.count, dataEnd <= limit else { return nil }
        let padded = size + (size % 2)
        let nextOffset = dataStart + padded
        guard nextOffset <= data.count else { return nil }
        return Chunk(id: id, dataStart: dataStart, dataEnd: dataEnd, nextOffset: nextOffset)
    }

    private static func readUInt16(_ data: Data, offset: Int) -> UInt16 {
        UInt16(data[offset]) | (UInt16(data[offset + 1]) << 8)
    }

    private static func readUInt32(_ data: Data, offset: Int) -> UInt32 {
        UInt32(data[offset])
            | (UInt32(data[offset + 1]) << 8)
            | (UInt32(data[offset + 2]) << 16)
            | (UInt32(data[offset + 3]) << 24)
    }
}
