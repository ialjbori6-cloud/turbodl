/// All UI strings in English and Arabic.
class Strings {
  const Strings(this.isAr);
  final bool isAr;

  String get appName => isAr ? 'توربو دي إل' : 'TurboDL';
  String get tagline =>
      isAr ? 'مدير تحميل سريع وقوي' : 'Fast & powerful download manager';

  // Navigation
  String get navDownloads => isAr ? 'التحميلات' : 'Downloads';
  String get navVideo => isAr ? 'رابط فيديو' : 'Video link';
  String get navSettings => isAr ? 'الإعدادات' : 'Settings';

  // Common
  String get cancel => isAr ? 'إلغاء' : 'Cancel';
  String get start => isAr ? 'ابدأ' : 'Start';
  String get close => isAr ? 'إغلاق' : 'Close';
  String get save => isAr ? 'حفظ' : 'Save';
  String get retry => isAr ? 'إعادة المحاولة' : 'Retry';
  String get remove => isAr ? 'إزالة' : 'Remove';
  String get delete => isAr ? 'حذف' : 'Delete';
  String get paste => isAr ? 'لصق' : 'Paste';
  String get copied => isAr ? 'تم النسخ' : 'Copied';
  String get error => isAr ? 'خطأ' : 'Error';
  String get success => isAr ? 'تم' : 'Done';
  String get yes => isAr ? 'نعم' : 'Yes';
  String get no => isAr ? 'لا' : 'No';
  String get loading => isAr ? 'جارٍ التحميل...' : 'Loading...';
  String get unknown => isAr ? 'غير معروف' : 'Unknown';

  // Downloads page
  String get emptyTitle => isAr ? 'لا توجد تحميلات بعد' : 'No downloads yet';
  String get emptyHint => isAr
      ? 'اضغط + لإضافة رابط تحميل، أو افتح تبويب "رابط فيديو" لتحميل الفيديو والصوت'
      : 'Press + to add a download link, or open the "Video link" tab to download video & audio';
  String get addDownload => isAr ? 'إضافة تحميل' : 'Add download';
  String get pauseAll => isAr ? 'إيقاف الكل' : 'Pause all';
  String get resumeAll => isAr ? 'استئناف الكل' : 'Resume all';
  String get clearCompleted => isAr ? 'مسح المكتمل' : 'Clear finished';
  String get totalSpeed => isAr ? 'السرعة الكلية' : 'Total speed';

  // Task states
  String get stateQueued => isAr ? 'في الانتظار' : 'Queued';
  String get stateRunning => isAr ? 'جارٍ التحميل' : 'Downloading';
  String get statePaused => isAr ? 'متوقف مؤقتاً' : 'Paused';
  String get stateCompleted => isAr ? 'مكتمل' : 'Completed';
  String get stateFailed => isAr ? 'فشل' : 'Failed';
  String get stateCanceled => isAr ? 'ملغي' : 'Canceled';

  // Task actions
  String get actionPause => isAr ? 'إيقاف مؤقت' : 'Pause';
  String get actionResume => isAr ? 'استئناف' : 'Resume';
  String get actionCancel => isAr ? 'إلغاء التحميل' : 'Cancel download';
  String get actionOpenFile => isAr ? 'فتح الملف' : 'Open file';
  String get actionOpenFolder => isAr ? 'فتح المجلد' : 'Open folder';
  String get actionCopyLink => isAr ? 'نسخ الرابط' : 'Copy link';
  String get confirmRemove => isAr
      ? 'هل تريد إزالة هذا التحميل من القائمة؟'
      : 'Remove this download from the list?';
  String get confirmDeleteFile => isAr
      ? 'هل تريد حذف الملف من القرص أيضاً؟'
      : 'Also delete the file from disk?';

  // Add dialog
  String get urlLabel => isAr ? 'رابط التحميل' : 'Download URL';
  String get urlHint =>
      isAr ? 'https://example.com/file.zip' : 'https://example.com/file.zip';
  String get fileNameLabel => isAr ? 'اسم الملف (اختياري)' : 'File name (optional)';
  String get folderLabel => isAr ? 'حفظ في' : 'Save to';
  String get invalidUrl => isAr ? 'الرابط غير صالح' : 'Invalid URL';
  String get pasteLinkFirst => isAr
      ? 'الصق رابط الفيديو أولاً ثم اضغط تحليل'
      : 'Paste a video link first, then press Analyze';
  String get started => isAr ? 'بدأ التحميل' : 'Download started';

  /// Shown in the add dialog when the pasted URL points at a video site.
  String get videoLinkDetected => isAr
      ? 'هذا رابط فيديو — سيُفتح في محلل الفيديو بدل التحميل المباشر'
      : 'This is a video link — it will open in the video analyzer';
  String get openedVideoAnalyzer => isAr
      ? 'تم فتح محلل الفيديو لتحليل الرابط'
      : 'Opened the video analyzer for this link';

