import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/project_api_service.dart';
import 'projects_tab.dart';

class ScheduleMeetingPage extends StatefulWidget {
  final Project project;
  const ScheduleMeetingPage({super.key, required this.project});

  @override
  State<ScheduleMeetingPage> createState() => _ScheduleMeetingPageState();
}

class _ScheduleMeetingPageState extends State<ScheduleMeetingPage> {
  final _titleCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now().add(const Duration(hours: 1));
  bool _loading = false;
  bool _scheduled = false;
  String? _meetLink;
  List<Map<String, dynamic>> _upcoming = [];

  @override
  void initState() {
    super.initState();
    _loadUpcoming();
  }

  Future<void> _loadUpcoming() async {
    try {
      final meetings =
      await ProjectApiService.getScheduledMeetings(widget.project.id);
      setState(() => _upcoming = meetings);
    } catch (_) {}
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(primary: Color(0xFF7C6EF7)),
        ),
        child: child!,
      ),
    );
    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDate),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(primary: Color(0xFF7C6EF7)),
        ),
        child: child!,
      ),
    );
    if (time == null) return;

    setState(() {
      _selectedDate = DateTime(
          date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _schedule() async {
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a meeting title')));
      return;
    }

    setState(() => _loading = true);
    try {
      final result = await ProjectApiService.scheduleMeeting(
          widget.project.id, _titleCtrl.text.trim(), _selectedDate);

      setState(() {
        _loading = false;
        _scheduled = true;
        _meetLink = result['meetLink'];
      });

      await _loadUpcoming();
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    }
  }

  String _formatDate(String iso) {
    final d = DateTime.parse(iso);
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'];
    final h = d.hour > 12 ? d.hour - 12 : d.hour == 0 ? 12 : d.hour;
    final m = d.minute.toString().padLeft(2, '0');
    final ampm = d.hour >= 12 ? 'PM' : 'AM';
    return '${months[d.month-1]} ${d.day}, ${d.year} at $h:$m $ampm';
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.project;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0F),
        title: Text('Schedule Meeting',
            style: const TextStyle(color: Colors.white,
                fontWeight: FontWeight.w700)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // Success state
            if (_scheduled && _meetLink != null) ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF6FCF97).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: const Color(0xFF6FCF97).withOpacity(0.4)),
                ),
                child: Column(children: [
                  const Text('✅ Meeting Scheduled!',
                      style: TextStyle(fontSize: 16,
                          fontWeight: FontWeight.w700, color: Colors.white)),
                  const SizedBox(height: 8),
                  const Text('All members have been notified via email and push notification.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF8888A8)),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7C6EF7),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.video_call, color: Colors.white),
                      label: const Text('Join Now',
                          style: TextStyle(color: Colors.white,
                              fontWeight: FontWeight.w700)),
                      onPressed: () async {
                        final uri = Uri.parse(_meetLink!);
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri,
                              mode: LaunchMode.externalApplication);
                        }
                      },
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 24),
            ],

            // Schedule form
            const Text('📅 New Meeting',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700,
                    color: Colors.white)),
            const SizedBox(height: 12),

            // Title
            TextField(
              controller: _titleCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Meeting title...',
                hintStyle: const TextStyle(color: Color(0xFF8888A8)),
                prefixIcon: const Icon(Icons.title,
                    color: Color(0xFF8888A8)),
                filled: true, fillColor: const Color(0xFF13131A),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),

            // Date/time picker
            GestureDetector(
              onTap: _pickDateTime,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF13131A),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.07)),
                ),
                child: Row(children: [
                  const Icon(Icons.calendar_today,
                      color: Color(0xFF7C6EF7), size: 20),
                  const SizedBox(width: 12),
                  Column(crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Scheduled time',
                            style: TextStyle(fontSize: 11,
                                color: Color(0xFF8888A8))),
                        Text(_formatDate(_selectedDate.toIso8601String()),
                            style: const TextStyle(fontSize: 14,
                                color: Colors.white, fontWeight: FontWeight.w500)),
                      ]),
                  const Spacer(),
                  const Icon(Icons.chevron_right,
                      color: Color(0xFF8888A8)),
                ]),
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C6EF7),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _loading ? null : _schedule,
                child: _loading
                    ? const SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                    : const Text('Schedule & Notify Members',
                    style: TextStyle(color: Colors.white,
                        fontWeight: FontWeight.w700, fontSize: 15)),
              ),
            ),

            const SizedBox(height: 28),

            // Upcoming meetings list
            if (_upcoming.isNotEmpty) ...[
              const Text('Upcoming Meetings',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700,
                      color: Colors.white)),
              const SizedBox(height: 12),
              ..._upcoming.map((m) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF13131A),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.07)),
                ),
                child: Row(children: [
                  Container(
                    width: 42, height: 42,
                    decoration: BoxDecoration(
                      color: p.color.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.video_call,
                        color: Color(0xFF7C6EF7), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m['title'],
                          style: const TextStyle(fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                      Text(_formatDate(m['scheduledAt']),
                          style: const TextStyle(fontSize: 12,
                              color: Color(0xFF8888A8))),
                    ],
                  )),
                  GestureDetector(
                    onTap: () async {
                      final uri = Uri.parse(m['meetLink']);
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri,
                            mode: LaunchMode.externalApplication);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF7C6EF7).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text('Join',
                          style: TextStyle(color: Color(0xFF7C6EF7),
                              fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ]),
              )),
            ],
          ],
        ),
      ),
    );
  }
}