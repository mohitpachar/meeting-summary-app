import 'dart:io';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'projects_tab.dart';
import 'result_page.dart';
import 'dart:convert';

class RecordingsStore {
  static List<Map<String, dynamic>> recordings = [];

  static void addRecording(
    String path,
    int durationSeconds,
    int fileSize,
    DateTime createdAt, {
    String? projectName,
    String? projectId,
  }) {
    recordings.add({
      'path': path,
      'summary': null,
      'isSummarizing': false,
      'duration': durationSeconds,
      'size': fileSize,
      'createdAt': createdAt,
      'projectName': projectName,
      'projectId': projectId,
    });
  }

  static void deleteRecording(int index) {
    final path = recordings[index]['path'];
    final file = File(path);
    if (file.existsSync()) file.deleteSync();
    recordings.removeAt(index);
  }
}

class RecordingsTab extends StatefulWidget {
  const RecordingsTab({super.key});

  @override
  _RecordingsTabState createState() => _RecordingsTabState();
}

class _RecordingsTabState extends State<RecordingsTab> {
  final AudioPlayer player = AudioPlayer();
  List<Map<String, dynamic>> _serverRecordings = [];
  bool _loadingServer = false;

  int? playingIndex;
  bool isPlaying = false;
  Duration duration = Duration.zero;
  Duration position = Duration.zero;
  double speed = 1.0;

  @override
  void initState() {
    super.initState();
    _loadServerRecordings();

    player.onDurationChanged.listen((d) => setState(() => duration = d));
    player.onPositionChanged.listen((p) => setState(() => position = p));
    player.onPlayerComplete.listen((_) => setState(() {
      isPlaying = false;
      playingIndex = null;
      position = Duration.zero;
    }));
  }

  Future<void> _loadServerRecordings() async {
    if (!AuthService.isLoggedIn) return;
    setState(() => _loadingServer = true);
    try {
      final res = await ApiService.dio.get('/api/projects');
      final projects = res.data as List;
      print('📁 Projects loaded: ${projects.length}');

      final List<Map<String, dynamic>> allMeetings = [];
      for (final project in projects) {
        final meetings = (project['meetings'] as List?) ?? [];
        print('🎙️ Project ${project['name']} has ${meetings.length} meetings');
        for (final meeting in meetings) {
          allMeetings.add({
            ...Map<String, dynamic>.from(meeting),
            'projectName': project['name'],
            'projectEmoji': project['emoji'] ?? '📁',
            'projectColorValue': project['colorValue']?.toString() ?? '4283354564',
          });
        }
      }
      // Sort by createdAt descending
      allMeetings.sort((a, b) {
        final aDate = DateTime.parse(a['createdAt']);
        final bDate = DateTime.parse(b['createdAt']);
        return bDate.compareTo(aDate);
      });

      setState(() {
        _serverRecordings = allMeetings;
        _loadingServer = false;
      });
    } catch (e) {
      setState(() => _loadingServer = false);
    }
  }

