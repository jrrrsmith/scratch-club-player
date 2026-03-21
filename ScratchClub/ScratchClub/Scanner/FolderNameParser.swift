import Foundation

struct ParsedVolume {
    let season: Int
    let volume: Int
}

enum FolderNameParser {

    static func parseVolume(from folderName: String) -> ParsedVolume? {
        let upper = folderName.uppercased()

        // Season detection — check S3 before S2 to avoid false matches
        let season: Int
        if upper.contains("S3") {
            season = 3
        } else if upper.contains("S2") || upper.contains("S-2") {
            season = 2
        } else {
            season = 1
        }

        // Volume number extraction — try patterns in priority order
        // 1. "VOL 11", "VOL. 11", "VOLUME 11"
        // 2. "- V8 -", "- V6 -", " V1" (end of string)
        let patterns = [
            #"VOL(?:UME)?\.?\s*(\d+)"#,
            #"[-\s]V(\d+)(?:[-\s]|$)"#,
        ]

        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) else { continue }
            let nsRange = NSRange(upper.startIndex..., in: upper)
            if let match = regex.firstMatch(in: upper, range: nsRange),
               let numRange = Range(match.range(at: 1), in: upper),
               let number = Int(upper[numRange]) {
                return ParsedVolume(season: season, volume: number)
            }
        }

        return nil
    }

    // Returns the album type for a subfolder name, or nil if it should be skipped.
    static func albumType(from folderName: String) -> AlbumType? {
        let upper = folderName.uppercased()

        // Skip supplemental/bonus content subfolders
        let skipKeywords = ["STEM", "DRUM KIT", "CUT SAMPLE", "SENTENCE"]
        if skipKeywords.contains(where: { upper.contains($0) }) {
            return nil
        }

        if upper.contains("BEAT") {
            return .beats
        }
        if upper.contains("MUSIC") || upper.contains("SESSION") {
            return .music
        }

        return nil
    }

    // Extracts a clean display name, optional BPM, and optional track number from a filename (no extension).
    static func parseTrackName(_ filename: String) -> (displayName: String, bpm: Double?, trackNumber: Int?) {
        var name = filename
        var bpm: Double?
        var trackNumber: Int?

        // 0. Trim any leading/trailing whitespace (some filenames have a leading space)
        name = name.trimmingCharacters(in: .whitespaces)

        // 1. Strip leading track-number prefix: "01 ", "02 "
        name = name.replacingOccurrences(
            of: #"^\d{1,2}\s+"#,
            with: "",
            options: .regularExpression
        )

        // 2. Strip "SCRATCH CLUB/GOD [VOL X] - " volume prefix first.
        //    Doing this before the season strip handles "SCRATCH CLUB S2 - VOL 3 - name"
        //    by reducing it to "S2 - VOL 3 - name" which the season strip then finishes.
        let prefixPattern = #"^(?:SCRATCH\s*(?:CLUB|GOD)\s*(?:(?:VOL(?:UME)?\.?\s*)?\d+\s*)?[-–]?\s*)"#
        name = name.replacingOccurrences(
            of: prefixPattern,
            with: "",
            options: [.regularExpression, .caseInsensitive]
        )

        // 1b. Strip season prefix variants (runs after SCRATCH CLUB strip so both orderings work):
        //     "S2 - VOL 7 - ", "S2 - V8 - ", "s2 - SCRATCH CLUB - VOL 7 - ", "S2 - V6 - SCRATCH CLUB - "
        name = name.replacingOccurrences(
            of: #"^S[23]\s*[-–]\s*(?:SCRATCH\s+CLUB\s*[-–]\s*)?(?:(?:VOL(?:UME)?\.?\s*\d+|V\d+)\s*[-–]\s*)?"#,
            with: "",
            options: [.regularExpression, .caseInsensitive]
        )
        // Strip any "SCRATCH CLUB - " left over (e.g. "S2 - V4 - SCRATCH CLUB - name")
        name = name.replacingOccurrences(
            of: #"^SCRATCH\s+CLUB\s*[-–]\s*"#,
            with: "",
            options: [.regularExpression, .caseInsensitive]
        )

        // 3. Extract BPM from anywhere in the string (handles middle and end positions)
        //    Patterns: "- 136 BPM -", "122 BPM", "- 79.1" (bare number at very end)
        if let bpmRegex = try? NSRegularExpression(
            pattern: #"\s*[-–]?\s*(\d+\.?\d*)\s*BPM\s*[-–]?\s*"#,
            options: .caseInsensitive
        ) {
            let nsRange = NSRange(name.startIndex..., in: name)
            if let match = bpmRegex.firstMatch(in: name, range: nsRange),
               let numRange = Range(match.range(at: 1), in: name),
               let val = Double(name[numRange]), val > 40, val < 300 {
                bpm = val
                if let fullRange = Range(match.range, in: name) {
                    name = name.replacingCharacters(in: fullRange, with: " ")
                }
            }
        }

        // Bare number at end with no BPM label: "- 79.1", "- 140"
        if bpm == nil,
           let bareRegex = try? NSRegularExpression(pattern: #"\s*[-–]\s*(\d+\.?\d*)\s*$"#) {
            let nsRange = NSRange(name.startIndex..., in: name)
            if let match = bareRegex.firstMatch(in: name, range: nsRange),
               let numRange = Range(match.range(at: 1), in: name),
               let val = Double(name[numRange]), val > 40, val < 300 {
                bpm = val
                if let fullRange = Range(match.range, in: name) {
                    name = String(name[..<fullRange.lowerBound])
                }
            }
        }

        // 4. Extract beat number from various positions:
        //    "BEAT 1 - " or "SCRATCH BEAT 1 - " at the start
        //    "- BEAT 6 - " or "- BEAT 6" in the middle/end (Vol 6 style: name comes first)
        let beatPatterns = [
            #"^(?:SCRATCH\s+)?BEAT\s*(\d+)\s*[-–]?\s*"#,       // at start
            #"\s*[-–]\s*(?:SCRATCH\s+)?BEAT\s*(\d+)\s*[-–]?\s*"#, // middle/end after dash
        ]
        for beatPattern in beatPatterns {
            if let beatRegex = try? NSRegularExpression(pattern: beatPattern, options: .caseInsensitive) {
                let nsRange = NSRange(name.startIndex..., in: name)
                if let match = beatRegex.firstMatch(in: name, range: nsRange) {
                    if let numRange = Range(match.range(at: 1), in: name) {
                        trackNumber = Int(name[numRange])
                    }
                    if let fullRange = Range(match.range, in: name) {
                        name = name.replacingCharacters(in: fullRange, with: " ")
                    }
                    break
                }
            }
        }

        // 5. Clean up: collapse spaces, strip stray leading/trailing dashes and whitespace
        name = name.replacingOccurrences(of: #"\s{2,}"#, with: " ", options: .regularExpression)
        name = name.trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "-–")))
        name = name.trimmingCharacters(in: .whitespaces)

        if name.isEmpty { name = filename }

        // 6. Title-case
        let titled = name
            .components(separatedBy: .whitespaces)
            .filter { !$0.isEmpty }
            .map { $0.capitalized }
            .joined(separator: " ")

        return (titled.isEmpty ? filename : titled, bpm, trackNumber)
    }
}
