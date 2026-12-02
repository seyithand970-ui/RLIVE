import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _bg = Color(0xFF080D18);
const _panel = Color(0xFF151E31);
const _violet = Color(0xFF9275FF);
const _muted = Color(0xFFAAB5C8);

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _otp = TextEditingController();
  bool _register = false;
  bool _phoneMode = false;
  bool _otpSent = false;
  bool _busy = false;
  String? _message;

  SupabaseClient get _client => Supabase.instance.client;

  @override
  void dispose() {
    _name.dispose(); _email.dispose(); _phone.dispose();
    _password.dispose(); _otp.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() { _busy = true; _message = null; });
    try {
      await action();
    } on AuthException catch (e) {
      if (mounted) setState(() => _message = e.message);
    } catch (e) {
      if (mounted) setState(() => _message = 'İşlem tamamlanamadı: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _emailAuth() => _run(() async {
    final email = _email.text.trim();
    if (_register) {
      await _client.auth.signUp(
        email: email,
        password: _password.text,
        data: {'display_name': _name.text.trim()},
      );
      if (mounted) setState(() => _message = 'Doğrulama e-postası gönderildiyse gelen kutunu kontrol et.');
    } else {
      await _client.auth.signInWithPassword(email: email, password: _password.text);
    }
  });

  Future<void> _sendPhoneCode() => _run(() async {
    await _client.auth.signInWithOtp(
      phone: _phone.text.trim(),
      channel: OtpChannel.sms,
      data: _register ? {'display_name': _name.text.trim()} : null,
    );
    if (mounted) setState(() { _otpSent = true; _message = 'SMS doğrulama kodu gönderildiyse telefonuna ulaşacaktır.'; });
  });

  Future<void> _verifyPhoneCode() => _run(() async {
    await _client.auth.verifyOTP(
      phone: _phone.text.trim(),
      token: _otp.text.trim(),
      type: OtpType.sms,
    );
  });

  Future<void> _resetPassword() => _run(() async {
    await _client.auth.resetPasswordForEmail(_email.text.trim());
    if (mounted) setState(() => _message = 'Şifre sıfırlama bağlantısı e-posta adresine gönderildiyse gelen kutunu kontrol et.');
  });

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label, prefixIcon: Icon(icon, color: _muted),
    filled: true, fillColor: _panel,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),
            const Center(child: CircleAvatar(radius: 30, backgroundColor: Color(0xFF34304F),
              child: Text('R', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)))),
            const SizedBox(height: 12),
            const Text('RLIVE', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 3)),
            const SizedBox(height: 8),
            Text(_register ? 'Yeni hesabını oluştur' : 'Hesabına giriş yap',
              textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 14)),
            const SizedBox(height: 28),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Giriş yap')),
                ButtonSegment(value: true, label: Text('Kayıt ol')),
              ],
              selected: {_register},
              onSelectionChanged: _busy ? null : (v) => setState(() { _register = v.first; _otpSent = false; _message = null; }),
            ),
            const SizedBox(height: 18),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('E-posta')),
                ButtonSegment(value: true, label: Text('Telefon')),
              ],
              selected: {_phoneMode},
              onSelectionChanged: _busy ? null : (v) => setState(() { _phoneMode = v.first; _otpSent = false; _message = null; }),
            ),
            const SizedBox(height: 18),
            if (_register) ...[
              TextField(controller: _name, style: const TextStyle(color: Colors.white),
                decoration: _decoration('Adın veya görünen adın', Icons.person_outline)),
              const SizedBox(height: 12),
            ],
            if (!_phoneMode) ...[
              TextField(controller: _email, keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Colors.white), decoration: _decoration('E-posta adresi', Icons.email_outlined)),
              const SizedBox(height: 12),
              TextField(controller: _password, obscureText: true, style: const TextStyle(color: Colors.white),
                decoration: _decoration('Şifre (en az 6 karakter)', Icons.lock_outline)),
            ] else ...[
              TextField(controller: _phone, keyboardType: TextInputType.phone,
                style: const TextStyle(color: Colors.white),
                decoration: _decoration('Telefon (+90...)', Icons.phone_outlined)),
              if (_otpSent) ...[
                const SizedBox(height: 12),
                TextField(controller: _otp, keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white), decoration: _decoration('SMS doğrulama kodu', Icons.password)),
              ],
            ],
            if (_message != null) ...[
              const SizedBox(height: 14),
              Text(_message!, style: const TextStyle(color: Color(0xFFFFB4C0), height: 1.4), textAlign: TextAlign.center),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _busy ? null : () {
                if (_phoneMode) {
                  if (_otpSent) { _verifyPhoneCode(); } else { _sendPhoneCode(); }
                } else { _emailAuth(); }
              },
              style: FilledButton.styleFrom(backgroundColor: _violet, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16)),
              child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : Text(_phoneMode ? (_otpSent ? 'Kodu doğrula' : 'SMS kodu gönder')
                    : (_register ? 'Hesap oluştur' : 'Giriş yap')),
            ),
            if (!_phoneMode && !_register) ...[
              const SizedBox(height: 8),
              TextButton(onPressed: _busy ? null : _resetPassword, child: const Text('Şifremi unuttum')),
            ],
            const SizedBox(height: 20),
            const Text('Devam ederek kullanım koşullarını ve gizlilik politikasını kabul etmiş olursun.',
              textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 11, height: 1.5)),
          ],
        )),
      ))),
    );
  }
}
