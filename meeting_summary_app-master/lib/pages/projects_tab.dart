import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/storage_service.dart';
import '../services/auth_service.dart';
import '../services/project_api_service.dart';
import 'invite_members_page.dart';
import 'schedule_meeting_page.dart';
import 'join_project_page.dart';
import 'tasks_page.dart';

// ─── Member Model ─────────────────────────────────────────
class Member {
  final String id;
  final String name;
  final String whatsapp;
  final int colorValue;
  final String role; // ← ADD THIS

  Member({
    required this.id,
    required this.name,
    required this.whatsapp,
    required this.colorValue,
    this.role = 'MEMBER', // ← ADD THIS
  });

  Color get color => Color(colorValue);
    bool get isAdmin => role.toUpperCase() == 'ADMIN';
    String get initials => name.trim().split(' ')
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .take(2)
        .join();

  // update toJson:
  Map<String, dynamic> toJson() => {
    'id': id, 'name': name,
    'whatsapp': whatsapp, 'colorValue': colorValue,
    'role': role,
  };

  // update fromJson:
  factory Member.fromJson(Map<String, dynamic> j) => Member(
    id: j['id'], name: j['name'],
    whatsapp: j['whatsapp'] ?? '',
    colorValue: j['colorValue'] ?? 0xFF7C6EF7,
    role: j['role'] ?? 'MEMBER',
  );
}

// ─── MeetingRecord Model ──────────────────────────────────
class MeetingRecord {
  final String id;
  final String title;
  final DateTime date;
  final int durationMinutes;
  final String audioPath;
  String? summary;
  String? fullText;

  MeetingRecord({
    required this.id,
    required this.title,
    required this.date,
    required this.durationMinutes,
    required this.audioPath,
    this.summary,
    this.fullText,
  });

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'date': date.toIso8601String(),
    'durationMinutes': durationMinutes, 'audioPath': audioPath,
    'summary': summary, 'fullText': fullText,
  };

  factory MeetingRecord.fromJson(Map<String, dynamic> j) => MeetingRecord(
    id: j['id'] ?? '',
    title: j['title'] ?? 'Meeting',
    date: j['createdAt'] != null
        ? DateTime.parse(j['createdAt'])       // ← server uses createdAt
        : j['date'] != null
            ? DateTime.parse(j['date'])
            : DateTime.now(),
    durationMinutes: j['durationMinutes'] ?? 0,
    audioPath: j['audioUrl'] ?? j['audioPath'] ?? '',  // ← server uses audioUrl
    summary: j['summary'],
    fullText: j['transcription'] ?? j['fullText'],     // ← server uses transcription
  );
}

// ─── Project Model ────────────────────────────────────────
class Project {
  final String id;
  String name;
  String emoji;
  int colorValue;
  List<MeetingRecord> meetings;
  List<Member> members;
  final DateTime createdAt;

  Project({
    required this.id,
    required this.name,
    required this.emoji,
    required this.colorValue,
    required this.meetings,
    List<Member>? members,
    required this.createdAt,
  }) : members = members ?? [];

  Color get color => Color(colorValue);

