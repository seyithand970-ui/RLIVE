import 'package:flutter/material.dart';

import 'screens/call_page.dart';
import 'screens/auth_gate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const Color bg = Color(0xFF080D18);
const Color panel = Color(0xFF151E31);
const Color violet = Color(0xFF9275FF);
const Color muted = Color(0xFFAAB5C8);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
  }
  runApp(const RLiveApp());
}

class RLiveApp extends StatelessWidget {
  const RLiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RLIVE',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: violet,
          brightness: Brightness.dark,
          surface: panel,
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const AuthGate(child: MainShell()),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int selected = 0;

  final pages = const [
    DiscoverPage(),
    RoomsPage(),
    LivePage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: selected, children: pages)),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF101827),
        indicatorColor: violet.withValues(alpha: .22),
        selectedIndex: selected,
        onDestinationSelected: (value) => setState(() => selected = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'Keşfet'),
          NavigationDestination(icon: Icon(Icons.meeting_room_outlined), selectedIcon: Icon(Icons.meeting_room), label: 'Odalar'),
          NavigationDestination(icon: Icon(Icons.live_tv_outlined), selectedIcon: Icon(Icons.live_tv), label: 'Canlı'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}

class DiscoverPage extends StatelessWidget {
  const DiscoverPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        Row(
          children: [
            const Brand(),
            const Spacer(),
            IconButton(onPressed: () => _notice(context, 'Bildirimler', 'Bildirim merkezi sonraki aşamada eklenecek.'), icon: const Icon(Icons.notifications_none)),
            const CircleAvatar(radius: 18, backgroundColor: Color(0xFF34304F), child: Text('R')),
          ],
        ),
        const SizedBox(height: 30),
        const Text('YENİ İNSANLAR, YENİ BAĞLANTILAR', style: TextStyle(color: Color(0xFFB5A6FF), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.8)),
        const SizedBox(height: 12),
        const Text('Sohbetin\nbaşlasın.', style: TextStyle(fontSize: 42, height: 1.04, fontWeight: FontWeight.w800, letterSpacing: -1.5)),
        const SizedBox(height: 12),
        const Text('Yeni insanlarla tanış, özel odalarda buluş ve canlı yayınları keşfet.', style: TextStyle(color: muted, height: 1.6)),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(colors: [Color(0xFF30265D), Color(0xFF17243A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
            border: Border.all(color: Colors.white.withValues(alpha: .10)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(children: [Icon(Icons.auto_awesome, color: Color(0xFFC5B8FF), size: 18), SizedBox(width: 8), Text('RASTGELE GÖRÜNTÜLÜ SOHBET', style: TextStyle(fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.bold))]),
              const SizedBox(height: 16),
              const Text('Bir sonraki tanışacağın kişi kim?', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Eşleşme deneyimini başlat. Kamera ve mikrofon bağlantısı sunucu altyapısı tamamlandığında etkinleşecek.', style: TextStyle(color: muted, fontSize: 12, height: 1.5)),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CallPage())),
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('Eşleşmeye başla'),
                  style: FilledButton.styleFrom(backgroundColor: violet, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        const SectionTitle(title: 'RLIVE dünyasını keşfet', subtitle: 'Sohbet etmek için farklı yollar'),
        const SizedBox(height: 14),
        FeatureTile(icon: Icons.lock_outline, title: 'Özel odalar', subtitle: 'Davet bağlantısıyla arkadaşlarınla buluş.', color: const Color(0xFF6752B8), onTap: () => _notice(context, 'Özel odalar', 'Oda oluşturma, davet bağlantısı ve parola sistemi sonraki geliştirme aşamasında bağlanacak.')),
        FeatureTile(icon: Icons.sensors, title: 'Canlı yayınlar', subtitle: 'Yayınları keşfet ve topluluğa katıl.', color: const Color(0xFF246E89), onTap: () => _notice(context, 'Canlı yayın', 'Canlı yayın sunucusu ve yayıncı araçları sonraki aşamada eklenecek.')),
        FeatureTile(icon: Icons.shield_outlined, title: 'Güvenli topluluk', subtitle: 'Engelleme, şikâyet ve gizlilik kontrolleri.', color: const Color(0xFF8A4B80), onTap: () => _notice(context, 'Güvenlik', 'Engelleme, şikâyet ve moderasyon uygulamanın temel parçaları olacak.')),
      ],
    );
  }
}

class RoomsPage extends StatelessWidget {
  const RoomsPage({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 12),
      const Brand(),
      const SizedBox(height: 28),
      const Text('Özel odalar', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text('Arkadaşlarınla sana özel bir alan oluştur.', style: TextStyle(color: muted)),
      const SizedBox(height: 22),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.meeting_room_outlined, size: 36, color: Color(0xFFB5A6FF)),
          const SizedBox(height: 16),
          const Text('Kendi odanı oluştur', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Davet bağlantısı, oda parolası ve katılımcı kontrolleriyle özel sohbet.', style: TextStyle(color: muted, height: 1.5)),
          const SizedBox(height: 18),
          FilledButton(onPressed: () => _notice(context, 'Oda oluştur', 'Bu ekranın arayüzü hazırlandı. Oda sunucusu ve davet sistemi henüz bağlanmadı.'), child: const Text('Oda oluştur')),
        ]),
      ),
    ]),
  );
}