  /// Direct download received a web page instead of a file (e.g. YouTube).
  String get errHtmlPage => isAr
      ? 'الرابط يفتح صفحة ويب وليس ملفاً — استخدم تبويب الفيديو لروابط يوتيوب والمواقع المشابهة'
      : 'This link opens a web page, not a file — use the Video tab for YouTube and similar links';

  // Video page
  String get videoPasteHint => isAr
      ? 'الصق رابط يوتيوب أو أي موقع فيديو هنا'
      : 'Paste a YouTube or any video site link here';
  String get analyze => isAr ? 'تحليل' : 'Analyze';
  String get analyzing => isAr ? 'جارٍ تحليل الرابط...' : 'Analyzing link...';
  String get videoInfo => isAr ? 'معلومات الفيديو' : 'Video info';
  String get pickFormat => isAr ? 'اختر الجودة' : 'Choose quality';
  String get videoFormats => isAr ? 'فيديو' : 'Video';
  String get audioFormats => isAr ? 'صوت فقط' : 'Audio only';
  String get download => isAr ? 'تحميل' : 'Download';
  String get noFormats => isAr
      ? 'لم يتم العثور على صيغ، تحقق من الرابط'
      : 'No formats found, check the link';
  String get needsFfmpeg => isAr
      ? 'هذه الجودة تحتاج تثبيت ffmpeg للدمج'
      : 'This quality requires ffmpeg for merging';
  String get installFfmpeg => isAr ? 'تثبيت ffmpeg الآن' : 'Install ffmpeg now';
  String get installing => isAr ? 'جارٍ التثبيت...' : 'Installing...';
  String get ytDlpMissing => isAr
      ? 'أداة تحميل الفيديو (yt-dlp) غير مثبتة'
      : 'Video downloader tool (yt-dlp) is not installed';
  String get installYtDlp => isAr ? 'تثبيت الأداة الآن' : 'Install tool now';
  String get installYtDlpHint => isAr
      ? 'تحتاج هذه الأداة مرة واحدة فقط، ستنزلها تلقائياً'
      : 'Needed only once — it will be downloaded automatically';
  String get bestQuality => isAr
      ? 'أعلى جودة ممكنة (يحتاج ffmpeg)'
      : 'Best possible quality (needs ffmpeg)';
  String get onlyFirstFormat => isAr
      ? 'سيتم تحميل أول صيغة فقط'
      : 'Only the first format will be downloaded';
  String get unsupportedLink => isAr
      ? 'هذا الرابط غير مدعوم، جرّب رابط فيديو مباشر'
      : 'Unsupported link, try a direct media URL';

  // Settings
  String get general => isAr ? 'عام' : 'General';
  String get downloadFolder => isAr ? 'مجلد التحميلات' : 'Download folder';
  String get changeFolder => isAr ? 'تغيير المجلد' : 'Change folder';
  String get maxConcurrent => isAr
      ? 'عدد التحميلات المتزامنة'
      : 'Concurrent downloads';
  String get segmentsPerDownload => isAr
      ? 'عدد مقاطع التحميل (التسريع)'
      : 'Segments per download (acceleration)';
  String get speedLimit => isAr ? 'سرعة التحميل لكل مهمة' : 'Speed limit per task';
  String get unlimited => isAr ? 'غير محدود' : 'Unlimited';
  String get language => isAr ? 'اللغة' : 'Language';
  String get systemLang => isAr ? 'حسب النظام' : 'System default';
  String get english => 'English';
  String get arabic => 'العربية';
  String get theme => isAr ? 'المظهر' : 'Theme';
  String get themeSystem => isAr ? 'النظام' : 'System';
  String get themeLight => isAr ? 'فاتح' : 'Light';
  String get themeDark => isAr ? 'داكن' : 'Dark';
  String get tools => isAr ? 'أدوات التحميل' : 'Download tools';
  String get ytDlpTool =>
      isAr ? 'yt-dlp (تحميل الفيديو)' : 'yt-dlp (video downloading)';
  String get ffmpegTool =>
      isAr ? 'ffmpeg (دمج الصوت والفيديو)' : 'ffmpeg (merge audio & video)';
  String get installed => isAr ? 'مثبت' : 'Installed';
  String get notInstalled => isAr ? 'غير مثبت' : 'Not installed';
  String get install => isAr ? 'تثبيت' : 'Install';
  String get update => isAr ? 'تحديث' : 'Update';
  String get about => isAr ? 'حول التطبيق' : 'About';
  String get disclaimer => isAr
      ? 'استخدم هذا التطبيق لتحميل الملفات التي تملك حقوقها أو المسموح بتحميلها فقط. احترم شروط استخدام المواقع وحقوق النشر.'
      : 'Use this app only for files you own or are allowed to download. Respect website terms of service and copyright.';
  String get version => isAr ? 'الإصدار' : 'Version';