  String get lastMeetingLabel {
    if (meetings.isEmpty) return 'No meetings yet';
    final latest = meetings.map((m) => m.date)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    final diff = DateTime.now().difference(latest);
    if (diff.inDays == 0) return 'Last meeting today';
    if (diff.inDays == 1) return 'Last meeting yesterday';
    return 'Last meeting ${diff.inDays} days ago';
  }

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'emoji': emoji,
    'colorValue': colorValue.toString(),
    'meetings': meetings.map((m) => m.toJson()).toList(),
    'members': members.map((m) => m.toJson()).toList(),
    'createdAt': createdAt.toIso8601String(),
  };

  factory Project.fromJson(Map<String, dynamic> j) => Project(
    id: j['id'],
    name: j['name'],
    emoji: j['emoji'] ?? '🚀',
    colorValue: int.tryParse(j['colorValue']?.toString() ?? '') ?? 0xFF7C6EF7,
    createdAt: DateTime.parse(j['createdAt']),
    meetings: ((j['meetings'] ?? []) as List)
        .map((m) => MeetingRecord.fromJson(Map<String, dynamic>.from(m))).toList(),
    members: ((j['members'] ?? []) as List)
        .map((m) => Member.fromJson(Map<String, dynamic>.from(m))).toList(),
  );

  factory Project.fromServerJson(Map<String, dynamic> j) => Project(
    id: j['id'],
    name: j['name'],
    emoji: j['emoji'] ?? '🚀',
    colorValue: () {
      final cv = j['colorValue'];
      if (cv is int) return cv;
      if (cv is String) return int.tryParse(cv) ?? 0xFF7C6EF7;
      return 0xFF7C6EF7;
    }(),
    createdAt: DateTime.parse(j['createdAt']),
    meetings: ((j['meetings'] ?? []) as List)
        .map((m) => MeetingRecord.fromJson(Map<String, dynamic>.from(m)))
        .toList(),
    members: List<Member>.from(((j['members'] ?? []) as List).map((m) {
      final user = m['user'] != null
          ? Map<String, dynamic>.from(m['user']) : <String, dynamic>{};
      return Member(
        id: m['userId']?.toString() ?? '',
        name: user['name']?.toString() ?? '',
        whatsapp: m['whatsapp']?.toString() ?? '',
        colorValue: 0xFF7C6EF7,
        role: m['role']?.toString() ?? 'MEMBER',
      );
    })),
  );
}

// ─── Global Project Store ─────────────────────────────────
class ProjectStore {
  static List<Project> projects = [];

  static Future<void> load() async {
    final raw = await StorageService.loadProjects();
    projects = raw.map((e) => Project.fromServerJson(e)).toList();
  }

  static Future<void> save() async {
    await StorageService.saveProjects(
        projects.map((p) => p.toJson()).toList());
  }

  static Future<void> addProject(Project p) async {
    projects.add(p); await save();
  }

  static Future<void> deleteProject(String id) async {
    projects.removeWhere((p) => p.id == id); await save();
  }

  static Future<void> addMeetingToProject(
      String projectId, MeetingRecord meeting) async {
    final p = projects.firstWhere((p) => p.id == projectId);
    p.meetings.add(meeting); await save();
  }

  static Future<void> updateMeetingSummary(
      String projectId, String meetingId, String summary, String fullText) async {
    final p = projects.firstWhere((p) => p.id == projectId);
    final m = p.meetings.firstWhere((m) => m.id == meetingId);
    m.summary = summary; m.fullText = fullText; await save();
  }

  static Future<void> deleteMeeting(String projectId, String meetingId) async {
    final p = projects.firstWhere((p) => p.id == projectId);
    p.meetings.removeWhere((m) => m.id == meetingId); await save();
  }

  static Future<void> addMember(String projectId, Member member) async {
    final p = projects.firstWhere((p) => p.id == projectId);
    p.members.add(member); await save();
  }

  static Future<void> deleteMember(String projectId, String memberId) async {
    final p = projects.firstWhere((p) => p.id == projectId);
    p.members.removeWhere((m) => m.id == memberId); await save();
  }
}

// ─── ProjectsTab ──────────────────────────────────────────
class ProjectsTab extends StatefulWidget {
  final VoidCallback onRecordTap;
  const ProjectsTab({super.key, required this.onRecordTap});

  @override
  State<ProjectsTab> createState() => _ProjectsTabState();
}

