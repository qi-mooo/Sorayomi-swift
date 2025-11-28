# Sorayomi

<div align="center">
  <img src="temp_icon.png" alt="Sorayomi Logo" width="120" height="120" />
  <p><em>A beautiful iOS manga reader with Liquid Glass design</em></p>
</div>

## 📖 Overview

Sorayomi is a modern iOS manga reader application built with SwiftUI, featuring a stunning "Liquid Glass" aesthetic. It connects to a Tachidesk/Suwayomi server to provide a seamless manga reading experience on iOS devices.

## ✨ Features

- **📚 Library Management**: Browse and organize your manga collection
- **🔍 Source Browsing**: Discover new manga from various sources
- **📖 Reader**: Smooth reading experience with page navigation
- **🎨 Liquid Glass UI**: Beautiful glassmorphism design with blur effects
- **🌙 Dark Mode**: Optimized for dark mode viewing
- **⚙️ Settings**: Customize your reading experience
- **📊 Logs**: Built-in logging system for debugging

## 🏗️ Architecture

The project follows a clean architecture pattern with the following structure:

```
Sorayomi/
├── Core/
│   ├── Models/          # Data models (Manga, Source, Chapter)
│   ├── NetworkManager   # GraphQL API client
│   ├── ImageCache       # Image caching system
│   └── Logger           # Logging utility
├── Features/
│   ├── Library/         # Library view and manga details
│   ├── Browse/          # Source browsing and discovery
│   ├── Reader/          # Manga reading interface
│   └── Settings/        # App settings and logs
└── Assets.xcassets/     # App icons and assets
```

## 🛠️ Tech Stack

- **Language**: Swift 5.0
- **Framework**: SwiftUI
- **Minimum iOS**: 16.0
- **API**: GraphQL (Tachidesk/Suwayomi)
- **Architecture**: MVVM with ObservableObject

## 🚀 Getting Started

### Prerequisites

- Xcode 14.0 or later
- iOS 16.0 or later
- A running [Tachidesk/Suwayomi](https://github.com/Suwayomi/Tachidesk-Server) server

### Installation

1. Clone the repository:
```bash
git clone git@github.com:qi-mooo/Sorayomi-swift.git
cd Sorayomi-swift
```

2. Open the project:
```bash
open Sorayomi.xcodeproj
```

3. Configure your server URL in the Settings tab (default: `http://127.0.0.1:4567`)

4. Build and run the project in Xcode

### Building IPA

To build an IPA file for distribution:

```bash
./build_ipa.sh
```

The IPA will be generated in the `build/` directory.

## 📱 Features in Detail

### Library View
- Grid layout with customizable columns (2, 3, or 4)
- Manga thumbnails with title and metadata
- Direct navigation to manga details

### Browse View
- Browse available manga sources
- Search manga from different sources
- Install/uninstall extensions
- Add manga to library

### Reader View
- Smooth page-by-page reading
- Automatic chapter progress tracking
- Mark chapters as read/unread
- Swipe gestures for navigation

### Settings
- Configure server URL
- View application logs
- Customize reading preferences

## 🎨 Design Philosophy

Sorayomi embraces the "Liquid Glass" design aesthetic, featuring:
- Glassmorphism effects with blur and transparency
- Smooth animations and transitions
- Dark mode optimized interface
- Minimalist and clean UI

## 🔧 Configuration

The app uses `@AppStorage` for persistent settings:
- `serverUrl`: Tachidesk server URL
- `libraryColumns`: Number of columns in library grid

## 📝 API Integration

Sorayomi communicates with Tachidesk via GraphQL queries and mutations:
- `fetchMangas`: Get library manga list
- `fetchMangaDetails`: Get detailed manga information
- `fetchChapters`: Retrieve chapter list
- `fetchChapterPages`: Get chapter page URLs
- `fetchSources`: List available sources
- `toggleLibrary`: Add/remove manga from library
- `markChapterRead`: Update reading progress

## 🐛 Debugging

The app includes a built-in logging system accessible via Settings > Logs. Log levels include:
- Info
- Debug
- Warning
- Error

## 📦 Dependencies

This project uses minimal dependencies:
- SwiftUI (built-in)
- Foundation (built-in)
- Combine (built-in)

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## 📄 License

This project is open source and available under the MIT License.

## 🙏 Acknowledgments

- [Tachidesk/Suwayomi](https://github.com/Suwayomi/Tachidesk-Server) - The server backend
- [Tachiyomi](https://github.com/tachiyomiorg/tachiyomi) - Original Android app inspiration

## 📧 Contact

For questions or support, please open an issue on GitHub.

---

<div align="center">
  Made with ❤️ using SwiftUI
</div>
