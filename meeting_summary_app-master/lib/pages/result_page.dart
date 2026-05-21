import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class ResultPage extends StatelessWidget {
  final String? summary;
  final String? fullText;
  final String audioPath;
  final List<Map<String, dynamic>> tasks;
  final List<String> keyPoints;

  const ResultPage({
    super.key,
    required this.summary,
    required this.fullText,
    required this.audioPath,
    this.tasks = const [],
    this.keyPoints = const [],
  });

  bool get isCloudinaryUrl => audioPath.startsWith('http');

  Future<void> _share(BuildContext context) async {
    final taskText = tasks.isNotEmpty
        ? '\n\n🎯 Tasks:\n' + tasks.map((t) =>
            '• ${t['title']} → ${t['assigneeName']}'
            '${t['dueDate'] != null ? ' (Due: ${t['dueDate']})' : ''}').join('\n')
        : '';

    final text = [
      if (summary?.isNotEmpty == true) '📄 Summary:\n\n$summary$taskText',
      if (fullText?.isNotEmpty == true) '\n\n📝 Transcript:\n\n$fullText',
      if (isCloudinaryUrl) '\n\n🎙️ Audio: $audioPath',
    ].join('\n');

    if (isCloudinaryUrl) {
      await Share.share(text);
    } else {
      final file = File(audioPath);
      if (file.existsSync()) {
        await Share.shareXFiles([XFile(audioPath)], text: text);
      } else {
        await Share.share(text);
      }
    }
  }

  Future<void> _shareWhatsApp(BuildContext context) async {
    final taskText = tasks.isNotEmpty
        ? '\n\n🎯 *Tasks:*\n' + tasks.map((t) =>
            '• *${t['title']}* → ${t['assigneeName']}'
            '${t['dueDate'] != null ? ' (Due: ${t['dueDate']})' : ''}').join('\n')
        : '';
    final text = '📄 *Meeting Summary*\n\n${summary ?? ''}$taskText';
    final encoded = Uri.encodeComponent(text);
    final uri = Uri.parse('https://wa.me/?text=$encoded');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open WhatsApp')));
      }
    }
  }

  void _copy(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Copied!'),
        duration: Duration(seconds: 2),
        backgroundColor: Color(0xFF7C6EF7)));
  }

  Color _statusColor(String? status) {
    switch (status) {
      case 'completed': return const Color(0xFF6FCF97);
      case 'in_progress': return const Color(0xFFF7C948);
      default: return const Color(0xFF8888A8);
    }
  }

  String _statusIcon(String? status) {
    switch (status) {
      case 'completed': return '✅';
      case 'in_progress': return '⏳';
      default: return '📋';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0F),
        title: const Text('Meeting Result',
          style: TextStyle(color: Colors.white,
              fontWeight: FontWeight.w700)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(
            icon: const Icon(Icons.share, color: Color(0xFF7C6EF7)),
            onPressed: () => _share(context)),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [

          // ── Summary ──────────────────────────────────────
          if (summary?.isNotEmpty == true) ...[
            _sectionHeader(context, '📄 Summary', summary!),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF13131A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: const Color(0xFF7C6EF7).withOpacity(0.3))),
              child: Text(summary!,
                style: const TextStyle(fontSize: 15,
                    color: Colors.white, height: 1.6))),
            const SizedBox(height: 24),
          ],

          if (keyPoints.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('📌 Key Points',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700,
                  color: Colors.white)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF13131A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: const Color(0xFF4ECDC4).withOpacity(0.3))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: keyPoints.map((point) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• ', style: TextStyle(
                          color: Color(0xFF4ECDC4), fontSize: 16,
                          fontWeight: FontWeight.bold)),
                      Expanded(child: Text(point,
                        style: const TextStyle(fontSize: 14,
                            color: Colors.white, height: 1.5))),
                    ]),
                )).toList())),
            const SizedBox(height: 24),
          ],

          // ── Tasks ─────────────────────────────────────────
          if (tasks.isNotEmpty) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('🎯 Tasks (${tasks.length})',
                  style: const TextStyle(fontSize: 16,
                      fontWeight: FontWeight.w700, color: Colors.white)),
                GestureDetector(
                  onTap: () {
                    final text = tasks.map((t) =>
                      '• ${t['title']} → ${t['assigneeName']}'
                      '${t['dueDate'] != null ? ' (Due: ${t['dueDate']})' : ''}'
                    ).join('\n');
                    _copy(context, text);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7C6EF7).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20)),
                    child: const Row(children: [
                      Icon(Icons.copy, color: Color(0xFF7C6EF7), size: 12),
                      SizedBox(width: 4),
                      Text('Copy all', style: TextStyle(
                          color: Color(0xFF7C6EF7), fontSize: 12)),
                    ]))),
              ]),
            const SizedBox(height: 10),
            ...tasks.map((task) => _taskCard(context, task)),
            const SizedBox(height: 24),
          ],

          // ── Full Transcript ───────────────────────────────
          if (fullText?.isNotEmpty == true) ...[
            _sectionHeader(context, '📝 Full Transcript', fullText!),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF13131A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: Colors.white.withOpacity(0.07))),
              child: Text(fullText!,
                style: TextStyle(fontSize: 14,
                    color: Colors.grey[400], height: 1.6))),
            const SizedBox(height: 24),
          ],

          // ── No content ────────────────────────────────────
          if ((summary == null || summary!.isEmpty) &&
              tasks.isEmpty &&
              (fullText == null || fullText!.isEmpty))
            Center(child: Column(children: [
              const SizedBox(height: 40),
              const Text('🎙️', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 16),
              const Text('No summary available yet',
                style: TextStyle(color: Colors.white, fontSize: 18,
                    fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('The meeting was saved but not yet analyzed',
                style: TextStyle(color: Color(0xFF8888A8))),
            ])),

          const SizedBox(height: 16),

          // ── Share buttons ─────────────────────────────────
          Row(children: [
            Expanded(child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF25D366),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
              icon: const Text('💬', style: TextStyle(fontSize: 16)),
              label: const Text('WhatsApp',
                style: TextStyle(color: Colors.white,
                    fontWeight: FontWeight.w600)),
              onPressed: () => _shareWhatsApp(context))),
            const SizedBox(width: 10),
            Expanded(child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7C6EF7),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12))),
              icon: const Icon(Icons.share, color: Colors.white, size: 16),
              label: const Text('Share',
                style: TextStyle(color: Colors.white,
                    fontWeight: FontWeight.w600)),
              onPressed: () => _share(context))),
          ]),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title, String content) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(fontSize: 16,
            fontWeight: FontWeight.w700, color: Colors.white)),
        GestureDetector(
          onTap: () => _copy(context, content),
          child: Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF7C6EF7).withOpacity(0.15),
              borderRadius: BorderRadius.circular(20)),
            child: const Row(children: [
              Icon(Icons.copy, color: Color(0xFF7C6EF7), size: 12),
              SizedBox(width: 4),
              Text('Copy', style: TextStyle(
                  color: Color(0xFF7C6EF7), fontSize: 12)),
            ]))),
      ]);
  }

  Widget _taskCard(BuildContext context, Map<String, dynamic> task) {
    final status = task['status'] ?? 'pending';
    final statusColor = _statusColor(status);
    final assigneeName = task['assigneeName'] ?? 'Unassigned';
    final dueDate = task['dueDate'];
    final assigneeEmail = task['assigneeEmail'];
    final assigneeWhatsapp = task['assigneeWhatsapp'];

    // Get initials
    final initials = assigneeName.trim().split(' ')
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .take(2).join();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF13131A),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: statusColor.withOpacity(0.3))),
      child: Column(children: [
        // Status color bar
        Container(height: 3,
          decoration: BoxDecoration(
            color: statusColor,
            borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14)))),

        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // Task title + status
              Row(children: [
                Text(_statusIcon(status),
                    style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 8),
                Expanded(child: Text(task['title'] ?? '',
                  style: const TextStyle(fontSize: 14,
                      fontWeight: FontWeight.w700, color: Colors.white))),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20)),
                  child: Text(status.replaceAll('_', ' ').toUpperCase(),
                    style: TextStyle(fontSize: 10,
                        color: statusColor, fontWeight: FontWeight.w600))),
              ]),

              // Description
              if (task['description']?.isNotEmpty == true) ...[
                const SizedBox(height: 8),
                Text(task['description'],
                  style: const TextStyle(fontSize: 13,
                      color: Color(0xFF8888A8), height: 1.5),
                  maxLines: 3, overflow: TextOverflow.ellipsis),
              ],

              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFF1C1C27)),
              const SizedBox(height: 10),

              // Assignee row
              Row(children: [
                // Avatar
                CircleAvatar(
                  radius: 16,
                  backgroundColor: const Color(0xFF7C6EF7).withOpacity(0.2),
                  child: Text(initials,
                    style: const TextStyle(fontSize: 11,
                        color: Color(0xFF7C6EF7),
                        fontWeight: FontWeight.bold))),
                const SizedBox(width: 10),

                // Assignee info
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(assigneeName,
                      style: const TextStyle(fontSize: 13,
                          fontWeight: FontWeight.w600, color: Colors.white)),
                    if (assigneeEmail != null)
                      Text(assigneeEmail,
                        style: const TextStyle(fontSize: 11,
                            color: Color(0xFF8888A8))),
                  ])),

                // Due date
                if (dueDate != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7C948).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: const Color(0xFFF7C948).withOpacity(0.3))),
                    child: Column(children: [
                      const Text('Due', style: TextStyle(
                          fontSize: 9, color: Color(0xFFF7C948))),
                      Text(dueDate, style: const TextStyle(
                          fontSize: 11, color: Color(0xFFF7C948),
                          fontWeight: FontWeight.w600)),
                    ])),
              ]),

              // WhatsApp remind button
              if (assigneeWhatsapp != null) ...[
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () async {
                    final cleaned = assigneeWhatsapp
                        .replaceAll(RegExp(r'[\s\-\(\)\+]'), '');
                    final msg = Uri.encodeComponent(
                      '🎯 *Task Reminder*\n\n'
                      '*Task:* ${task['title']}\n'
                      '${task['description'] != null ? '*Details:* ${task['description']}\n' : ''}'
                      '${dueDate != null ? '*Due:* $dueDate' : ''}'
                    );
                    final uri = Uri.parse(
                        'https://wa.me/$cleaned?text=$msg');
                    try {
                      await launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                    } catch (_) {}
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF25D366).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: const Color(0xFF25D366).withOpacity(0.3))),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('💬', style: TextStyle(fontSize: 14)),
                        SizedBox(width: 6),
                        Text('Send WhatsApp Reminder',
                          style: TextStyle(fontSize: 12,
                              color: Color(0xFF25D366),
                              fontWeight: FontWeight.w600)),
                      ]))),
              ],
            ])),
      ]));
  }
}