class _ProjectsTabState extends State<ProjectsTab> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      if (AuthService.isLoggedIn) {
        final serverProjects = await ProjectApiService.fetchProjects();
        ProjectStore.projects = serverProjects;
        await ProjectStore.save(); // cache locally
      } else {
        await ProjectStore.load();
      }
    } catch (e) {
      print('Load error: $e');
      await ProjectStore.load(); // fallback to cache
    }
    setState(() => _loading = false);
  }

  List<Project> get _filtered => _searchQuery.isEmpty
      ? ProjectStore.projects
      : ProjectStore.projects.where((p) =>
  p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
      p.meetings.any((m) =>
          m.title.toLowerCase().contains(_searchQuery.toLowerCase()))).toList();

  int get _totalMeetings =>
      ProjectStore.projects.fold(0, (s, p) => s + p.meetings.length);

  int get _totalMinutes => ProjectStore.projects.fold(0,
          (s, p) => s + p.meetings.fold(0, (a, m) => a + m.durationMinutes));

  void _addProject() {
    final nameController = TextEditingController();
    final emojis = ['🚀','🎯','💼','⚡','🔬','🎨','📊','🌍','🛠️','🎵'];
    String selectedEmoji = '🚀';
    final colors = [
      0xFF7C6EF7, 0xFFE8625A, 0xFF4ECDC4,
      0xFFF7C948, 0xFF56CCF2, 0xFF6FCF97,
    ];
    int selectedColor = colors[0];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF13131A),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(24, 24, 24,
              MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('New Project', style: TextStyle(fontSize: 20,
                    fontWeight: FontWeight.w800, color: Colors.white)),
                const SizedBox(height: 20),
                const Text('Pick an icon',
                    style: TextStyle(fontSize: 13, color: Color(0xFF8888A8))),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8,
                    children: emojis.map((e) => GestureDetector(
                      onTap: () => setModal(() => selectedEmoji = e),
                      child: Container(width: 44, height: 44,
                          decoration: BoxDecoration(
                            color: selectedEmoji == e
                                ? Color(selectedColor).withOpacity(0.2)
                                : const Color(0xFF1C1C27),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: selectedEmoji == e
                                ? Color(selectedColor) : Colors.transparent),
                          ),
                          child: Center(child: Text(e,
                              style: const TextStyle(fontSize: 20)))),
                    )).toList()),
                const SizedBox(height: 16),
                const Text('Pick a color',
                    style: TextStyle(fontSize: 13, color: Color(0xFF8888A8))),
                const SizedBox(height: 10),
                Row(children: colors.map((c) => GestureDetector(
                  onTap: () => setModal(() => selectedColor = c),
                  child: Container(width: 32, height: 32,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(color: Color(c),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: selectedColor == c
                                  ? Colors.white : Colors.transparent, width: 2))),
                )).toList()),
                const SizedBox(height: 16),
                TextField(controller: nameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(hintText: 'Project name...',
                        hintStyle: const TextStyle(color: Color(0xFF8888A8)),
                        filled: true, fillColor: const Color(0xFF1C1C27),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none))),
                const SizedBox(height: 20),
                SizedBox(width: double.infinity,
                    child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF7C6EF7),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12))),
                        onPressed: () async {
                          if (nameController.text.trim().isEmpty) return;
                          try {
                            if (AuthService.isLoggedIn) {
                              // Create on server
                              final p = await ProjectApiService.createProject(
                                nameController.text.trim(),
                                selectedEmoji,
                                selectedColor,
                              );
                              ProjectStore.projects.insert(0, p);
                              await ProjectStore.save();
                            } else {
                              final p = Project(
                                id: DateTime.now().millisecondsSinceEpoch.toString(),
                                name: nameController.text.trim(),
                                emoji: selectedEmoji,
                                colorValue: selectedColor,
                                meetings: [],
                                createdAt: DateTime.now(),
                              );
                              await ProjectStore.addProject(p);
                            }
                            setState(() {});
                            Navigator.pop(ctx);
                          } catch (e) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error: $e')));
                          }
                        },
                        child: const Text('Create Project',
                            style: TextStyle(fontWeight: FontWeight.w700,
                                fontSize: 15, color: Colors.white)))),
              ]),
        ),
      ),
    );
  }

  void _deleteProject(Project p) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF13131A),
        title: const Text('Delete Project',
            style: TextStyle(color: Colors.white)),
        content: Text('Delete "${p.name}" and all its data?',
            style: const TextStyle(color: Color(0xFF8888A8))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete',
                  style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm == true) {
      try {
        if (AuthService.isLoggedIn) {
          await ProjectApiService.deleteProject(p.id);
        }
        await ProjectStore.deleteProject(p.id);
        setState(() {});
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFF7C6EF7)));
    }

    return SafeArea(
      child: Column(children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Projects', style: TextStyle(fontSize: 28,
                    fontWeight: FontWeight.w800, color: Colors.white,
                    letterSpacing: -0.5)),
                Text('${ProjectStore.projects.length} active · $_totalMeetings recordings',
                    style: const TextStyle(fontSize: 13,
                        color: Color(0xFF8888A8))),
              ]),
              CircleAvatar(
                radius: 20, backgroundColor: const Color(0xFF7C6EF7),
                child: Text(
                    AuthService.currentUser?.name.isNotEmpty == true
                        ? AuthService.currentUser!.name[0].toUpperCase() : 'U',
                    style: const TextStyle(color: Colors.white,
                        fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Search
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _searchQuery = v),
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search meetings or projects...',
              hintStyle: const TextStyle(color: Color(0xFF8888A8), fontSize: 14),
              prefixIcon: const Icon(Icons.search,
                  color: Color(0xFF8888A8), size: 18),
              filled: true, fillColor: const Color(0xFF13131A),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.07))),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.white.withOpacity(0.07))),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                      color: Color(0xFF7C6EF7), width: 1)),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Stats
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            _StatCard(value: '${ProjectStore.projects.length}',
                label: 'Projects'),
            const SizedBox(width: 10),
            _StatCard(value: '$_totalMeetings', label: 'Meetings'),
            const SizedBox(width: 10),
            _StatCard(
                value: '${_totalMinutes ~/ 60}h ${_totalMinutes % 60}m',
                label: 'Recorded'),
          ]),
        ),
        const SizedBox(height: 20),

        // Section label
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Your Projects', style: TextStyle(fontSize: 16,
                  fontWeight: FontWeight.w700, color: Colors.white)),
              Row(children: [
                GestureDetector(
                  onTap: () async {
                    await Navigator.push(context, MaterialPageRoute(
                        builder: (_) => JoinProjectPage(onJoined: () {})));
                    // ← runs AFTER the page is popped, widget is back in tree
                    await _loadData();
                  },
                  child: const Text('🔑 Join', style: TextStyle(fontSize: 13,
                      color: Color(0xFF4ECDC4),
                      fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 14),
                GestureDetector(
                  onTap: _addProject,
                  child: const Text('+ New', style: TextStyle(fontSize: 13,
                      color: Color(0xFF7C6EF7),
                      fontWeight: FontWeight.w600)),
                ),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Projects list
        Expanded(
          child: ProjectStore.projects.isEmpty
              ? Center(child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('📁', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 16),
                const Text('No projects yet',
                    style: TextStyle(color: Colors.white,
                        fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                const Text('Create a project to organize your meetings',
                    style: TextStyle(color: Color(0xFF8888A8),
                        fontSize: 13), textAlign: TextAlign.center),
                const SizedBox(height: 24),
                ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7C6EF7),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12)),
                    onPressed: _addProject,
                    child: const Text('Create First Project',
                        style: TextStyle(color: Colors.white,
                            fontWeight: FontWeight.w600))),
              ]))
              : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  children: [
                    ..._filtered.map((p) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _ProjectCard(
                          project: p,
                          onRecordTap: widget.onRecordTap,
                          onDelete: () => _deleteProject(p),
                          onChanged: () => setState(() {})),
                    )),
                    GestureDetector(
                        onTap: _addProject,
                        child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                                border: Border.all(
                                    color: const Color(0xFF7C6EF7).withOpacity(0.3),
                                    width: 1.5),
                                borderRadius: BorderRadius.circular(18)),
                            child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add,
                                      color: Color(0xFF7C6EF7), size: 20),
                                  SizedBox(width: 8),
                                  Text('New Project', style: TextStyle(
                                      color: Color(0xFF7C6EF7),
                                      fontWeight: FontWeight.w600)),
                                ]))),
                  ])),
        ),
      ]),
    );
  }
}

