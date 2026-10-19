import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/auth/presentation/role_selection_screen.dart';
import 'features/feed/presentation/feed_screen.dart';
import 'features/routes/presentation/route_calculator_screen.dart';
import 'features/help/help_screen.dart';
import 'features/subscription/presentation/subscription_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'features/post_ad/presentation/post_ad_screen.dart';
import 'features/monetization/services/ad_frequency_manager.dart';
import 'core/utils/app_logger.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    AppLogger.i('Main', 'Firebase başarıyla başlatıldı.');
  } catch (e) {
    AppLogger.w('Main', 'Firebase yerel ilklendirme durumu: $e');
  }
  try {
    await AdFrequencyManager.instance.initialize();
  } catch (e) {
    AppLogger.w('Main', 'AdFrequencyManager başlatma uyarısı: $e');
  }
  runApp(const ProviderScope(child: AksarayNakliyecilerApp()));
}

class AksarayNakliyecilerApp extends StatefulWidget {
  const AksarayNakliyecilerApp({super.key});

  @override
  State<AksarayNakliyecilerApp> createState() => _AksarayNakliyecilerAppState();
}

class _AksarayNakliyecilerAppState extends State<AksarayNakliyecilerApp> {
  UserRole? _currentRole;
  bool _isLoading = true;
  bool _isDarkTheme = false;

  @override
  void initState() {
    super.initState();
    _loadSavedRole();
  }

  Future<void> _loadSavedRole() async {
    final prefs = await SharedPreferences.getInstance();
    final savedRole = prefs.getString(RoleSelectionScreen.prefKey);
    if (savedRole != null) {
      setState(() {
        _currentRole = savedRole == 'trucker' ? UserRole.trucker : UserRole.transporter;
        _isLoading = false;
      });
    } else {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onRoleSelected(UserRole role) {
    setState(() {
      _currentRole = role;
    });
  }

  void _resetRole() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(RoleSelectionScreen.prefKey);
    setState(() {
      _currentRole = null;
    });
  }

  void _toggleTheme() {
    setState(() {
      _isDarkTheme = !_isDarkTheme;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aksaray Nakliyeciler',
      debugShowCheckedModeBanner: false,
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [
        Locale('tr', 'TR'),
        Locale('en', 'US'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: _isDarkTheme ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E3A8A),
          primary: const Color(0xFF1E3A8A),
          secondary: const Color(0xFFD97706),
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1E3A8A),
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E3A8A),
          primary: const Color(0xFF2563EB),
          secondary: const Color(0xFFD97706),
          brightness: Brightness.dark,
        ),
      ),
      home: _isLoading
          ? const Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFF1E3A8A)),
              ),
            )
          : _currentRole == null
              ? RoleSelectionScreen(
                  onRoleSelected: _onRoleSelected,
                )
              : MainNavigationScreen(
                  currentRole: _currentRole!,
                  onResetRole: _resetRole,
                  isDarkTheme: _isDarkTheme,
                  onToggleTheme: _toggleTheme,
                ),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  final UserRole currentRole;
  final VoidCallback onResetRole;
  final bool isDarkTheme;
  final VoidCallback onToggleTheme;

  const MainNavigationScreen({
    super.key,
    required this.currentRole,
    required this.onResetRole,
    required this.isDarkTheme,
    required this.onToggleTheme,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    FeedScreen(),
    RouteCalculatorScreen(),
    HelpScreen(),
    SubscriptionScreen(),
    SettingsScreen(),
  ];

  final List<String> _tabTitles = const [
    'Yük İlanları & Akış',
    'Hatlar & Mazot Hesaplayıcı',
    '7/24 Yol Yardımı',
    'Premium (Abonelik)',
    'Ayarlar & Destek',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Giriş Ekranına Dön',
          onPressed: widget.onResetRole,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.local_shipping, size: 22, color: Colors.white),
                const SizedBox(width: 8),
                const Text(
                  'Aksaray Nakliyeciler',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16.5),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: widget.currentRole == UserRole.trucker
                        ? const Color(0xFF2563EB)
                        : const Color(0xFFD97706),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    widget.currentRole == UserRole.trucker ? 'Tırcı & Şoför' : 'Nakliyeci',
                    style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            Text(
              _tabTitles[_currentIndex],
              style: const TextStyle(fontSize: 11.5, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(widget.isDarkTheme ? Icons.light_mode : Icons.dark_mode),
            tooltip: 'Tema Değiştir',
            onPressed: widget.onToggleTheme,
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      floatingActionButton: (widget.currentRole == UserRole.transporter && _currentIndex == 0)
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (context) => const PostAdScreen()),
                );
              },
              backgroundColor: const Color(0xFF1E3A8A),
              foregroundColor: Colors.white,
              icon: const Icon(Icons.mic),
              label: const Text('İlan Paylaş', style: TextStyle(fontWeight: FontWeight.bold)),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) {
          setState(() {
            _currentIndex = idx;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.local_shipping_outlined),
            selectedIcon: Icon(Icons.local_shipping, color: Color(0xFF1E3A8A)),
            label: 'İlanlar',
          ),
          NavigationDestination(
            icon: Icon(Icons.alt_route_outlined),
            selectedIcon: Icon(Icons.alt_route, color: Color(0xFF1E3A8A)),
            label: 'Hatlar',
          ),
          NavigationDestination(
            icon: Icon(Icons.build_outlined),
            selectedIcon: Icon(Icons.build, color: Color(0xFF1E3A8A)),
            label: 'Yardım',
          ),
          NavigationDestination(
            icon: Icon(Icons.workspace_premium_outlined),
            selectedIcon: Icon(Icons.workspace_premium, color: Color(0xFF1E3A8A)),
            label: 'Premium',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings, color: Color(0xFF1E3A8A)),
            label: 'Ayarlar',
          ),
        ],
      ),
    );
  }
}
