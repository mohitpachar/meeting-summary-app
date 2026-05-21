import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'home_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _isLogin = true;
  bool _loading = false;
  String? _error;

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController(text: '+91 ');

  Future<void> _submit() async {
    setState(() { _loading = true; _error = null; });

    bool ok;
    if (_isLogin) {
      ok = await AuthService.login(
          _emailCtrl.text.trim(), _passCtrl.text.trim());
    } else {
      if (_nameCtrl.text.trim().isEmpty) {
        setState(() { _error = 'Please enter your name'; _loading = false; });
        return;
      }
      if (_whatsappCtrl.text.trim().isEmpty) {
        setState(() {
          _error = 'WhatsApp number is required';
          _loading = false;
        });
        return;
      }
      ok = await AuthService.register(
        _nameCtrl.text.trim(),
        _emailCtrl.text.trim(),
        _passCtrl.text.trim(),
        _whatsappCtrl.text.trim(),
      );
    }

    setState(() => _loading = false);

    if (ok && mounted) {
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const HomePage()));
    } else {
      setState(() => _error = _isLogin
          ? 'Invalid email or password.'
          : 'Registration failed. Email or WhatsApp may already be in use.');
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _whatsappCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0A0F),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🎙️', style: TextStyle(fontSize: 52)),
                const SizedBox(height: 16),
                const Text('Meeting App',
                  style: TextStyle(fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.5)),
                const SizedBox(height: 6),
                Text(
                  _isLogin ? 'Sign in to continue' : 'Create your account',
                  style: const TextStyle(
                      fontSize: 14, color: Color(0xFF8888A8))),
                const SizedBox(height: 40),

                if (!_isLogin) ...[
                  _field(_nameCtrl, 'Full name', Icons.person_outline,
                      cap: TextCapitalization.words),
                  const SizedBox(height: 12),
                ],

                _field(_emailCtrl, 'Email address', Icons.email_outlined,
                    type: TextInputType.emailAddress),
                const SizedBox(height: 12),

                _field(_passCtrl, 'Password', Icons.lock_outline,
                    obscure: true),
                const SizedBox(height: 12),

                if (!_isLogin) ...[
                  _field(_whatsappCtrl, 'WhatsApp number (+91 9876543210)',
                    Icons.phone_outlined,
                    type: TextInputType.phone),
                  const SizedBox(height: 4),
                  const Text(
                    '* Required for task notifications and team communication',
                    style: TextStyle(fontSize: 11,
                        color: Color(0xFF8888A8)),
                  ),
                ],

                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: Colors.red.withOpacity(0.3))),
                    child: Row(children: [
                      const Icon(Icons.error_outline,
                          color: Colors.redAccent, size: 16),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_error!,
                        style: const TextStyle(
                            color: Colors.redAccent, fontSize: 13))),
                    ]),
                  ),
                ],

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
                    onPressed: _loading ? null : _submit,
                    child: _loading
                        ? const SizedBox(width: 20, height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : Text(_isLogin ? 'Sign In' : 'Create Account',
                            style: const TextStyle(color: Colors.white,
                                fontWeight: FontWeight.w700, fontSize: 16)),
                  ),
                ),

                const SizedBox(height: 16),

                GestureDetector(
                  onTap: () => setState(() {
                    _isLogin = !_isLogin;
                    _error = null;
                  }),
                  child: Text(
                    _isLogin
                        ? "Don't have an account? Sign up"
                        : 'Already have an account? Sign in',
                    style: const TextStyle(
                        color: Color(0xFF7C6EF7), fontSize: 14,
                        fontWeight: FontWeight.w500)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String hint, IconData icon, {
    TextInputType type = TextInputType.text,
    TextCapitalization cap = TextCapitalization.none,
    bool obscure = false,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      textCapitalization: cap,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF8888A8)),
        prefixIcon: Icon(icon, color: const Color(0xFF8888A8), size: 20),
        filled: true, fillColor: const Color(0xFF13131A),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.white.withOpacity(0.07))),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
                color: Color(0xFF7C6EF7), width: 1)),
      ),
    );
  }
}