import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/project_api_service.dart';
import 'projects_tab.dart';

class InviteMembersPage extends StatefulWidget {
  final Project project;
  const InviteMembersPage({super.key, required this.project});

  @override
  State<InviteMembersPage> createState() => _InviteMembersPageState();
}

class _InviteMembersPageState extends State<InviteMembersPage> {
  final _emailCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController(text: '+91 ');
  final List<String> _emails = [];
  final List<String> _whatsapps = [];
  bool _loading = false;
  String? _generatedCode;
  List<String> _whatsappLinks = [];

  void _addEmail() {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) return;
    setState(() => _emails.add(email));
    _emailCtrl.clear();
  }

  void _addWhatsapp() {
    final num = _whatsappCtrl.text.trim();
    if (num.isEmpty) return;
    setState(() => _whatsapps.add(num));
    _whatsappCtrl.clear();
  }

  Future<void> _sendInvites() async {
    if (_emails.isEmpty && _whatsapps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one email or WhatsApp number')),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      final result = await ProjectApiService.createInvite(
          widget.project.id, _emails, _whatsapps);

      setState(() {
        _generatedCode = result['code'];
        _whatsappLinks = List<String>.from(result['whatsappLinks'] ?? []);
        _loading = false;
      });

      // Open WhatsApp links automatically
      for (final link in _whatsappLinks) {
        final uri = Uri.parse(link);
        try {
          await launchUrl(uri, mode: LaunchMode.externalNonBrowserApplication);
        } catch (_) {
          // Fallback: open in browser
          await launchUrl(uri, mode: LaunchMode.platformDefault);
        }
      }
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.project;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0F),
        title: Text('Invite to ${p.name}',
            style: const TextStyle(color: Colors.white, fontSize: 16,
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

            // Generated code display
            if (_generatedCode != null) ...[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C6EF7).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF7C6EF7).withOpacity(0.4)),
                ),
                child: Column(children: [
                  const Text('✅ Invites Sent!',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700,
                          color: Colors.white)),
                  const SizedBox(height: 12),
                  const Text('Invite Code',
                      style: TextStyle(fontSize: 12, color: Color(0xFF8888A8))),
                  const SizedBox(height: 6),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(_generatedCode!,
                        style: const TextStyle(fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 6, color: Color(0xFF7C6EF7))),
                    const SizedBox(width: 12),
                    GestureDetector(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: _generatedCode!));
                        ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Code copied!')));
                      },
                      child: const Icon(Icons.copy, color: Color(0xFF7C6EF7)),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  const Text('Expires in 7 days',
                      style: TextStyle(fontSize: 11, color: Color(0xFF8888A8))),
                ]),
              ),
              const SizedBox(height: 24),
            ],

            // Email section
            const Text('📧 Add Email Addresses',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700,
                    color: Colors.white)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'member@email.com',
                    hintStyle: const TextStyle(color: Color(0xFF8888A8)),
                    filled: true, fillColor: const Color(0xFF13131A),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _addEmail,
                child: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C6EF7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.add, color: Colors.white),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            ..._emails.map((e) => _chip(e, () =>
                setState(() => _emails.remove(e)))),

            const SizedBox(height: 20),

            // WhatsApp section
            const Text('💬 Add WhatsApp Numbers',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700,
                    color: Colors.white)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _whatsappCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: '+91 9876543210',
                    hintStyle: const TextStyle(color: Color(0xFF8888A8)),
                    filled: true, fillColor: const Color(0xFF13131A),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _addWhatsapp,
                child: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF25D366),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.add, color: Colors.white),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            ..._whatsapps.map((w) => _chip(w, () =>
                setState(() => _whatsapps.remove(w)),
                color: const Color(0xFF25D366))),

            const SizedBox(height: 32),

            // Send button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C6EF7),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _loading ? null : _sendInvites,
                child: _loading
                    ? const SizedBox(width: 20, height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                    : const Text('Generate Code & Send Invites',
                    style: TextStyle(color: Colors.white,
                        fontWeight: FontWeight.w700, fontSize: 16)),
              ),
            ),

            const SizedBox(height: 16),
            const Text(
              'Emails will receive the invite code. WhatsApp messages will open automatically.',
              style: TextStyle(fontSize: 12, color: Color(0xFF8888A8)),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, VoidCallback onRemove,
      {Color color = const Color(0xFF7C6EF7)}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(children: [
        Text(label, style: TextStyle(color: color, fontSize: 13)),
        const Spacer(),
        GestureDetector(
          onTap: onRemove,
          child: Icon(Icons.close, color: color, size: 16),
        ),
      ]),
    );
  }
}