// ─── Stat Card ────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  const _StatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
            color: const Color(0xFF13131A),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.07))),
        child: Column(children: [
          ShaderMask(
              shaderCallback: (b) => const LinearGradient(
                  colors: [Color(0xFF7C6EF7), Color(0xFFB09FFF)]).createShader(b),
              child: Text(value, style: const TextStyle(fontSize: 20,
                  fontWeight: FontWeight.w800, color: Colors.white))),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 10,
              color: Color(0xFF8888A8), letterSpacing: 0.5)),
        ]),
      ),
    );
  }
}

// ─── Project Card ─────────────────────────────────────────
class _ProjectCard extends StatefulWidget {
  final Project project;
  final VoidCallback onRecordTap;
  final VoidCallback onDelete;
  final VoidCallback onChanged;

  const _ProjectCard({
    required this.project,
    required this.onRecordTap,
    required this.onDelete,
    required this.onChanged,
  });

  @override
  State<_ProjectCard> createState() => _ProjectCardState();
}

class _ProjectCardState extends State<_ProjectCard>
    with SingleTickerProviderStateMixin {
  bool _expanded = false;
  late AnimationController _ctrl;
  late Animation<double> _anim;

  final List<int> _memberColors = [
    0xFF7C6EF7, 0xFFE8625A, 0xFF4ECDC4,
    0xFFF7C948, 0xFF56CCF2, 0xFF6FCF97,
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 280));
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    _expanded ? _ctrl.forward() : _ctrl.reverse();
  }

  bool _isCurrentUserAdmin(Project p) {
    final currentUserId = AuthService.currentUser?.id ?? '';
    return p.members.any((m) => m.id == currentUserId && m.isAdmin);
  }

  String _formatDate(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'];
    final h = d.hour > 12 ? d.hour - 12 : d.hour == 0 ? 12 : d.hour;
    final m = d.minute.toString().padLeft(2, '0');
    final ampm = d.hour >= 12 ? 'PM' : 'AM';
    return '${months[d.month - 1]} ${d.day}, ${d.year} · $h:$m $ampm';
  }

  void _deleteMeeting(MeetingRecord m) async {
    await ProjectStore.deleteMeeting(widget.project.id, m.id);
    setState(() {});
    widget.onChanged();
  }

  Future<void> _openWhatsApp(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[\s\-\(\)\+]'), '');
    final url = Uri.parse('https://wa.me/$cleaned');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Could not open WhatsApp for $phone')));
      }
    }
  }

  void _showAddMemberSheet(BuildContext context, Project p) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController(text: '+91 ');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF13131A),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24,
            MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                CircleAvatar(radius: 18, backgroundColor: p.color,
                    child: Text(p.emoji,
                        style: const TextStyle(fontSize: 16))),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Add Member', style: TextStyle(fontSize: 20,
                      fontWeight: FontWeight.w800, color: Colors.white)),
                  Text(p.name, style: const TextStyle(fontSize: 12,
                      color: Color(0xFF8888A8))),
                ]),
              ]),
              const SizedBox(height: 20),
              TextField(controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(hintText: 'Full name',
                      hintStyle: const TextStyle(color: Color(0xFF8888A8)),
                      prefixIcon: const Icon(Icons.person_outline,
                          color: Color(0xFF8888A8)),
                      filled: true, fillColor: const Color(0xFF1C1C27),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none))),
              const SizedBox(height: 12),
              TextField(controller: phoneCtrl,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                      hintText: 'WhatsApp number (+91 9876543210)',
                      hintStyle: const TextStyle(color: Color(0xFF8888A8)),
                      prefixIcon: const Icon(Icons.phone_outlined,
                          color: Color(0xFF8888A8)),
                      filled: true, fillColor: const Color(0xFF1C1C27),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none))),
              const SizedBox(height: 20),
              SizedBox(width: double.infinity,
                  child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7C6EF7),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12))),
                      onPressed: () async {
                        if (nameCtrl.text.trim().isEmpty ||
                            phoneCtrl.text.trim().isEmpty) return;
                        final color = _memberColors[
                        p.members.length % _memberColors.length];
                        final member = Member(
                            id: DateTime.now().millisecondsSinceEpoch.toString(),
                            name: nameCtrl.text.trim(),
                            whatsapp: phoneCtrl.text.trim(),
                            colorValue: color);
                        await ProjectStore.addMember(p.id, member);
                        setState(() {});
                        widget.onChanged();
                        Navigator.pop(ctx);
                      },
                      child: const Text('Add Member',
                          style: TextStyle(color: Colors.white,
                              fontWeight: FontWeight.w700, fontSize: 15)))),
            ]),
      ),
    );
  }

  void _showMembersSheet(BuildContext context, Project p) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF13131A),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (_, scrollCtrl) => Column(children: [
            Container(margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40, height: 4,
                decoration: BoxDecoration(color: const Color(0xFF3A3A4A),
                    borderRadius: BorderRadius.circular(2))),
            Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Text(p.emoji,
                                  style: const TextStyle(fontSize: 18)),
                              const SizedBox(width: 8),
                              Text(p.name, style: const TextStyle(fontSize: 18,
                                  fontWeight: FontWeight.w800, color: Colors.white)),
                            ]),
                            Text('${p.members.length} members',
                                style: const TextStyle(fontSize: 12,
                                    color: Color(0xFF8888A8))),
                          ]),
                      GestureDetector(
                          onTap: () {
                            Navigator.pop(ctx);
                            _showAddMemberSheet(context, p);
                          },
                          child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                  color: p.color.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(20)),
                              child: Row(children: [
                                Icon(Icons.add, color: p.color, size: 14),
                                const SizedBox(width: 4),
                                Text('Add', style: TextStyle(color: p.color,
                                    fontWeight: FontWeight.w600, fontSize: 13)),
                              ]))),
                    ])),
            const Divider(height: 1, color: Color(0xFF1C1C27)),
            const SizedBox(height: 8),
            Expanded(
              child: p.members.isEmpty
                  ? Center(child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('👥', style: TextStyle(fontSize: 40)),
                    const SizedBox(height: 12),
                    const Text('No members yet',
                        style: TextStyle(color: Colors.white,
                            fontSize: 16, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    const Text('Add members to collaborate',
                        style: TextStyle(color: Color(0xFF8888A8))),
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                            backgroundColor: p.color,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12)),
                        icon: const Icon(Icons.person_add,
                            color: Colors.white, size: 16),
                        label: const Text('Add First Member',
                            style: TextStyle(color: Colors.white)),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _showAddMemberSheet(context, p);
                        }),
                  ]))
                  : ListView.builder(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: p.members.length,
                  itemBuilder: (_, i) {
                    final m = p.members[i];
                    return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                            color: const Color(0xFF1C1C27),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: m.color.withOpacity(0.2))),
                        child: Row(children: [
                          CircleAvatar(radius: 22,
                              backgroundColor: m.color,
                              child: Text(m.initials,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14))),
                          const SizedBox(width: 14),
                          Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.name, style: const TextStyle(
                                    fontSize: 14, fontWeight: FontWeight.w600,
                                    color: Colors.white)),
                                const SizedBox(height: 2),
                                Row(children: [
                                  const Icon(Icons.phone, size: 11,
                                      color: Color(0xFF8888A8)),
                                  const SizedBox(width: 4),
                                  Text(m.whatsapp, style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF8888A8))),
                                ]),
                              ])),
                          GestureDetector(
                              onTap: () => _openWhatsApp(m.whatsapp),
                              child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                      color: const Color(0xFF25D366)
                                          .withOpacity(0.15),
                                      borderRadius: BorderRadius.circular(20)),
                                  child: const Row(children: [
                                    Text('💬',
                                        style: TextStyle(fontSize: 14)),
                                    SizedBox(width: 4),
                                    Text('Chat', style: TextStyle(
                                        color: Color(0xFF25D366),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600)),
                                  ]))),
                          const SizedBox(width: 8),
                          GestureDetector(
                              onTap: () async {
                                await ProjectStore.deleteMember(p.id, m.id);
                                setModal(() {});
                                setState(() {});
                                widget.onChanged();
                              },
                              child: const Icon(Icons.delete_outline,
                                  color: Color(0xFF8888A8), size: 18)),
                        ]));
                  }),
            ),
          ]),
        ),
      ),
    );
  }

  void _showMemberOptions(BuildContext context, Project p, Member m) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF13131A),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(radius: 30, backgroundColor: m.color,
              child: Text(m.initials, style: const TextStyle(
                  color: Colors.white, fontSize: 20,
                  fontWeight: FontWeight.bold))),
          const SizedBox(height: 12),
          Text(m.name, style: const TextStyle(fontSize: 18,
              fontWeight: FontWeight.w700, color: Colors.white)),
          const SizedBox(height: 4),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.phone, size: 13, color: Color(0xFF8888A8)),
            const SizedBox(width: 4),
            Text(m.whatsapp, style: const TextStyle(
                fontSize: 14, color: Color(0xFF8888A8))),
          ]),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity,
              child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12))),
                  icon: const Text('💬', style: TextStyle(fontSize: 18)),
                  label: const Text('Open WhatsApp', style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700,
                      fontSize: 15)),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _openWhatsApp(m.whatsapp);
                  })),
          const SizedBox(height: 10),
          SizedBox(width: double.infinity,
              child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12))),
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: const Text('Remove Member', style: TextStyle(
                      color: Colors.red, fontWeight: FontWeight.w600)),
                  onPressed: () async {
                    await ProjectStore.deleteMember(p.id, m.id);
                    setState(() {});
                    widget.onChanged();
                    Navigator.pop(ctx);
                  })),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.project;

    return GestureDetector(
      onTap: _toggle,
      child: Container(
        decoration: BoxDecoration(
            color: const Color(0xFF13131A),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withOpacity(0.07))),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Column(children: [
            // Color bar
            Container(height: 3, color: p.color),

            // Header
            Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Container(width: 44, height: 44,
                      decoration: BoxDecoration(
                          color: p.color.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12)),
                      child: Center(child: Text(p.emoji,
                          style: const TextStyle(fontSize: 20)))),
                  const SizedBox(width: 14),
                  Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name, style: const TextStyle(fontSize: 15,
                            fontWeight: FontWeight.w700, color: Colors.white),
                            overflow: TextOverflow.ellipsis),
                        Text(p.lastMeetingLabel, style: const TextStyle(
                            fontSize: 12, color: Color(0xFF8888A8))),
                      ])),
                  Column(crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                                color: p.color.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(20)),
                            child: Text('${p.meetings.length} meetings',
                                style: TextStyle(fontSize: 11,
                                    fontWeight: FontWeight.w600, color: p.color))),
                        const SizedBox(height: 4),
                        Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(20)),
                            child: Text('👥 ${p.members.length}',
                                style: const TextStyle(fontSize: 11,
                                    color: Color(0xFF8888A8)))),
                        const SizedBox(height: 4),
                        Row(children: [
                          if (_isCurrentUserAdmin(widget.project))
                            GestureDetector(
                              onTap: widget.onDelete,
                              child: const Icon(Icons.delete_outline,
                                  color: Color(0xFF8888A8), size: 16),
                            ),
                          const SizedBox(width: 8),
                          RotationTransition(
                            turns: Tween(begin: 0.0, end: 0.5).animate(_anim),
                            child: const Icon(Icons.keyboard_arrow_down,
                                color: Color(0xFF8888A8), size: 18),
                          ),
                        ]),
                      ]),
                ])),

            // Expandable Content
            SizeTransition(
              sizeFactor: _anim,
              child: Column(children: [
                const Divider(height: 1, color: Color(0xFF1C1C27)),

                // Members Section
                // ── Members Section ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Members (${p.members.length})',
                        style: const TextStyle(fontSize: 13,
                            fontWeight: FontWeight.w600, color: Colors.white)),
                      // Only admins see Invite + Manage
                      if (_isCurrentUserAdmin(p))
                        Row(children: [
                          GestureDetector(
                            onTap: () => Navigator.push(context, MaterialPageRoute(
                                builder: (_) => InviteMembersPage(project: p))),
                            child: Text('+ Invite', style: TextStyle(fontSize: 12,
                                color: p.color, fontWeight: FontWeight.w600))),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: () => _showMembersSheet(context, p),
                            child: Text('Manage', style: TextStyle(fontSize: 12,
                                color: p.color, fontWeight: FontWeight.w600))),
                        ])
                      else
                        // Members just see count, no manage button
                        Text('View only', style: const TextStyle(
                            fontSize: 11, color: Color(0xFF8888A8))),
                    ],
                  ),
                ),

                if (p.members.isEmpty)
                  Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: GestureDetector(
                          onTap: () => _showAddMemberSheet(context, p),
                          child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                  color: p.color.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: p.color.withOpacity(0.3))),
                              child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.person_add_outlined,
                                        color: p.color, size: 16),
                                    const SizedBox(width: 6),
                                    Text('Add Members', style: TextStyle(
                                        color: p.color, fontSize: 13,
                                        fontWeight: FontWeight.w600)),
                                  ]))))
                else
                  SizedBox(
                      height: 60,
                      child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                          itemCount: p.members.length + 1,
                          itemBuilder: (ctx, i) {
                            if (i == p.members.length) {
                              return GestureDetector(
                                  onTap: () => _showAddMemberSheet(context, p),
                                  child: Container(
                                      width: 40, height: 40,
                                      margin: const EdgeInsets.only(right: 8),
                                      decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: p.color.withOpacity(0.5),
                                              width: 1.5)),
                                      child: Icon(Icons.add,
                                          color: p.color, size: 16)));
                            }
                            final m = p.members[i];
                            return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: GestureDetector(
                                    onTap: () => _showMemberOptions(context, p, m),
                                    child: Tooltip(message: m.name,
                                        child: CircleAvatar(radius: 20,
                                            backgroundColor: m.color,
                                            child: Text(m.initials,
                                                style: const TextStyle(
                                                    color: Colors.white, fontSize: 12,
                                                    fontWeight: FontWeight.bold))))));
                          })),

                const Divider(height: 1, color: Color(0xFF1C1C27)),

                // Recordings Section
                // ── Recordings Section ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Recordings', style: TextStyle(fontSize: 13,
                          fontWeight: FontWeight.w600, color: Colors.white)),
                      // Only admins can record + schedule
                      if (_isCurrentUserAdmin(p))
                        Row(children: [
                          GestureDetector(
                            onTap: () => Navigator.push(context, MaterialPageRoute(
                                builder: (_) => ScheduleMeetingPage(project: p))),
                            child: Text('📅 Schedule', style: TextStyle(fontSize: 12,
                                color: p.color, fontWeight: FontWeight.w600))),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: widget.onRecordTap,
                            child: Text('+ Record', style: TextStyle(fontSize: 12,
                                color: p.color, fontWeight: FontWeight.w600))),
                        ])
                      else
                        // Members see Tasks button only
                        GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(
                              builder: (_) => TasksPage(
                                projectId: p.id,
                                projectName: p.name,
                                projectColor: p.color,
                              ))),
                          child: Text('🎯 Tasks', style: TextStyle(fontSize: 12,
                              color: p.color, fontWeight: FontWeight.w600))),
                    ],
                  ),
                ),

                if (p.meetings.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: _isCurrentUserAdmin(p)
                        ? GestureDetector(
                            onTap: widget.onRecordTap,
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: p.color.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: p.color.withOpacity(0.3))),
                              child: Row(mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.mic_outlined, color: p.color, size: 16),
                                  const SizedBox(width: 6),
                                  Text('Start Recording', style: TextStyle(color: p.color,
                                      fontSize: 13, fontWeight: FontWeight.w600)),
                                ])))
                        : const Text('No recordings yet',
                            style: TextStyle(color: Color(0xFF8888A8), fontSize: 13)),
                  )
                else
                  ...p.meetings.map((m) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: const BoxDecoration(border: Border(
                          bottom: BorderSide(color: Color(0xFF1C1C27)))),
                      child: Row(children: [
                        Container(width: 8, height: 8,
                            decoration: BoxDecoration(
                                color: p.color, shape: BoxShape.circle)),
                        const SizedBox(width: 12),
                        Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.title, style: const TextStyle(fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white),
                                  overflow: TextOverflow.ellipsis),
                              Text(_formatDate(m.date),
                                  style: const TextStyle(fontSize: 11,
                                      color: Color(0xFF8888A8))),
                              if (m.summary != null)
                                const Text('✅ Summary ready',
                                    style: TextStyle(fontSize: 11,
                                        color: Color(0xFF6FCF97))),
                            ])),
                        Row(children: [
                          Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                  color: const Color(0xFF1C1C27),
                                  borderRadius: BorderRadius.circular(20)),
                              child: Text('${m.durationMinutes} min',
                                  style: const TextStyle(fontSize: 11,
                                      color: Color(0xFF8888A8)))),
                          const SizedBox(width: 8),
                          GestureDetector(onTap: () => _deleteMeeting(m),
                              child: const Icon(Icons.delete_outline,
                                  color: Color(0xFF8888A8), size: 16)),
                        ]),
                      ]))),

                const SizedBox(height: 4),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}