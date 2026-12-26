import Foundation

/// Locates bundled `.sf2` banks and rejects files CoreAudio cannot parse.
enum SoundFontFile {
    static func url(named name: String) throws -> URL {
        guard let url = Bundle.main.url(
            forResource: name,
            withExtension: "sf2",
            subdirectory: "SoundBanks"
        ) ?? Bundle.main.url(forResource: name, withExtension: "sf2") else {
            throw NSError(domain: "SoundFontFile", code: 1, userInfo: [
                NSLocalizedDescriptionKey: "Missing bundled sound bank \(name).sf2."
            ])
        }
        try validate(at: url)
        return url
    }

    static func importedURL(named fileName: String) throws -> URL {
        let url = UserSoundLibrary.importedDirectory.appendingPathComponent(fileName)
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw NSError(domain: "SoundFontFile", code: 3, userInfo: [
                NSLocalizedDescriptionKey: "Missing imported sound bank \(fileName)."
            ])
        }
        try validate(at: url)
        return url
    }

    /// Maps a SoundFont bank number onto the MSB/LSB values `AVAudioUnitSampler` expects.
    static func samplerBankBytes(for bank: UInt16) -> (msb: UInt8, lsb: UInt8) {
        if bank == 0 {
            return (0x79, 0x00)
        }
        if bank == 128 {
            return (0x78, 0x00)
        }
        return (UInt8(min(bank, 127)), 0x00)
    }

    /// `AVAudioUnitSampler.loadSoundBankInstrument` does not throw on a non-SF2
    /// payload — CoreAudio's DLS loader hits EXC_BREAKPOINT in `DlsCollection`.
    /// Git LFS pointers and truncated files fail here instead of taking down launch.
    static func validate(at url: URL) throws {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        let header = try handle.read(upToCount: 12) ?? Data()
        let isSoundFont = header.count >= 12
            && header.prefix(4) == Data("RIFF".utf8)
            && header.subdata(in: 8..<12) == Data("sfbk".utf8)
        guard isSoundFont else {
            throw NSError(domain: "SoundFontFile", code: 2, userInfo: [
                NSLocalizedDescriptionKey: "\(url.lastPathComponent) is not a SoundFont (expected RIFF/sfbk). If the file is a Git LFS pointer, run git lfs pull before building."
            ])
        }
    }
}