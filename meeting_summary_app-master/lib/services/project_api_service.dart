import 'api_service.dart';
import '../pages/projects_tab.dart';

class ProjectApiService {
  static Future<List<Project>> fetchProjects() async {
    final res = await ApiService.dio.get('/api/projects');
    return (res.data as List)
        .map((j) => Project.fromServerJson(Map<String, dynamic>.from(j)))
        .toList();
  }

  static Future<Project> createProject(
      String name, String emoji, int colorValue) async {
    final res = await ApiService.dio.post('/api/projects',
        data: {'name': name, 'emoji': emoji, 'colorValue': colorValue});
    return Project.fromServerJson(Map<String, dynamic>.from(res.data));
  }

  static Future<void> deleteProject(String id) async {
    await ApiService.dio.delete('/api/projects/$id');
  }

  static Future<void> addMember(
      String projectId, String email, String role, String whatsapp) async {
    await ApiService.dio.post('/api/projects/$projectId/members',
        data: {'email': email, 'role': role, 'whatsapp': whatsapp});
  }

  static Future<void> updateRole(
      String projectId, String userId, String role) async {
    await ApiService.dio.patch('/api/projects/$projectId/members',
        data: {'userId': userId, 'role': role});
  }

  static Future<void> removeMember(
      String projectId, String userId) async {
    await ApiService.dio
        .delete('/api/projects/$projectId/members?userId=$userId');
  }

  static Future<void> addMeeting(String projectId, String title,
      String audioUrl, int durationMinutes) async {
    await ApiService.dio.post('/api/projects/$projectId/meetings', data: {
      'title': title,
      'audioUrl': audioUrl,
      'durationMinutes': durationMinutes,
    });
  }

  // Generate invite code and send via email/whatsapp
  static Future<Map<String, dynamic>> createInvite(
      String projectId, List<String> emails, List<String> whatsappNumbers) async {
    final res = await ApiService.dio.post(
      '/api/projects/$projectId/invite',
      data: {'emails': emails, 'whatsappNumbers': whatsappNumbers},
    );
    return Map<String, dynamic>.from(res.data);
  }

// Join project with invite code
  static Future<Map<String, dynamic>> joinWithCode(
      String code, String whatsapp) async {
    final res = await ApiService.dio.post('/api/join',
        data: {'code': code, 'whatsapp': whatsapp});
    return Map<String, dynamic>.from(res.data);
  }

// Schedule a meeting
  static Future<Map<String, dynamic>> scheduleMeeting(
      String projectId, String title, DateTime scheduledAt) async {
    final res = await ApiService.dio.post(
      '/api/projects/$projectId/schedule',
      data: {
        'title': title,
        'scheduledAt': scheduledAt.toIso8601String(),
      },
    );
    return Map<String, dynamic>.from(res.data);
  }

// Get scheduled meetings
  static Future<List<Map<String, dynamic>>> getScheduledMeetings(
      String projectId) async {
    final res = await ApiService.dio.get('/api/projects/$projectId/schedule');
    return List<Map<String, dynamic>>.from(res.data);
  }
}