class LivePage extends StatelessWidget {
  const LivePage({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SizedBox(height: 12),
      const Brand(),
      const SizedBox(height: 28),
      const Text('Canlı yayın', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      const Text('Canlı yayınları keşfet ve topluluğa katıl.', style: TextStyle(color: muted)),
      const SizedBox(height: 22),
      Container(
        height: 210,
        width: double.infinity,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), gradient: const LinearGradient(colors: [Color(0xFF42234F), Color(0xFF1A2943)])),
        child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.live_tv, size: 48, color: Color(0xFFD0B8FF)),
          SizedBox(height: 12),
          Text('Yayın alanı hazırlanıyor', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          SizedBox(height: 6),
          Text('Canlı yayın altyapısı sonraki aşamada', style: TextStyle(color: muted, fontSize: 12)),
        ]),
      ),
      const SizedBox(height: 18),
      OutlinedButton.icon(onPressed: () => _notice(context, 'Yayın başlat', 'Yayın başlatma özelliği, yayın sunucusu ve moderasyon kontrolleri kurulduktan sonra açılacak.'), icon: const Icon(Icons.add), label: const Text('Yayın başlat')),
    ]),
  );
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final displayName = (user?.userMetadata?['display_name'] as String?)?.trim();
    final title = (displayName != null && displayName.isNotEmpty)
        ? displayName
        : 'RLIVE kullanıcısı';
    final contact = user?.email ?? user?.phone ?? 'Hesap bilgisi bulunamadı';

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 12),
        const Brand(),
        const SizedBox(height: 32),
        const Center(child: CircleAvatar(radius: 42, backgroundColor: Color(0xFF34304F), child: Icon(Icons.person, size: 42))),
        const SizedBox(height: 14),
        Center(child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
        Center(child: Text(contact, style: const TextStyle(color: muted, fontSize: 12))),
        const SizedBox(height: 26),
        FeatureTile(
          icon: Icons.person_outline,
          title: 'Hesap bilgileri',
          subtitle: 'Kayıtlı hesap iletişim bilgilerini görüntüle.',
          color: violet,
          onTap: () => _notice(context, 'Hesap bilgileri', contact),
        ),
        FeatureTile(
          icon: Icons.privacy_tip_outlined,
          title: 'Gizlilik ve güvenlik',
          subtitle: 'Gizlilik politikası ve güvenlik bilgileri.',
          color: const Color(0xFF246E89),
          onTap: () => _notice(context, 'Gizlilik', 'Görüşmeler varsayılan olarak kaydedilmez. Şikâyet, engelleme ve hesap silme sistemleri herkese açık yayın öncesinde tamamlanacaktır.'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async {
            await Supabase.instance.client.auth.signOut();
          },
          icon: const Icon(Icons.logout),
          label: const Text('Güvenli çıkış yap'),
          style: OutlinedButton.styleFrom(foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
        ),
      ],
    );
  }
}

class CallPreviewPage extends StatelessWidget {
  const CallPreviewPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Görüntülü sohbet'), backgroundColor: bg),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), gradient: const LinearGradient(colors: [Color(0xFF34305C), Color(0xFF17283C)], begin: Alignment.topLeft, end: Alignment.bottomRight)),
            child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.videocam_outlined, size: 64, color: Color(0xFFC4B7FF)),
              SizedBox(height: 14),
              Text('Görüntülü bağlantı ekranı', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 8),
              Padding(padding: EdgeInsets.symmetric(horizontal: 24), child: Text('Bu geliştirme sürümünde gerçek kullanıcıya bağlanılmaz. WebRTC eşleştirme ve sinyalleşme sunucusu henüz kurulmadı.', textAlign: TextAlign.center, style: TextStyle(color: muted, height: 1.5, fontSize: 12))),
            ]),
          ),
        ),
        const SizedBox(height: 18),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: () => _notice(context, 'Mikrofon', 'Mikrofon izni, gerçek görüşme entegrasyonunda istenecek.'), icon: const Icon(Icons.mic_none), label: const Text('Mikrofon'))),
          const SizedBox(width: 12),
          Expanded(child: OutlinedButton.icon(onPressed: () => _notice(context, 'Kamera', 'Kamera izni, gerçek görüşme entegrasyonunda istenecek.'), icon: const Icon(Icons.videocam_outlined), label: const Text('Kamera'))),
        ]),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: FilledButton.icon(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.call_end), label: const Text('Geri dön'), style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB64D68)))),
      ]),
    ),
  );
}

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 34, height: 34, decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), gradient: const LinearGradient(colors: [Color(0xFFA58AFF), Color(0xFF5B8CFF)])), child: const Center(child: Text('R', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20)))),
    const SizedBox(width: 9),
    const Text('RLIVE', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2)),
  ]);
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  const SectionTitle({super.key, required this.title, required this.subtitle});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
    const SizedBox(height: 5),
    Text(subtitle, style: const TextStyle(color: muted, fontSize: 12)),
  ]);
}

class FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
  const FeatureTile({super.key, required this.icon, required this.title, required this.subtitle, required this.color, required this.onTap});
  @override
  Widget build(BuildContext context) => Card(
    color: panel,
    margin: const EdgeInsets.only(bottom: 11),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Colors.white10)),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
      leading: CircleAvatar(backgroundColor: color.withValues(alpha: .2), child: Icon(icon, color: color)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      subtitle: Text(subtitle, style: const TextStyle(color: muted, fontSize: 11)),
      trailing: const Icon(Icons.chevron_right, color: muted),
      onTap: onTap,
    ),
  );
}

void _notice(BuildContext context, String title, String message) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: panel,
      title: Text(title),
      content: Text(message, style: const TextStyle(color: muted, height: 1.5)),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tamam'))],
    ),
  );
}
