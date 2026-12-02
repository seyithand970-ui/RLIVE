import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_screen.dart';

class AuthGate extends StatelessWidget {
  final Widget child;
  const AuthGate({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!SupabaseConfig.isConfigured) return const SupabaseSetupScreen();
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (Supabase.instance.client.auth.currentSession != null) return child;
        return const AuthScreen();
      },
    );
  }
}

class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}

class SupabaseSetupScreen extends StatelessWidget {
  const SupabaseSetupScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    backgroundColor: Color(0xFF080D18),
    body: Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.verified_user_outlined, color: Color(0xFF9275FF), size: 54),
          SizedBox(height: 18),
          Text('RLIVE hesap sistemi hazırlanıyor', textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
          SizedBox(height: 10),
          Text('Güvenli üyelik sistemini etkinleştirmek için Supabase proje anahtarları yapılandırılmalı.',
            textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFAAB5C8), height: 1.5)),
        ]),
      ),
    ),
  );
}
