enum TaskKind { direct, video }

enum TaskState { queued, running, paused, completed, failed, canceled }

class SegmentState {
  SegmentState({required this.start, required this.end, required this.downloaded});

  int start;
  int end; // exclusive, -1 = unknown (until EOF)
  int downloaded;

  Map<String, dynamic> toJson() =>
      {'s': start, 'e': end, 'd': downloaded};

  factory SegmentState.fromJson(Map<String, dynamic> j) => SegmentState(
        start: j['s'] as int,
        end: j['e'] as int,
        downloaded: j['d'] as int,
      );
}

class DownloadTask {
  DownloadTask({
    required this.id,
    required this.url,
    required this.saveDir,
    this.fileName = '',
    this.kind = TaskKind.direct,
    this.state = TaskState.queued,
    this.totalBytes = -1,
    List<SegmentState>? segments,
    this.error,
    this.formatId,
    this.videoTitle,
    this.videoId,
    int? createdAt,
    this.speedLimit = 0,
    this.videoDownloaded = 0,
  })  : segments = segments ?? [],
        createdAt = createdAt ?? DateTime.now().millisecondsSinceEpoch;

  final String id;
  final String url;
  String saveDir;
  String fileName;
  final TaskKind kind;
  TaskState state;
  int totalBytes; // -1 = unknown
  List<SegmentState> segments;
  String? error;
  String? formatId; // yt-dlp format expression
  String? videoTitle;
  String? videoId; // used to locate final file after yt-dlp run
  final int createdAt;
  int startedAt = 0;
  int speedLimit; // bytes/s, 0 = unlimited
  /// Bytes downloaded so far for video tasks, parsed from yt-dlp's progress
  /// lines. Persisted so a finished task keeps showing its real size after
  /// an app restart.
  int videoDownloaded;

  // Runtime only (not persisted):
  double speed = 0;
  double ytdlpPercent = -1; // 0..100 for video tasks

  int get downloaded {
    if (kind == TaskKind.video) return videoDownloaded;
    var sum = 0;
    for (final s in segments) {
      sum += s.downloaded;
    }
    return sum;
  }

  /// 0..1, or -1 when progress is unknown.
  double get progress {
    if (kind == TaskKind.video) {
      return ytdlpPercent >= 0 ? ytdlpPercent / 100 : -1;
    }
    if (totalBytes > 0) return (downloaded / totalBytes).clamp(0.0, 1.0);
    return -1;
  }

  int get etaSeconds {
    if (progress < 0 || speed <= 0 || totalBytes <= 0) return -1;
    final remain = totalBytes - downloaded;
    return (remain / speed).round();
  }

  String get displayFileName {
    if (fileName.isNotEmpty) return fileName;
    if (videoTitle != null && videoTitle!.isNotEmpty) return videoTitle!;
    return url;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'url': url,
        'saveDir': saveDir,
        'fileName': fileName,
        'kind': kind.name,
        'state': state == TaskState.running
            ? TaskState.queued.name
            : state.name,
        'totalBytes': totalBytes,
        'segments': segments.map((s) => s.toJson()).toList(),
        'error': error,
        'formatId': formatId,
        'videoTitle': videoTitle,
        'videoId': videoId,
        'createdAt': createdAt,
        'speedLimit': speedLimit,
        'videoDownloaded': videoDownloaded,
      };

  factory DownloadTask.fromJson(Map<String, dynamic> j) {
    final kindName = j['kind'] as String? ?? 'direct';
    var stateName = j['state'] as String? ?? 'queued';
    if (stateName == 'running') stateName = 'queued';
    final segs = (j['segments'] as List? ?? [])
        .map((e) => SegmentState.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return DownloadTask(
      id: j['id'] as String,
      url: j['url'] as String,
      saveDir: j['saveDir'] as String,
      fileName: j['fileName'] as String? ?? '',
      kind: kindName == 'video' ? TaskKind.video : TaskKind.direct,
      state: TaskState.values.firstWhere(
        (s) => s.name == stateName,
        orElse: () => TaskState.queued,
      ),
      totalBytes: j['totalBytes'] as int? ?? -1,
      segments: segs,
      error: j['error'] as String?,
      formatId: j['formatId'] as String?,
      videoTitle: j['videoTitle'] as String?,
      videoId: j['videoId'] as String?,
      createdAt: j['createdAt'] as int?,
      speedLimit: j['speedLimit'] as int? ?? 0,
      videoDownloaded: j['videoDownloaded'] as int? ?? 0,
    );
  }
}
