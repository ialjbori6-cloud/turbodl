# TurboDL — توربو دي إل ⚡

**Fast & powerful download manager — مدير تحميل سريع وقوى**

A modern IDM-style download manager built with Flutter: multi-segment accelerated
downloads, pause/resume, download queue — plus video & audio downloading from
YouTube and thousands of websites.

تطبيق إدارة تحميل حديث بروح IDM، مبني بـ Flutter: تسريع التحميل بتقسيم الملف
إلى مقاطع متوازية، إيقاف واستئناف، قائمة انتظار — بالإضافة لتحميل الفيديو
والصوت من يوتيوب وآلاف المواقع.

---

## ✨ Features / المميزات

### 📥 Direct downloads / التحميل المباشر
- **Multi-segment acceleration** (up to 16 parallel connections per file, IDM-style)
- **Pause & resume** anytime — progress is never lost (works after app restart)
- **Download queue** with configurable concurrent downloads (1–8)
- **Per-task speed limit** (unlimited / 512 KB/s … 10 MB/s)
- Automatic filename detection (URL / Content-Disposition), collision-safe naming
- Works with any HTTP/HTTPS file link (`.zip`, `.iso`, `.exe`, images, docs…)

### 🎬 Video & audio / الفيديو والصوت
- Paste a link from **YouTube, Facebook, Twitter/X, Instagram, TikTok, Vimeo,
  Dailymotion, Twitch, SoundCloud, Reddit** and 1000+ sites (via `yt-dlp`)
- Format picker: **MP4 360p → 4K**, best quality (merges video+audio with `ffmpeg`),
  **audio-only** and **MP3** extraction
- Thumbnail, duration and format list before downloading
- Tools (`yt-dlp`, `ffmpeg`) are downloaded and installed automatically on demand

### 🌍 Interface / الواجهة
- **Arabic & English** UI with full RTL support
- Light / dark / system theme
- Desktop layout (navigation rail) and compact layout (bottom bar) for
  phones & tablets
- Queue survives restarts; tasks auto-resume

---

## 📦 Downloads / التنزيلات

| Platform | Status |
| --- | --- |
| **Windows 10/11** | ✅ Prebuilt `.zip` (extract & run `turbodl.exe`): [Releases v1.0.0](https://github.com/ialjbori6-cloud/turbodl/releases/tag/v1.0.0) |
| **Android** | ✅ Prebuilt `.apk`: [Releases v1.0.0](https://github.com/ialjbori6-cloud/turbodl/releases/tag/v1.0.0) (direct file downloads; yt-dlp/ffmpeg video tools are desktop-only) |
| **iOS / iPadOS** | 🔨 Source ready — build with Xcode on macOS |
| **Linux / macOS** | 🔨 Build from source (`flutter build linux` / `macos`) |

> **Note on mobile:** video/audio downloading relies on the `yt-dlp` desktop
> binary, which cannot run inside the iOS/Android sandbox. The mobile builds
> fully support **direct file downloads** (accelerated, resumable). Video
> downloading is available on desktop platforms.

---

## 🛠 Build from source / البناء من المصدر

Requirements: [Flutter 3.x](https://docs.flutter.dev/get-started/install), and for
Windows builds Visual Studio 2022 with the "Desktop development with C++" workload.

```bash
git clone https://github.com/ialjbori6-cloud/turbodl.git
cd turbodl
flutter pub get
flutter run -d windows          # run in debug
flutter build windows --release # build release exe
```

The release exe is in `build/windows/x64/runner/Release/turbodl.exe`.

Android:

```bash
flutter build apk --release     # → build/app/outputs/flutter-apk/app-release.apk
```

---

## 📂 Project structure / بنية المشروع

```
lib/
├── main.dart                  # entry point
├── app.dart                   # theme, locale, providers
├── core/
│   ├── download_engine.dart   # multi-segment HTTP engine (pause/resume/speed-limit)
│   ├── download_manager.dart  # queue, concurrency, persistence
│   ├── download_task.dart     # task model + JSON persistence
│   ├── ytdlp_service.dart     # yt-dlp / ffmpeg tooling (install, info, download)
│   ├── settings_service.dart  # user settings
│   ├── strings.dart           # EN/AR localization
│   └── utils.dart             # formatting & helpers
└── ui/
    ├── home_page.dart         # shell: nav rail / bottom bar + app bar
    ├── downloads_page.dart    # download list + queue summary
    ├── download_tile.dart     # task card (progress, speed, ETA, actions)
    ├── add_download_dialog.dart
    ├── video_page.dart        # link analysis + format picker
    ├── settings_page.dart     # folder, concurrency, segments, tools, language
    ├── theme.dart             # Material 3 light/dark themes
    └── strings_scope.dart     # locale inheritance
```

---

## ⚖️ Legal notice / إشعار قانوني

This tool is provided for downloading files you own or are permitted to download.
Downloading copyrighted content without authorization may violate copyright law
and the terms of service of the source website. Use it responsibly.

يُتاح هذا الأداة لتحميل الملفات التي تملكها أو يُسمح لك بتحميلها. تحميل
المحتوى الذي توجد عليه حقوق نشر دون إذن قد يخالف قوانين حقوق النشر وشروط
استخدام الموقع المصدر. استخدمه بمسؤولية.

---

## 📄 License

MIT — see [LICENSE](LICENSE).