  String formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String formatTime(int s) {
    final min = (s ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$min:$sec';
  }

  String _formatDateTime(String iso) {
    final d = DateTime.parse(iso).toLocal();
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    final h = d.hour > 12 ? d.hour - 12 : d.hour == 0 ? 12 : d.hour;
    final m = d.minute.toString().padLeft(2, '0');
    final ampm = d.hour >= 12 ? 'PM' : 'AM';
    return '${months[d.month-1]} ${d.day}, ${d.year} · $h:$m $ampm';
  }

  Future<void> togglePlay(int index, String path) async {
    if (playingIndex == index && isPlaying) {
      await player.pause();
      setState(() => isPlaying = false);
    } else {
      await player.stop();
      await player.setPlaybackRate(speed);
      if (path.startsWith('http')) {
        await player.play(UrlSource(path));
      } else {
        await player.play(DeviceFileSource(path));
      }
      setState(() { playingIndex = index; isPlaying = true; });
    }
  }

  void seekAudio(double value) async =>
      await player.seek(Duration(seconds: value.toInt()));

  @override
  Widget build(BuildContext context) {
    final hasServerRecordings = _serverRecordings.isNotEmpty;
    final hasLocalRecordings = RecordingsStore.recordings.isNotEmpty;

    // Show empty state only when NOT loading and no data
    if (!_loadingServer && !hasServerRecordings && !hasLocalRecordings) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🎙️', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 16),
            const Text('No recordings yet',
              style: TextStyle(color: Colors.white, fontSize: 18,
                  fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text('Start from the Record tab',
              style: TextStyle(color: Color(0xFF8888A8))),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7C6EF7),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
              onPressed: _loadServerRecordings,
              child: const Text('Refresh',
                style: TextStyle(color: Colors.white))),
          ],
        ),
      );
    }

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _loadServerRecordings,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [

            // Loading indicator at top (not blocking)
            if (_loadingServer)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Center(child: SizedBox(
                  width: 20, height: 20,
                  child: CircularProgressIndicator(
                      color: Color(0xFF7C6EF7), strokeWidth: 2)))),

            // Server recordings
            if (hasServerRecordings) ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 8, 4, 8),
                child: Text('Project Recordings',
                  style: TextStyle(fontSize: 14,
                      fontWeight: FontWeight.w700, color: Colors.white))),
              ..._serverRecordings.asMap().entries.map((entry) =>
                  _serverRecordingCard(entry.value, entry.key)),
            ],

            // Local recordings
            if (hasLocalRecordings) ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 16, 4, 8),
                child: Text('Local Recordings',
                  style: TextStyle(fontSize: 14,
                      fontWeight: FontWeight.w700, color: Colors.white))),
              ...RecordingsStore.recordings.asMap().entries.map((entry) =>
                  _localRecordingCard(entry.value, entry.key)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _serverRecordingCard(Map<String, dynamic> recording, int index) {
    String? summaryText;
    List<String> keyPoints = [];
    List<Map<String, dynamic>> meetingTasks =
        List<Map<String, dynamic>>.from((recording['tasks'] ?? []) as List);

    final rawSummary = recording['summary'];
    if (rawSummary != null) {
      try {
        final parsed = jsonDecode(rawSummary) as Map<String, dynamic>;
        summaryText = parsed['summary'] as String?;
        keyPoints = List<String>.from(parsed['keyPoints'] ?? []);
      } catch (_) {
        summaryText = rawSummary as String?;
      }
    }
    final colorValue = int.tryParse(
        recording['projectColorValue']?.toString() ?? '') ?? 0xFF7C6EF7;
    final color = Color(colorValue);
    final hasSummary = recording['summary'] != null;
    final audioUrl = recording['audioUrl'] ?? '';
    final isThisPlaying = playingIndex == (index + 10000) && isPlaying;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: const Color(0xFF13131A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(children: [
        // Color bar
        Container(height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)))),

        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(children: [
            // Header
            Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(10)),
                child: Center(child: Text(
                  recording['projectEmoji'] ?? '📁',
                  style: const TextStyle(fontSize: 18)))),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(recording['title'] ?? 'Meeting Recording',
                    style: const TextStyle(fontWeight: FontWeight.w700,
                        color: Colors.white, fontSize: 14),
                    overflow: TextOverflow.ellipsis),
                  Text(recording['projectName'] ?? '',
                    style: TextStyle(fontSize: 12, color: color,
                        fontWeight: FontWeight.w500)),
                  Text(_formatDateTime(recording['createdAt']),
                    style: const TextStyle(fontSize: 11,
                        color: Color(0xFF8888A8))),
                ])),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [

                  // Summary badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: hasSummary
                          ? const Color(0xFF6FCF97).withOpacity(0.15)
                          : const Color(0xFF8888A8).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20)),
                    child: Text(
                      hasSummary ? '✅ Summary' : '⏳ No summary',
                      style: TextStyle(
                        fontSize: 10,
                        color: hasSummary
                            ? const Color(0xFF6FCF97)
                            : const Color(0xFF8888A8),
                      ),
                    ),
                  ),

                  // ✅ Task count badge
                  if ((recording['tasks'] as List?)?.isNotEmpty == true)
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF7C6EF7).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '🎯 ${(recording['tasks'] as List).length} tasks',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF7C6EF7),
                        ),
                      ),
                    ),
                ],
              ),
            ]),

            const SizedBox(height: 10),

            // Duration info
            Row(children: [
              const Icon(Icons.timer_outlined, size: 14,
                  color: Color(0xFF8888A8)),
              const SizedBox(width: 4),
              Text('${recording['durationMinutes'] ?? 0} min',
                style: const TextStyle(fontSize: 12,
                    color: Color(0xFF8888A8))),
            ]),

            // Seek bar if playing
            if (isThisPlaying) ...[
              Slider(
                min: 0,
                max: duration.inSeconds.toDouble() == 0
                    ? 1 : duration.inSeconds.toDouble(),
                value: position.inSeconds.toDouble()
                    .clamp(0, duration.inSeconds.toDouble()),
                activeColor: color,
                onChanged: seekAudio),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(formatTime(position.inSeconds),
                      style: const TextStyle(color: Colors.white, fontSize: 11)),
                  Text(formatTime(duration.inSeconds),
                      style: const TextStyle(color: Colors.white, fontSize: 11)),
                ]),
            ],

            const SizedBox(height: 10),

            // Actions
            Row(
              children: [
                if (audioUrl.isNotEmpty)
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: color.withOpacity(0.15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      icon: Icon(
                        isThisPlaying ? Icons.pause : Icons.play_arrow,
                        color: color,
                        size: 16,
                      ),
                      label: Text(
                        isThisPlaying ? 'Pause' : 'Play',
                        style: TextStyle(color: color, fontSize: 12),
                      ),
                      onPressed: () => togglePlay(index + 10000, audioUrl),
                    ),
                  ),

                if (audioUrl.isNotEmpty)
                  const SizedBox(width: 8),

                if (hasSummary)
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            const Color(0xFF7C6EF7).withOpacity(0.15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      icon: const Icon(
                        Icons.article_outlined,
                        color: Color(0xFF7C6EF7),
                        size: 16,
                      ),
                      label: const Text(
                        'Summary',
                        style: TextStyle(
                          color: Color(0xFF7C6EF7),
                          fontSize: 12,
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ResultPage(
                              summary: summaryText,
                              fullText: recording['transcription'],
                              audioPath: audioUrl,
                              tasks: meetingTasks,
                              keyPoints: keyPoints,
                            ),
                          ),
                        );
                      }
                    ),
                  ),
              ],
            ),
          ],
        ),
      
        )
      ])
    );
  }

  Widget _localRecordingCard(Map<String, dynamic> recording, int index) {
    final isThisPlaying = playingIndex == index && isPlaying;
    final hasSummary = recording['summary'] != null;
    final isSummarizing = recording['isSummarizing'] ?? false;
    final path = recording['path'];
    final projectName = recording['projectName'] as String?;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: const Color(0xFF13131A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(children: [
          Row(children: [
            const Icon(Icons.mic, color: Color(0xFF7C6EF7), size: 20),
            const SizedBox(width: 10),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Recording ${index + 1}',
                  style: const TextStyle(fontWeight: FontWeight.bold,
                      color: Colors.white)),
                if (projectName != null)
                  Text('📁 $projectName',
                    style: const TextStyle(fontSize: 12,
                        color: Color(0xFF7C6EF7))),
                Text(
                  '${formatTime(recording["duration"] ?? 0)} · '
                  '${formatSize(recording["size"] ?? 0)}',
                  style: const TextStyle(fontSize: 12,
                      color: Color(0xFF8888A8))),
                if (recording['createdAt'] != null)
                  Text(
                    recording['createdAt'].toString().substring(0, 16),
                    style: const TextStyle(fontSize: 11,
                        color: Color(0xFF8888A8))),
                Text(hasSummary ? '✅ Summary ready' : '⏳ No summary',
                  style: TextStyle(
                    color: hasSummary
                        ? const Color(0xFF6FCF97)
                        : const Color(0xFF8888A8),
                    fontSize: 12)),
              ])),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => setState(() =>
                  RecordingsStore.deleteRecording(index))),
          ]),

          if (isThisPlaying) ...[
            Slider(
              min: 0,
              max: duration.inSeconds.toDouble() == 0
                  ? 1 : duration.inSeconds.toDouble(),
              value: position.inSeconds.toDouble()
                  .clamp(0, duration.inSeconds.toDouble()),
              activeColor: const Color(0xFF7C6EF7),
              onChanged: seekAudio),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(formatTime(position.inSeconds),
                    style: const TextStyle(color: Colors.white)),
                Text(formatTime(duration.inSeconds),
                    style: const TextStyle(color: Colors.white)),
              ]),
          ],

          const SizedBox(height: 10),

          Wrap(spacing: 8, runSpacing: 8, children: [
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1C1C27),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10))),
              icon: Icon(isThisPlaying ? Icons.pause : Icons.play_arrow,
                  size: 16),
              label: Text(isThisPlaying ? 'Pause' : 'Play'),
              onPressed: () => togglePlay(index, path)),

            DropdownButton<double>(
              dropdownColor: const Color(0xFF1C1C27),
              value: speed,
              style: const TextStyle(color: Colors.white),
              items: [0.5, 1.0, 1.5, 2.0].map((s) =>
                DropdownMenuItem(value: s,
                    child: Text('${s}x'))).toList(),
              onChanged: (value) async {
                if (value != null) {
                  speed = value;
                  await player.setPlaybackRate(speed);
                  setState(() {});
                }
              }),

            if (isSummarizing)
              const SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
            else ...[
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C6EF7),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10))),
                onPressed: () async {
                  setState(() => recording['isSummarizing'] = true);
                  try {
                    final result = await ApiService.uploadAudio(path);
                    setState(() {
                      recording['summary'] = result['summary'] ??
                          result['text'] ?? 'No summary';
                      recording['text'] = result['text'];
                      recording['isSummarizing'] = false;
                    });
                  } catch (e) {
                    setState(() => recording['isSummarizing'] = false);
                  }
                },
                child: Text(hasSummary ? 'Re-summarize' : 'Summarize')),

              if (hasSummary)
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1C1C27),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10))),
                  onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => ResultPage(
                      summary: recording['summary'],
                      fullText: recording['text'],
                      audioPath: path,
                    ))),
                  child: const Text('View')),
            ],
          ]),
        ]),
      ),
    );
  }
}
