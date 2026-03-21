# Scratch Club Player

A native macOS music player built specifically for the [Scratch Club](https://scratchclub.com) audio subscription series — a collection of scratch music and beats albums organized by Season and Volume.

## Features

- **Library browser** — Sidebar navigation by Season › Volume › Album (Music / Beats)
- **Smart file scanner** — Handles the inconsistent folder and filename naming across all 26 volumes and 3 seasons
- **Playback** — Sequential play through albums, with shuffle and queue support
- **Transport controls** — Play/pause, previous/next, seek bar, volume — plus keyboard shortcuts
- **BPM display** — Automatically extracted from beat track filenames
- **Track durations** — Displayed on every track row
- **Cover art** — Drag and drop any image onto an album to set artwork (saved as `cover.jpg` alongside the audio files)
- **Track renaming** — Right-click any track → Rename Track, persisted across rescans
- **Persistent library** — Remembers your audio folder between launches via security-scoped bookmarks

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 15 or later

## Getting Started

### Build

1. Clone the repo
2. Install [xcodegen](https://github.com/yonaskolb/XcodeGen) if you don't have it:
   ```bash
   brew install xcodegen
   ```
3. Generate the Xcode project:
   ```bash
   cd ScratchClub
   xcodegen generate
   ```
4. Open `ScratchClub.xcodeproj` in Xcode and hit **⌘R** to build and run

### First Launch

On first launch the app shows a welcome screen. Click **Choose Folder…** and select the root directory containing your Scratch Club audio files. The app will scan the folder and build the library automatically.

The expected folder structure is:
```
Scratch Club Audio/
├── SCRATCH CLUB VOL. 1/
│   ├── SCRATCH MUSIC/
│   └── CUT BEATS/
├── SCRATCH CLUB - S2 - VOL 1/
│   ├── MUSIC/
│   └── BEATS/
├── SCRATCH CLUB S3 - V1/
│   ├── MUSIC/
│   └── BEATS/
└── ...
```

## Keyboard Shortcuts

| Action | Shortcut |
|---|---|
| Play / Pause | `Space` |
| Next Track | `⌘ →` |
| Previous Track | `⌘ ←` |
| Choose Library Folder | `⌘ O` |
| Rescan Library | `⌘ R` |

## Project Structure

```
ScratchClub/
├── Models/         Track, Album, Volume, Season
├── Scanner/        LibraryScanner, FolderNameParser
├── Player/         AudioPlayer (AVFoundation)
├── Persistence/    LibraryStore, MetadataStore
└── Views/          SwiftUI views
```

## Notes

- Audio files are not included in this repo
- Track metadata edits are saved to `~/Library/Application Support/ScratchClub/metadata.json`
- Cover art is saved as `cover.jpg` inside each album's folder alongside the audio files