  // ---- Redesign (sidebar / stats / status bar) ----
  String get librarySection => isAr ? 'المكتبة' : 'LIBRARY';
  String get categoriesSection => isAr ? 'الفئات' : 'CATEGORIES';

  String get filterAll => isAr ? 'كل التحميلات' : 'All downloads';
  String get filterInProgress => isAr ? 'جارٍ التحميل' : 'In progress';
  String get filterUnfinished => isAr ? 'غير المكتملة' : 'Unfinished';
  String get filterFinished => isAr ? 'المكتملة' : 'Finished';

  String get catVideo => isAr ? 'فيديو' : 'Video';
  String get catMusic => isAr ? 'موسيقى' : 'Music';
  String get catDocuments => isAr ? 'مستندات' : 'Documents';
  String get catPrograms => isAr ? 'برامج' : 'Programs';
  String get catCompressed => isAr ? 'ملفات مضغوطة' : 'Compressed';
  String get catImages => isAr ? 'صور' : 'Images';
  String get catOther => isAr ? 'أخرى' : 'Other';

  String get statActive => isAr ? 'نشط' : 'ACTIVE';
  String get statQueued => isAr ? 'بالانتظار' : 'QUEUED';
  String get statCompleted => isAr ? 'مكتمل' : 'COMPLETED';
  String get statDownloaded => isAr ? 'تم التحميل' : 'DOWNLOADED';
  String get totalTransferSpeed =>
      isAr ? 'سرعة النقل الكلية' : 'TOTAL TRANSFER SPEED';
  String get idle => isAr ? 'خامل' : 'idle';
  String get activeWord => isAr ? 'نشط' : 'active';
  String get shortQueued => isAr ? 'بالانتظار' : 'queued';
  String get shortPaused => isAr ? 'متوقف' : 'paused';
  String get shortFinished => isAr ? 'مكتمل' : 'finished';
  String get downloadedWord => isAr ? 'تم تحميله' : 'downloaded';

  String get nothingHere => isAr ? 'لا شيء هنا' : 'Nothing here';
  String get emptyQueueTitle =>
      isAr ? 'لا شيء في قائمة الانتظار' : 'Nothing in the queue';
  String get emptyQueueHint => isAr
      ? 'أفلت رابطاً في أي مكان بهذه الصفحة أو الصقه وسيقوم التطبيق بتقسيمه على اتصالات متعددة.'
      : 'Drop a link anywhere on this page, or paste one and TurboDL will split it into parallel connections.';
  String get addFirstDownload =>
      isAr ? 'أضف أول تحميل' : 'Add your first download';
  String get emptyFootnote => isAr
      ? 'يدعم HTTP وHTTPS والاستئناف و16 اتصالاً لكل ملف'
      : 'Supports HTTP, HTTPS, resume and 16 connections per file';
  String get noResults =>
      isAr ? 'لا توجد نتائج مطابقة' : 'Nothing matches your filters';
  String get noResultsHint => isAr
      ? 'جرّب مصطلح بحث آخر أو غيّر الفلتر'
      : 'Try another search term or change the filter';

  String get searchHint => isAr ? 'ابحث بالاسم أو الرابط' : 'Search by name or link';
  String get newDownload => isAr ? 'تحميل جديد' : 'New download';
  String get engineReady => isAr
      ? 'المحرك جاهز — أفلت رابطاً للبدء'
      : 'Engine ready — drop a link to begin';
  String get localEngine => isAr ? 'محرك محلي' : 'local engine';
  String get liveThroughput => isAr ? 'السرعة اللحظية' : 'Live throughput';
  String get saveLocation => isAr ? 'موقع الحفظ' : 'SAVE LOCATION';

  String downloadsCount(int n) =>
      isAr ? '$n تحميل' : '$n download${n == 1 ? '' : 's'}';

