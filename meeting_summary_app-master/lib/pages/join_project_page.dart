import 'package:flutter/material.dart';
import '../services/project_api_service.dart';

class JoinProjectPage extends StatefulWidget {
  final VoidCallback onJoined;
  const JoinProjectPage({super.key, required this.onJoined});

  @override
  State<JoinProjectPage> createState() => _JoinProjectPageState();
}

class _JoinProjectPageState extends State<JoinProjectPage> {
  final _codeCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController(text: '+91 ');
  bool _loading = false;
  String? _error;

  Future<void> _join() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    final whatsapp = _whatsappCtrl.text.trim();

    if (code.isEmpty) {
      setState(() => _error = 'Please enter the invite code');
      return;
    }
    if (whatsapp.isEmpty) {
      setState(() => _error = 'WhatsApp number is required');
      return;
    }

    setState(() { _loading = true; _error = null; });

    try {
      final result = await ProjectApiService.joinWithCode(code, whatsapp);
      setState(() => _loading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(result['message'] ?? 'Joined successfully!'),
          backgroundColor: const Color(0xFF7C6EF7),
        ));
        widget.onJoined();
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() {
        _loading = false;
        _error = e.toString().contains('404')
            ? 'Invalid invite code. Please check and try again.'
            : e.toString().contains('410')
                ? 'This code has expired or already been used.'
                : e.toString().contains('409')
                    ? 'You are already a member of this project.'
                    : 'Failed to join. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0A0A0F),
        title: const Text('Join a Project',
            style: TextStyle(color: Colors.white,
                fontWeight: FontWeight.w700)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            const SizedBox(height: 20),
            const Text('🔑', style: TextStyle(fontSize: 52)),
            const SizedBox(height: 20),
            const Text('Join a Project',
              style: TextStyle(fontSize: 24,
                  fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 8),
            const Text('Enter the invite code and your WhatsApp number',
              style: TextStyle(fontSize: 14,
                  color: Color(0xFF8888A8)),
              textAlign: TextAlign.center),
            const SizedBox(height: 40),

            // Invite code
            TextField(
              controller: _codeCtrl,
              textAlign: TextAlign.center,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(
                color: Color(0xFF7C6EF7), fontSize: 28,
                fontWeight: FontWeight.w800, letterSpacing: 6),
              decoration: InputDecoration(
                hintText: 'MTG-XXXX',
                hintStyle: const TextStyle(color: Color(0xFF3A3A5A),
                    fontSize: 28, letterSpacing: 6),
                filled: true, fillColor: const Color(0xFF13131A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                      color: const Color(0xFF7C6EF7).withOpacity(0.3)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(
                      color: const Color(0xFF7C6EF7).withOpacity(0.3)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: const BorderSide(
                      color: Color(0xFF7C6EF7), width: 2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // WhatsApp number
            TextField(
              controller: _whatsappCtrl,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'WhatsApp number (+91 9876543210)',
                hintStyle: const TextStyle(color: Color(0xFF8888A8)),
                prefixIcon: const Icon(Icons.phone_outlined,
                    color: Color(0xFF25D366)),
                filled: true, fillColor: const Color(0xFF13131A),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                        color: Colors.white.withOpacity(0.07))),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                        color: Color(0xFF25D366), width: 1)),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              '* Required for task notifications from this project',
              style: TextStyle(fontSize: 11, color: Color(0xFF8888A8))),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.red.withOpacity(0.3))),
                child: Text(_error!,
                  style: const TextStyle(color: Colors.redAccent,
                      fontSize: 13),
                  textAlign: TextAlign.center)),
            ],

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C6EF7),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _loading ? null : _join,
                child: _loading
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('Join Project',
                        style: TextStyle(color: Colors.white,
                            fontWeight: FontWeight.w700, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}