import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';

class TasksPage extends StatefulWidget {
  final String projectId;
  final String projectName;
  final Color projectColor;

  const TasksPage({
    super.key,
    required this.projectId,
    required this.projectName,
    required this.projectColor,
  });

  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  List<Map<String, dynamic>> _tasks = [];
  bool _loading = true;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    setState(() => _loading = true);
    try {
      final res = await ApiService.dio
          .get('/api/tasks?projectId=${widget.projectId}');
      setState(() {
        _tasks = List<Map<String, dynamic>>.from(res.data);
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
    }
  }

  Future<void> _updateStatus(String taskId, String status) async {
    try {
      await ApiService.dio.patch('/api/tasks',
          data: {'taskId': taskId, 'status': status});
      await _loadTasks();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _sendReminder(Map<String, dynamic> task) async {
    try {
      final res = await ApiService.dio.post('/api/tasks/remind',
          data: {'taskId': task['id']});

      final whatsappLink = res.data['whatsappLink'];
      if (whatsappLink != null) {
        final uri = Uri.parse(whatsappLink);
        try {
          await launchUrl(uri,
              mode: LaunchMode.externalNonBrowserApplication);
        } catch (_) {
          await launchUrl(uri, mode: LaunchMode.platformDefault);
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.data['emailSent'] == true
              ? '✅ Reminder sent via email & WhatsApp'
              : '✅ WhatsApp reminder sent'),
          backgroundColor: const Color(0xFF7C6EF7),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')));
    }
  }

  List<Map<String, dynamic>> get _filteredTasks {
    if (_filter == 'all') return _tasks;
    return _tasks.where((t) => t['status'] == _filter).toList();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'completed': return const Color(0xFF6FCF97);
      case 'in_progress': return const Color(0xFFF7C948);
      default: return const Color(0xFF8888A8);
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'completed': return '✅ Done';
      case 'in_progress': return '⏳ In Progress';
      default: return '📋 Pending';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0F),
        title: Column(crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tasks', style: TextStyle(color: Colors.white,
                fontWeight: FontWeight.w800, fontSize: 18)),
            Text(widget.projectName, style: const TextStyle(
                color: Color(0xFF8888A8), fontSize: 12)),
          ]),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF7C6EF7)),
            onPressed: _loadTasks,
          ),
        ],
      ),
      body: Column(children: [
        // Stats bar
        Container(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            _statChip('All', _tasks.length, 'all'),
            const SizedBox(width: 8),
            _statChip('Pending',
                _tasks.where((t) => t['status'] == 'pending').length,
                'pending'),
            const SizedBox(width: 8),
            _statChip('In Progress',
                _tasks.where((t) => t['status'] == 'in_progress').length,
                'in_progress'),
            const SizedBox(width: 8),
            _statChip('Done',
                _tasks.where((t) => t['status'] == 'completed').length,
                'completed'),
          ]),
        ),

        // Tasks list
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(
                  color: Color(0xFF7C6EF7)))
              : _filteredTasks.isEmpty
                  ? Center(child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('🎯', style: TextStyle(fontSize: 48)),
                        const SizedBox(height: 16),
                        Text(_filter == 'all'
                            ? 'No tasks yet'
                            : 'No ${_filter} tasks',
                          style: const TextStyle(color: Colors.white,
                              fontSize: 18, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        const Text('Tasks are auto-extracted from recordings',
                          style: TextStyle(color: Color(0xFF8888A8),
                              fontSize: 13),
                          textAlign: TextAlign.center),
                      ]))
                  : RefreshIndicator(
                      onRefresh: _loadTasks,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        itemCount: _filteredTasks.length,
                        itemBuilder: (_, i) => _taskCard(_filteredTasks[i]),
                      )),
        ),
      ]),
    );
  }

  Widget _statChip(String label, int count, String filter) {
    final isActive = _filter == filter;
    return GestureDetector(
      onTap: () => setState(() => _filter = filter),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isActive
              ? widget.projectColor.withOpacity(0.2)
              : const Color(0xFF13131A),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isActive
                ? widget.projectColor
                : Colors.white.withOpacity(0.07)),
        ),
        child: Text('$label ($count)',
          style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.w600,
            color: isActive ? widget.projectColor
                : const Color(0xFF8888A8))),
      ),
    );
  }

  Widget _taskCard(Map<String, dynamic> task) {
    final status = task['status'] ?? 'pending';
    final dueDate = task['dueDate'];

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF13131A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Column(children: [
        // Color indicator
        Container(height: 3,
          decoration: BoxDecoration(
            color: _statusColor(status),
            borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16)))),

        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(child: Text(task['title'],
                  style: const TextStyle(fontSize: 15,
                      fontWeight: FontWeight.w700, color: Colors.white))),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _statusColor(status).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20)),
                  child: Text(_statusLabel(status),
                    style: TextStyle(fontSize: 11,
                        color: _statusColor(status),
                        fontWeight: FontWeight.w600))),
              ]),

              if (task['description']?.isNotEmpty == true) ...[
                const SizedBox(height: 8),
                Text(task['description'],
                  style: const TextStyle(fontSize: 13,
                      color: Color(0xFF8888A8)),
                  maxLines: 3, overflow: TextOverflow.ellipsis),
              ],

              const SizedBox(height: 12),

              // Assignee + due date row
              Row(children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: widget.projectColor.withOpacity(0.2),
                  child: Text(
                    (task['assigneeName'] as String? ?? 'U')
                        .split(' ').map((w) => w.isNotEmpty
                        ? w[0].toUpperCase() : '').take(2).join(),
                    style: TextStyle(fontSize: 10,
                        color: widget.projectColor,
                        fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 8),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(task['assigneeName'] ?? 'Unassigned',
                      style: const TextStyle(fontSize: 13,
                          color: Colors.white,
                          fontWeight: FontWeight.w500)),
                    if (task['assigneeEmail'] != null)
                      Text(task['assigneeEmail'],
                        style: const TextStyle(fontSize: 11,
                            color: Color(0xFF8888A8))),
                  ])),
                if (dueDate != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7C948).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: const Color(0xFFF7C948).withOpacity(0.3))),
                    child: Text('📅 $dueDate',
                      style: const TextStyle(fontSize: 11,
                          color: Color(0xFFF7C948)))),
              ]),

              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFF1C1C27)),
              const SizedBox(height: 10),

              // Action buttons
              Row(children: [
                // Status dropdown
                Expanded(child: GestureDetector(
                  onTap: () => _showStatusPicker(task),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1C27),
                      borderRadius: BorderRadius.circular(10)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.edit_outlined,
                            size: 14, color: Color(0xFF8888A8)),
                        const SizedBox(width: 4),
                        const Text('Update Status',
                          style: TextStyle(fontSize: 12,
                              color: Color(0xFF8888A8))),
                      ])))),
                const SizedBox(width: 8),
                // Remind button
                GestureDetector(
                  onTap: () => _sendReminder(task),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: widget.projectColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: widget.projectColor.withOpacity(0.3))),
                    child: Row(children: [
                      Icon(Icons.notifications_outlined,
                          size: 14, color: widget.projectColor),
                      const SizedBox(width: 4),
                      Text('Remind',
                        style: TextStyle(fontSize: 12,
                            color: widget.projectColor,
                            fontWeight: FontWeight.w600)),
                    ]))),
              ]),
            ]),
        ),
      ]),
    );
  }

  void _showStatusPicker(Map<String, dynamic> task) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF13131A),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Update Task Status',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700,
                color: Colors.white)),
          const SizedBox(height: 16),
          _statusOption(task, 'pending', '📋 Pending',
              const Color(0xFF8888A8)),
          _statusOption(task, 'in_progress', '⏳ In Progress',
              const Color(0xFFF7C948)),
          _statusOption(task, 'completed', '✅ Completed',
              const Color(0xFF6FCF97)),
        ]),
      ),
    );
  }

  Widget _statusOption(Map<String, dynamic> task, String status,
      String label, Color color) {
    final isCurrent = task['status'] == status;
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        _updateStatus(task['id'], status);
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isCurrent ? color.withOpacity(0.15) : const Color(0xFF1C1C27),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isCurrent ? color : Colors.transparent)),
        child: Row(children: [
          Text(label, style: TextStyle(color: isCurrent ? color : Colors.white,
              fontWeight: FontWeight.w600, fontSize: 14)),
          const Spacer(),
          if (isCurrent)
            Icon(Icons.check_circle, color: color, size: 18),
        ])),
    );
  }
}