  // Errors
  String errHttp(int code) => isAr
      ? 'فشل التحميل، رمز الخطأ $code'
      : 'Download failed, HTTP error $code';
  String get errNetwork =>
      isAr ? 'تعذر الاتصال بالخادم' : 'Could not connect to server';
  String get errNoSpace => isAr
      ? 'مساحة التخزين غير كافية'
      : 'Not enough storage space';
  String get errDir => isAr
      ? 'تعذر إنشاء مجلد التحميل، تحقق من المسار'
      : 'Could not create download folder, check the path';
  String get errFileGone => isAr
      ? 'الملف المؤقت اختفى، أعد التحميل من البداية'
      : 'Temporary file is gone, restarting download';
  String errYt(String msg) {
    final m = msg.toLowerCase();
    // Disk/file-creation failures are often transient (antivirus, file lock).
    if (msg.contains('Errno')) {
      return isAr
          ? 'تعذّر إنشاء الملف على القرص — قد يكون مؤقتاً، اضغط إعادة المحاولة'
          : 'Could not create the file on disk — possibly transient, press Retry';
    }
    // YouTube periodically challenges a client it thinks is automated.
    // The check is intermittent, so the task is retried and we explain it.
    if (m.contains('sign in to confirm') || m.contains('not a bot')) {
      return isAr
          ? 'يوتيوب يطلب تأكيد أنك لست روبوتاً — غالباً مؤقت. اضغط إعادة المحاولة بعد قليل، وسجّل الدخول إلى يوتيوب في متصفحك إن تكرر'
          : 'YouTube is asking to confirm you are not a bot — usually temporary. Press Retry in a moment, and sign in to YouTube in your browser if it keeps happening';
    }
    // The link points at a removed, private or region-blocked video.
    if (m.contains('video is unavailable') ||
        m.contains('video unavailable') ||
        m.contains('private video') ||
        m.contains('has been removed') ||
        m.contains('not available in your country') ||
        m.contains('account associated with this video has been terminated')) {
      return isAr
          ? 'هذا الفيديو غير متاح — ربما حُذف أو خاص أو أُزيل. جرّب رابطاً آخر'
          : 'This video is unavailable — it may be deleted, private or removed. Try another link';
    }
    // Signed media URLs get refused intermittently (rate limit / expiry).
    if (msg.contains('403') || msg.contains('401')) {
      return isAr
          ? 'رفض الخادم الوصول (403) — غالباً مؤقت، اضغط إعادة المحاولة بعد قليل'
          : 'Server refused access (403) — usually temporary, press Retry in a moment';
    }
    return isAr
        ? 'فشل تحميل الفيديو: ${_cleanYt(msg)}'
        : 'Video download failed: ${_cleanYt(msg)}';
  }

  /// Strips yt-dlp boilerplate (severity prefix, wiki URLs) so a raw
  /// extractor message stays readable inside the error card instead of
  /// spilling a paragraph of English and hyperlinks into the UI.
  static String _cleanYt(String msg) {
    var s = msg.replaceAll(RegExp(r'^(ERROR|WARNING):\s*'), '');
    // Drop clauses that only point at documentation ("See <url> for ...").
    s = s.replaceAll(
        RegExp(r'(?:also\s+)?see\s+https?://\S+\s*for\s+[^.]*\.?',
            caseSensitive: false),
        '');
    s = s
        .replaceAll(RegExp(r'https?://\S+'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (s.length > 200) s = '${s.substring(0, 200)}…';
    return s;
  }

  /// Localizes an exception raised while analyzing a video link.
  String analyzeError(Object e) {
    final raw = e.toString().replaceFirst('Exception: ', '').trim();
    if (raw == 'UNSUPPORTED_PLATFORM') return unsupportedLink;
    if (raw == 'YTDLP_INSTALL') return ytDlpMissing;
    // yt-dlp reports failures as a raw "ERROR: ..." line on stderr.
    final looksYt = raw.startsWith('ERROR:') ||
        raw.startsWith('WARNING:') ||
        raw.startsWith('[') ||
        raw.toLowerCase().contains('sign in to confirm') ||
        raw.toLowerCase().contains('video is unavailable');
    if (looksYt) return errYt(raw);
    return raw;
  }

  /// Maps a symbolic error code stored on a task to a readable message.
  String taskError(String code) {
    if (code.startsWith('HTTP:')) {
      final n = int.tryParse(code.substring(5)) ?? 0;
      if (n == 404) {
        return isAr ? 'الملف غير موجود (404)' : 'File not found (404)';
      }
      if (n == 403) {
        return isAr
            ? 'الخادم رفض الوصول (403)'
            : 'Access denied by server (403)';
      }
      if (n == 416) {
        return isAr ? 'نطاق التحميل غير صالح (416)' : 'Invalid range (416)';
      }
      return errHttp(n);
    }
    switch (code) {
      case 'NETWORK':
        return errNetwork;
      case 'DIR':
        return errDir;
      case 'INVALID_URL':
        return invalidUrl;
      case 'UNSUPPORTED':
        return unsupportedLink;
      case 'YTDLP_INSTALL':
        return ytDlpMissing;
      case 'HTML_PAGE':
        return errHtmlPage;
    }
    if (code.startsWith('YTDLP:')) return errYt(code.substring(6));
    return code;
  }
}
