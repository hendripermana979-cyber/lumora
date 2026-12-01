import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:camera/camera.dart';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

List<CameraDescription> kAvailableCameras = [];

Future<void> _requestMediaPermissions() async {
  try {
    await [
      Permission.camera,
      Permission.microphone,
      Permission.photos,
      Permission.videos,
      Permission.audio,
      Permission.storage,
    ].request();
  } catch (_) {}
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _requestMediaPermissions();
  try {
    kAvailableCameras = await availableCameras();
  } catch (_) {
    kAvailableCameras = [];
  }
  final appState = LumoraAppState();
  await appState.init();
  runApp(LumoraRootApp(state: appState));
}

// ============================================================================
// 1. THEME, TYPOGRAPHY, ASSET HELPERS, SPLASH & LIQUID GLASS COMPONENTS
// ============================================================================

class LumoraAssets {
  static const String appIcon = 'assets/images/app_icon.png';
  static const String avatar = 'assets/images/avatar.png';
  static const String tiktok = 'assets/images/tiktok_avatar.png';

  static Widget image(
    String assetPath, {
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
  }) {
    return Image.asset(
      assetPath,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: errorBuilder ??
          (_, __, ___) => Container(
                width: width,
                height: height,
                color: const Color(0xFF1C1C1E),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.image_not_supported_outlined,
                  color: Colors.white54,
                  size: 20,
                ),
              ),
    );
  }
}

class LumoraTypography {
  static TextStyle logo({
    double fontSize = 22,
    Color color = Colors.white,
    double letterSpacing = 2.2,
  }) {
    return TextStyle(
      fontFamily: 'Ethnocentric',
      fontFamilyFallback: [
        'Audiowide',
        GoogleFonts.orbitron().fontFamily ?? 'sans-serif',
      ],
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle heading({
    double fontSize = 15,
    Color color = Colors.white,
    FontWeight fontWeight = FontWeight.w700,
    double letterSpacing = 1.0,
  }) {
    return TextStyle(
      fontFamily: 'Azonix',
      fontFamilyFallback: [
        'Audiowide',
        GoogleFonts.audiowide().fontFamily ?? 'sans-serif',
      ],
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static TextStyle body({
    double fontSize = 13,
    Color color = Colors.white70,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.4,
    double letterSpacing = 0.2,
  }) {
    return TextStyle(
      fontFamily: 'Audiowide',
      fontFamilyFallback: [
        GoogleFonts.audiowide().fontFamily ?? 'sans-serif',
      ],
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
    );
  }
}

class LumoraBrandIcon extends StatelessWidget {
  final double size;
  final double borderRadius;

  const LumoraBrandIcon({
    super.key,
    this.size = 76,
    this.borderRadius = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF1C1C1E),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: Colors.white24, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.45),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: LumoraAssets.image(
          LumoraAssets.appIcon,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Icon(
            Icons.camera_enhance_rounded,
            color: Colors.white,
            size: size * 0.52,
          ),
        ),
      ),
    );
  }
}

class LumoraLoadingScreen extends StatefulWidget {
  final Widget nextPage;

  const LumoraLoadingScreen({super.key, required this.nextPage});

  @override
  State<LumoraLoadingScreen> createState() => _LumoraLoadingScreenState();
}

class _LumoraLoadingScreenState extends State<LumoraLoadingScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => widget.nextPage),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const LumoraBrandIcon(size: 92, borderRadius: 24),
            const SizedBox(height: 16),
            Text('LUMORA', style: LumoraTypography.logo(fontSize: 22)),
            const SizedBox(height: 6),
            Text(
              'ULTRA HD AI STUDIO',
              style: LumoraTypography.body(fontSize: 11, color: Colors.white60),
            ),
            const SizedBox(height: 22),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: Colors.white70,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LiquidGlassBox extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final double glassOpacity;
  final EdgeInsetsGeometry? padding;

  const LiquidGlassBox({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.blurSigma = 20,
    this.glassOpacity = 0.14,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: glassOpacity + 0.08),
                Colors.white.withValues(alpha: glassOpacity * 0.35),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.24),
              width: 1.1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

// ============================================================================
// 2. LOCAL DATABASE, APP STATE, MODELS & PERSISTENCE
// ============================================================================

class LumoraUserAccount {
  final String id;
  final String fullName;
  final String username;
  final String passwordHash;
  final bool isVerified;
  final String bio;
  final String badge;
  final String? avatarPath;
  final String? bannerPath;
  final DateTime createdAt;

  LumoraUserAccount({
    required this.id,
    required this.fullName,
    required this.username,
    required this.passwordHash,
    required this.isVerified,
    this.bio = 'Kreator Visual & Fotografi HD di LUMORA',
    this.badge = 'PRO CREATOR',
    this.avatarPath,
    this.bannerPath,
    required this.createdAt,
  });

  String get handle => username.startsWith('@') ? username : '@$username';

  Map<String, dynamic> toJson() => {
        'id': id,
        'fullName': fullName,
        'username': username,
        'passwordHash': passwordHash,
        'isVerified': isVerified,
        'bio': bio,
        'badge': badge,
        'avatarPath': avatarPath,
        'bannerPath': bannerPath,
        'createdAt': createdAt.toIso8601String(),
      };

  factory LumoraUserAccount.fromJson(Map<String, dynamic> map) {
    final rawUser = (map['username'] as String? ?? 'kreator').trim();
    final cleanUser = rawUser.startsWith('@') ? rawUser.substring(1) : rawUser;
    return LumoraUserAccount(
      id: map['id'] as String,
      fullName: map['fullName'] as String? ??
          map['name'] as String? ??
          cleanUser,
      username: cleanUser.isEmpty ? 'kreator' : cleanUser,
      passwordHash: map['passwordHash'] as String,
      isVerified: map['isVerified'] as bool? ?? false,
      bio: map['bio'] as String? ?? 'Kreator Visual & Fotografi HD di LUMORA',
      badge: map['badge'] as String? ?? 'PRO CREATOR',
      avatarPath: map['avatarPath'] as String?,
      bannerPath: map['bannerPath'] as String?,
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class EditHistoryItem {
  final String id;
  final String title;
  final String preset;
  final String resolution;
  final String? songTitle;
  final String? mediaPath;
  final DateTime timestamp;

  EditHistoryItem({
    required this.id,
    required this.title,
    required this.preset,
    required this.resolution,
    this.songTitle,
    this.mediaPath,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'preset': preset,
        'resolution': resolution,
        'songTitle': songTitle,
        'mediaPath': mediaPath,
        'timestamp': timestamp.toIso8601String(),
      };

  factory EditHistoryItem.fromJson(Map<String, dynamic> map) => EditHistoryItem(
        id: map['id'] as String,
        title: map['title'] as String,
        preset: map['preset'] as String,
        resolution: map['resolution'] as String,
        songTitle: map['songTitle'] as String?,
        mediaPath: map['mediaPath'] as String?,
        timestamp: DateTime.tryParse(map['timestamp'] as String? ?? '') ??
            DateTime.now(),
      );
}

enum HomeBgMode { blackDefault, image, videoLoop }

enum WelcomeBgMode { liquidGlass, monochrome, image, videoLoop }

class LumoraAppState extends ChangeNotifier {
  static const _dbUsersKey = 'lumora_local_db_users_v9';
  static const _sessionUsernameKey = 'lumora_active_username_v9';
  static const _settingsKey = 'lumora_settings_v9';
  static const _historyKey = 'lumora_history_v9';

  final Map<String, LumoraUserAccount> _usersByUsername = {};
  LumoraUserAccount? currentUser;

  HomeBgMode homeBgMode = HomeBgMode.blackDefault;
  String? homeMediaPath;

  WelcomeBgMode welcomeBgMode = WelcomeBgMode.liquidGlass;
  String? welcomeMediaPath;
  double welcomeGlassBlur = 20.0;
  double welcomeGlassOpacity = 0.14;
  double welcomeScrimOpacity = 0.25;

  String? developerBannerPath;
  String? developerAvatarPath;
  bool isFollowingDeveloperTiktok = false;

  String defaultExportResolution = '4K UHD (3840x2160)';
  bool autoSaveToGallery = true;
  bool watermarkEnabled = false;
  bool highPerformanceGpu = true;
  bool hapticFeedback = true;

  List<EditHistoryItem> history = [];

  String _normalizeUsername(String raw) {
    final trimmed = raw.trim().toLowerCase();
    return trimmed.startsWith('@') ? trimmed.substring(1) : trimmed;
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    final rawUsers = prefs.getString(_dbUsersKey);
    if (rawUsers != null) {
      try {
        final decoded = jsonDecode(rawUsers) as Map<String, dynamic>;
        decoded.forEach((key, value) {
          final normKey = _normalizeUsername(key);
          _usersByUsername[normKey] =
              LumoraUserAccount.fromJson(value as Map<String, dynamic>);
        });
      } catch (_) {}
    }

    final activeUser = prefs.getString(_sessionUsernameKey);
    if (activeUser != null) {
      final normActive = _normalizeUsername(activeUser);
      final acc = _usersByUsername[normActive];
      if (acc != null && acc.isVerified) {
        currentUser = acc;
      }
    }

    final rawSettings = prefs.getString(_settingsKey);
    if (rawSettings != null) {
      try {
        final s = jsonDecode(rawSettings) as Map<String, dynamic>;
        homeBgMode = HomeBgMode.values.firstWhere(
          (e) => e.name == s['homeBgMode'],
          orElse: () => HomeBgMode.blackDefault,
        );
        homeMediaPath = s['homeMediaPath'] as String?;
        welcomeBgMode = WelcomeBgMode.values.firstWhere(
          (e) => e.name == s['welcomeBgMode'],
          orElse: () => WelcomeBgMode.liquidGlass,
        );
        welcomeMediaPath = s['welcomeMediaPath'] as String?;
        welcomeGlassBlur =
            ((s['welcomeGlassBlur'] as num?)?.toDouble() ?? 20.0)
                .clamp(4.0, 35.0);
        welcomeGlassOpacity =
            ((s['welcomeGlassOpacity'] as num?)?.toDouble() ?? 0.14)
                .clamp(0.04, 0.45);
        welcomeScrimOpacity =
            ((s['welcomeScrimOpacity'] as num?)?.toDouble() ?? 0.25)
                .clamp(0.0, 0.85);
        developerBannerPath = s['developerBannerPath'] as String?;
        developerAvatarPath = s['developerAvatarPath'] as String?;
        isFollowingDeveloperTiktok =
            s['isFollowingDeveloperTiktok'] as bool? ?? false;
        defaultExportResolution =
            s['defaultExportResolution'] as String? ?? '4K UHD (3840x2160)';
        autoSaveToGallery = s['autoSaveToGallery'] as bool? ?? true;
        watermarkEnabled = s['watermarkEnabled'] as bool? ?? false;
        highPerformanceGpu = s['highPerformanceGpu'] as bool? ?? true;
        hapticFeedback = s['hapticFeedback'] as bool? ?? true;
      } catch (_) {}
    }

    final rawHistory = prefs.getString(_historyKey);
    if (rawHistory != null) {
      try {
        final list = jsonDecode(rawHistory) as List<dynamic>;
        history = list
            .map((e) => EditHistoryItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }
    if (history.isEmpty) {
      history = [
        EditHistoryItem(
          id: 'init_1',
          title: 'Vinyl Polaroid Trio 4K',
          preset: 'AUTO AI HD',
          resolution: '4K UHD',
          songTitle: 'Midnight Velvet 4K',
          timestamp: DateTime.now().subtract(const Duration(hours: 2)),
        ),
        EditHistoryItem(
          id: 'init_2',
          title: 'Kunst 1979 Vintage Frame',
          preset: 'HDR+',
          resolution: '4K UHD',
          songTitle: 'Senja di Bandung',
          timestamp: DateTime.now().subtract(const Duration(days: 1)),
        ),
      ];
    }
    notifyListeners();
  }

  String _hashPassword(String raw) =>
      sha256.convert(utf8.encode('LUMORA_SALT_$raw')).toString();

  Future<void> _persistDatabase() async {
    final prefs = await SharedPreferences.getInstance();
    final map = <String, dynamic>{};
    _usersByUsername.forEach((k, v) => map[k] = v.toJson());
    await prefs.setString(_dbUsersKey, jsonEncode(map));
    if (currentUser != null) {
      await prefs.setString(
        _sessionUsernameKey,
        _normalizeUsername(currentUser!.username),
      );
    } else {
      await prefs.remove(_sessionUsernameKey);
    }
  }

  Future<void> _persistSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _settingsKey,
      jsonEncode({
        'homeBgMode': homeBgMode.name,
        'homeMediaPath': homeMediaPath,
        'welcomeBgMode': welcomeBgMode.name,
        'welcomeMediaPath': welcomeMediaPath,
        'welcomeGlassBlur': welcomeGlassBlur,
        'welcomeGlassOpacity': welcomeGlassOpacity,
        'welcomeScrimOpacity': welcomeScrimOpacity,
        'developerBannerPath': developerBannerPath,
        'developerAvatarPath': developerAvatarPath,
        'isFollowingDeveloperTiktok': isFollowingDeveloperTiktok,
        'defaultExportResolution': defaultExportResolution,
        'autoSaveToGallery': autoSaveToGallery,
        'watermarkEnabled': watermarkEnabled,
        'highPerformanceGpu': highPerformanceGpu,
        'hapticFeedback': hapticFeedback,
      }),
    );
  }

  Future<void> addHistory(EditHistoryItem item) async {
    history.insert(0, item);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyKey,
      jsonEncode(history.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<String?> registerAccount({
    required String fullName,
    required String username,
    required String password,
  }) async {
    final cleanName = fullName.trim();
    final cleanUser = _normalizeUsername(username);
    if (cleanName.length < 2) return 'Nama minimal 2 karakter.';
    if (cleanUser.length < 3) return 'Username minimal 3 karakter.';
    if (!RegExp(r'^[a-z0-9._]+$').hasMatch(cleanUser)) {
      return 'Username hanya boleh huruf, angka, titik, atau garis bawah.';
    }
    if (password.length != 8) return 'Kata sandi wajib tepat 8 digit.';
    if (_usersByUsername.containsKey(cleanUser)) {
      return 'Username sudah terdaftar di database. Silakan Masuk.';
    }

    final account = LumoraUserAccount(
      id: 'USR-${DateTime.now().millisecondsSinceEpoch}',
      fullName: cleanName,
      username: cleanUser,
      passwordHash: _hashPassword(password),
      isVerified: false,
      createdAt: DateTime.now(),
    );
    _usersByUsername[cleanUser] = account;
    await _persistDatabase();
    return null;
  }

  String? validateCredentials({
    required String fullName,
    required String username,
    required String password,
  }) {
    final cleanName = fullName.trim();
    final cleanUser = _normalizeUsername(username);
    if (cleanName.isEmpty || cleanUser.isEmpty) {
      return 'Nama dan username wajib diisi.';
    }
    if (password.length != 8) return 'Kata sandi wajib tepat 8 digit.';
    final existing = _usersByUsername[cleanUser];
    if (existing == null) {
      return 'Akun tidak ditemukan di database. Silakan Daftar terlebih dahulu.';
    }
    if (existing.fullName.toLowerCase() != cleanName.toLowerCase()) {
      return 'Nama tidak cocok dengan data username di database.';
    }
    if (existing.passwordHash != _hashPassword(password)) {
      return 'Kata sandi salah.';
    }
    return null;
  }

  Future<void> completeOtpVerification(String username) async {
    final cleanUser = _normalizeUsername(username);
    final existing = _usersByUsername[cleanUser];
    if (existing == null) return;
    final verified = LumoraUserAccount(
      id: existing.id,
      fullName: existing.fullName,
      username: existing.username,
      passwordHash: existing.passwordHash,
      isVerified: true
      bio: existing.bio,
      badge: existing.badge,
      avatarPath: existing.avatarPath,
      bannerPath: existing.bannerPath,
      createdAt: existing.createdAt,
    );
    _usersByUsername[cleanUser] = verified;
    currentUser = verified;
    await _persistDatabase();
    notifyListeners();
  }

  Future<void> updateProfile({
    String? fullName,
    String? handle,
    String? bio,
    String? avatarPath,
    String? bannerPath,
  }) async {
    if (currentUser == null) return;
    final nextUsername = (handle != null && handle.trim().isNotEmpty)
        ? _normalizeUsername(handle)
        : currentUser!.username;
    final updated = LumoraUserAccount(
      id: currentUser!.id,
      fullName: (fullName != null && fullName.trim().isNotEmpty)
          ? fullName.trim()
          : currentUser!.fullName,
      username: nextUsername.isEmpty ? currentUser!.username : nextUsername,
      passwordHash: currentUser!.passwordHash,
      isVerified: currentUser!.isVerified,
      bio: bio != null ? bio.trim() : currentUser!.bio,
      badge: currentUser!.badge,
      avatarPath: avatarPath ?? currentUser!.avatarPath,
      bannerPath: bannerPath ?? currentUser!.bannerPath,
      createdAt: currentUser!.createdAt,
    );
    _usersByUsername.remove(_normalizeUsername(currentUser!.username));
    _usersByUsername[_normalizeUsername(updated.username)] = updated;
    currentUser = updated;
    await _persistDatabase();
    notifyListeners();
  }

  Future<void> logout() async {
    currentUser = null;
    await _persistDatabase();
    notifyListeners();
  }

  Future<void> updateSettings(VoidCallback fn) async {
    fn();
    await _persistSettings();
    notifyListeners();
  }
}

// ============================================================================
// 3. ROOT APP, AUTH PAGE (NAME, USERNAME, PASSWORD ONLY) & MAIN SHELL
// ============================================================================

class LumoraRootApp extends StatelessWidget {
  final LumoraAppState state;

  const LumoraRootApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        final destination = state.currentUser != null
            ? LumoraMainShell(state: state)
            : LumoraAuthPage(state: state);
        return MaterialApp(
          title: 'LUMORA',
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark().copyWith(
            scaffoldBackgroundColor: Colors.black,
            colorScheme: const ColorScheme.dark(
              primary: Colors.white,
              surface: Color(0xFF141416),
            ),
          ),
          home: LumoraLoadingScreen(nextPage: destination),
        );
      },
    );
  }
}

class LumoraAuthPage extends StatefulWidget {
  final LumoraAppState state;

  const LumoraAuthPage({super.key, required this.state});

  @override
  State<LumoraAuthPage> createState() => _LumoraAuthPageState();
}

class _LumoraAuthPageState extends State<LumoraAuthPage> {
  final _nameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  String? _errorText;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitAuth() async {
    setState(() => _errorText = null);
    final name = _nameCtrl.text.trim();
    final username = _usernameCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (_isRegisterMode) {
      final err = await widget.state.registerAccount(
        fullName: name,
        username: username,
        password: password,
      );
      if (err != null) {
        setState(() => _errorText = err);
        return;
      }
    } else {
      final err = widget.state.validateCredentials(
        fullName: name,
        username: username,
        password: password,
      );
      if (err != null) {
        setState(() => _errorText = err);
        return;
      }
    }

    if (!mounted) return;
    await _showOtpVerificationSheet(username: username);
  }

  Future<void> _showOtpVerificationSheet({required String username}) async {
    final generatedOtp = (100000 + Random.secure().nextInt(900000)).toString();
    final otpCtrl = TextEditingController();
    String? otpError;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF141416),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: const BorderSide(color: Colors.white24),
              ),
              title: Text(
                'VERIFIKASI OTP AKUN',
                style: LumoraTypography.heading(fontSize: 15),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kode OTP 6 digit untuk akun:\n@$username',
                    style: LumoraTypography.body(fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Text(
                      'KODE OTP: $generatedOtp',
                      textAlign: TextAlign.center,
                      style: LumoraTypography.heading(
                        fontSize: 14,
                        letterSpacing: 2.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: otpCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    style: LumoraTypography.heading(
                      fontSize: 15,
                      letterSpacing: 4,
                    ),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: 'Masukkan 6 digit OTP',
                      hintStyle: LumoraTypography.body(
                        fontSize: 12,
                        color: Colors.white38,
                      ),
                      filled: true,
                      fillColor: Colors.black,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Colors.white24),
                      ),
                    ),
                  ),
                  if (otpError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      otpError!,
                      style: LumoraTypography.body(
                        fontSize: 12,
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    'BATAL',
                    style: LumoraTypography.heading(
                      fontSize: 12,
                      color: Colors.white60,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () async {
                    if (otpCtrl.text.trim() != generatedOtp) {
                      setDialogState(() => otpError = 'Kode OTP tidak cocok.');
                      return;
                    }
                    await widget.state.completeOtpVerification(username);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: Text(
                    'MASUK',
                    style: LumoraTypography.heading(
                      fontSize: 12,
                      color: Colors.black,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _glassField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    int? maxLength,
    Widget? suffix,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      maxLength: maxLength,
      style: LumoraTypography.body(fontSize: 13, color: Colors.white),
      decoration: InputDecoration(
        counterText: '',
        hintText: hint,
        hintStyle: LumoraTypography.body(fontSize: 12, color: Colors.white54),
        prefixIcon: Icon(icon, color: Colors.white60, size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.06),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.white54),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const LumoraBrandIcon(size: 74, borderRadius: 20),
                const SizedBox(height: 12),
                Text('LUMORA', style: LumoraTypography.logo(fontSize: 22)),
                const SizedBox(height: 24),
                LiquidGlassBox(
                  borderRadius: 26,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _isRegisterMode
                            ? 'DAFTAR DATABASE AKUN'
                            : 'MASUK DATABASE AKUN',
                        textAlign: TextAlign.center,
                        style: LumoraTypography.heading(fontSize: 15),
                      ),
                      const SizedBox(height: 18),
                      _glassField(
                        controller: _nameCtrl,
                        hint: 'Nama',
                        icon: Icons.badge_outlined,
                      ),
                      const SizedBox(height: 12),
                      _glassField(
                        controller: _usernameCtrl,
                        hint: 'Username',
                        icon: Icons.person_outline,
                      ),
                      const SizedBox(height: 12),
                      _glassField(
                        controller: _passwordCtrl,
                        hint: 'Kata Sandi (8 Digit)',
                        icon: Icons.lock_outline,
                        obscure: _obscurePassword,
                        maxLength: 8,
                        suffix: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: Colors.white60,
                            size: 20,
                          ),
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                        ),
                      ),
                      if (_errorText != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _errorText!,
                          style: LumoraTypography.body(
                            fontSize: 12,
                            color: Colors.redAccent,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _submitAuth,
                        child: Text(
                          _isRegisterMode
                              ? 'SIMPAN & VERIFIKASI OTP'
                              : 'MASUK & VERIFIKASI OTP',
                          style: LumoraTypography.heading(
                            fontSize: 12.5,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      GestureDetector(
                        onTap: () => setState(() {
                          _isRegisterMode = !_isRegisterMode;
                          _errorText = null;
                        }),
                        child: Text(
                          _isRegisterMode
                              ? 'Sudah punya akun di database? Masuk'
                              : 'Belum punya akun di database? Daftar',
                          textAlign: TextAlign.center,
                          style: LumoraTypography.body(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LumoraMainShell extends StatefulWidget {
  final LumoraAppState state;

  const LumoraMainShell({super.key, required this.state});

  @override
  State<LumoraMainShell> createState() => _LumoraMainShellState();
}

class _LumoraMainShellState extends State<LumoraMainShell> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      LumoraHomeTab(state: widget.state),
      LumoraTemplateStudioTab(state: widget.state),
      LumoraIphoneCameraTab(state: widget.state),
      LumoraHistoryTab(state: widget.state),
      LumoraProfileTab(state: widget.state),
    ];

    return Scaffold(
      backgroundColor: Colors.black,
      extendBody: true,
      drawer: _buildFullDrawer(context),
      appBar: _selectedIndex == 2
          ? null
          : AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              foregroundColor: Colors.white,
              title: Row(
                children: [
                  const LumoraBrandIcon(size: 30, borderRadius: 8),
                  const SizedBox(width: 10),
                  Text('LUMORA', style: LumoraTypography.logo(fontSize: 18)),
                ],
              ),
            ),
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
        child: LiquidGlassBox(
          borderRadius: 28,
          blurSigma: 22,
          glassOpacity: 0.14,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(0, Icons.home_rounded, 'HOME'),
              _navItem(1, Icons.layers_rounded, 'TEMPLATE'),
              _navItem(2, Icons.camera_alt_rounded, 'KAMERA'),
              _navItem(3, Icons.history_rounded, 'RIWAYAT'),
              _navItem(4, Icons.person_rounded, 'PROFIL'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    final isSelected = _selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 10 : 8,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.white.withValues(alpha: 0.18)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: isSelected
              ? Border.all(color: Colors.white.withValues(alpha: 0.28))
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : Colors.white60,
              size: 20,
            ),
            if (isSelected) ...[
              const SizedBox(width: 5),
              Text(
                label,
                style: LumoraTypography.heading(
                  fontSize: 10.5,
                  color: Colors.white,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Drawer _buildFullDrawer(BuildContext context) {
    final user = widget.state.currentUser!;
    return Drawer(
      backgroundColor: Colors.transparent,
      child: LiquidGlassBox(
        borderRadius: 0,
        blurSigma: 24,
        glassOpacity: 0.15,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 12),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.fullName,
                      style: LumoraTypography.logo(fontSize: 18),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${user.handle} • TERVERIFIKASI',
                      style: LumoraTypography.body(fontSize: 11),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white12),
              _drawerTile(context, Icons.settings_outlined, 'PENGATURAN', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LumoraSettingsPage(state: widget.state),
                  ),
                );
              }),
              _drawerTile(context, Icons.info_outline, 'TENTANG APLIKASI', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LumoraAboutPage(state: widget.state),
                  ),
                );
              }),
              _drawerTile(
                  context, Icons.menu_book_outlined, 'CARA MENGGUNAKAN', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LumoraTutorialPage(),
                  ),
                );
              }),
              _drawerTile(
                  context, Icons.auto_fix_high, 'PANDUAN PRESET AI', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const LumoraPresetGuidePage(),
                  ),
                );
              }),
              _drawerTile(context, Icons.help_outline, 'BANTUAN & FAQ', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const LumoraHelpAndPrivacyPage(isPrivacy: false),
                  ),
                );
              }),
              _drawerTile(
                  context, Icons.shield_outlined, 'PRIVASI & KEAMANAN', () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const LumoraHelpAndPrivacyPage(isPrivacy: true),
                  ),
                );
              }),
              _drawerTile(context, Icons.star_outline, 'RATE APP', () {
                showRateAppDialog(context);
              }),
              const Divider(color: Colors.white12),
              _drawerTile(context, Icons.logout, 'LOGOUT', () async {
                await widget.state.logout();
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _drawerTile(
    BuildContext context,
    IconData icon,
    String title,
    VoidCallback action,
  ) {
    return ListTile(
      leading: Icon(icon, color: Colors.white70),
      title: Text(title, style: LumoraTypography.heading(fontSize: 13)),
      onTap: () {
        Navigator.pop(context);
        action();
      },
    );
  }
}

// ============================================================================
// 4. HOME TAB & BEFORE/AFTER HD DEMOS (FIGURATIVE & ANIMAL SCENES)
// ============================================================================

class LumoraHomeTab extends StatefulWidget {
  final LumoraAppState state;

  const LumoraHomeTab({super.key, required this.state});

  @override
  State<LumoraHomeTab> createState() => _LumoraHomeTabState();
}

class _LumoraHomeTabState extends State<LumoraHomeTab> {
  VideoPlayerController? _homeVideoCtrl;
  String? _activeHomeVideo;
  bool _homeVideoReady = false;

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_syncHomeVideo);
    _syncHomeVideo();
  }

  @override
  void dispose() {
    widget.state.removeListener(_syncHomeVideo);
    _homeVideoCtrl?.dispose();
    super.dispose();
  }

  Future<void> _syncHomeVideo() async {
    final shouldPlay = widget.state.homeBgMode == HomeBgMode.videoLoop &&
        widget.state.homeMediaPath != null;
    if (!shouldPlay) {
      await _homeVideoCtrl?.dispose();
      _homeVideoCtrl = null;
      _activeHomeVideo = null;
      if (mounted) setState(() => _homeVideoReady = false);
      return;
    }
    final path = widget.state.homeMediaPath!;
    if (_activeHomeVideo == path && _homeVideoCtrl != null) return;

    await _homeVideoCtrl?.dispose();
    final file = File(path);
    if (!await file.exists()) return;
    final ctrl = VideoPlayerController.file(file);
    _activeHomeVideo = path;
    _homeVideoCtrl = ctrl;
    await ctrl.initialize();
    await ctrl.setLooping(true);
    await ctrl.setVolume(0);
    await ctrl.play();
    if (mounted) setState(() => _homeVideoReady = true);
  }

  Widget _buildHomeBg() {
    final s = widget.state;
    if (s.homeBgMode == HomeBgMode.image &&
        s.homeMediaPath != null &&
        File(s.homeMediaPath!).existsSync()) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.file(File(s.homeMediaPath!), fit: BoxFit.cover),
          Container(color: Colors.black.withValues(alpha: 0.45)),
        ],
      );
    }
    if (s.homeBgMode == HomeBgMode.videoLoop &&
        _homeVideoReady &&
        _homeVideoCtrl != null) {
      final sz = _homeVideoCtrl!.value.size;
      return Stack(
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: sz.width > 0 ? sz.width : 1280,
              height: sz.height > 0 ? sz.height : 720,
              child: VideoPlayer(_homeVideoCtrl!),
            ),
          ),
          Container(color: Colors.black.withValues(alpha: 0.45)),
        ],
      );
    }
    return Container(color: Colors.black);
  }

  @override
  Widget build(BuildContext context) {
    final demos = [
      (
        'DEMO 01 • FIGURATIF PORTRAIT 4K',
        'Rekonstruksi figur siluet & pencahayaan tajam',
        0,
      ),
      (
        'DEMO 02 • SATWA RUSA HUTAN HDR+',
        'Detail tanduk, bulu hewan & cahaya senja',
        1,
      ),
      (
        'DEMO 03 • ELANG & ANGKASA 4K',
        'Ketajaman sayap burung & kontras awan',
        2,
      ),
      (
        'DEMO 04 • KUCING & FIGURATIF STUDIO',
        'Pemulihan tekstur bulu & kontur subjek',
        3,
      ),
    ];

    return Stack(
      children: [
        Positioned.fill(child: _buildHomeBg()),
        SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              LumoraWelcomeCard(state: widget.state),
              const SizedBox(height: 18),
              Text(
                'GALERI DEMO AI UPSCALER (BEFORE & AFTER)',
                style: LumoraTypography.heading(
                  fontSize: 12,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 12),
              ...demos.map(
                (d) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: LumoraHdComparisonDemo(
                    title: d.$1,
                    subtitle: d.$2,
                    sceneVariant: d.$3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class LumoraWelcomeCard extends StatefulWidget {
  final LumoraAppState state;

  const LumoraWelcomeCard({super.key, required this.state});

  @override
  State<LumoraWelcomeCard> createState() => _LumoraWelcomeCardState();
}

class _LumoraWelcomeCardState extends State<LumoraWelcomeCard> {
  VideoPlayerController? _cardVideoCtrl;
  String? _activeCardVideo;
  bool _cardVideoReady = false;

  @override
  void initState() {
    super.initState();
    widget.state.addListener(_syncCardVideo);
    _syncCardVideo();
  }

  @override
  void dispose() {
    widget.state.removeListener(_syncCardVideo);
    _cardVideoCtrl?.dispose();
    super.dispose();
  }

  Future<void> _syncCardVideo() async {
    final shouldPlay = widget.state.welcomeBgMode == WelcomeBgMode.videoLoop &&
        widget.state.welcomeMediaPath != null;
    if (!shouldPlay) {
      await _cardVideoCtrl?.dispose();
      _cardVideoCtrl = null;
      _activeCardVideo = null;
      if (mounted) setState(() => _cardVideoReady = false);
      return;
    }
    final path = widget.state.welcomeMediaPath!;
    if (_activeCardVideo == path && _cardVideoCtrl != null) return;

    await _cardVideoCtrl?.dispose();
    final file = File(path);
    if (!await file.exists()) return;
    final ctrl = VideoPlayerController.file(file);
    _activeCardVideo = path;
    _cardVideoCtrl = ctrl;
    await ctrl.initialize();
    await ctrl.setLooping(true);
    await ctrl.setVolume(0);
    await ctrl.play();
    if (mounted) setState(() => _cardVideoReady = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final userName = s.currentUser?.fullName ?? 'Kreator';

    Widget mediaLayer;
    if (s.welcomeBgMode == WelcomeBgMode.monochrome) {
      mediaLayer = Container(color: const Color(0xFF1C1C1E));
    } else if (s.welcomeBgMode == WelcomeBgMode.image &&
        s.welcomeMediaPath != null &&
        File(s.welcomeMediaPath!).existsSync()) {
      mediaLayer = Image.file(File(s.welcomeMediaPath!), fit: BoxFit.cover);
    } else if (s.welcomeBgMode == WelcomeBgMode.videoLoop &&
        _cardVideoReady &&
        _cardVideoCtrl != null) {
      final sz = _cardVideoCtrl!.value.size;
      mediaLayer = FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: sz.width > 0 ? sz.width : 1280,
          height: sz.height > 0 ? sz.height : 720,
          child: VideoPlayer(_cardVideoCtrl!),
        ),
      );
    } else {
      mediaLayer = Container(color: const Color(0xFF111113));
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          Positioned.fill(child: mediaLayer),
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: s.welcomeScrimOpacity),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: LiquidGlassBox(
              borderRadius: 20,
              blurSigma: s.welcomeGlassBlur,
              glassOpacity: s.welcomeGlassOpacity,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Text(
                          'NEURAL UPSCALER 4.0',
                          style: LumoraTypography.body(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => LumoraSettingsPage(state: s),
                            ),
                          );
                        },
                        child: LiquidGlassBox(
                          borderRadius: 12,
                          blurSigma: 12,
                          glassOpacity: 0.2,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.wallpaper,
                                  size: 14, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(
                                'ATUR BG',
                                style: LumoraTypography.heading(fontSize: 9.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'SELAMAT DATANG, $userName DI LUMORA!',
                    style: LumoraTypography.logo(fontSize: 17),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tingkatkan ketajaman foto & video hingga resolusi Ultra HDR 4K dalam satu sentuhan.',
                    style: LumoraTypography.body(fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LumoraHdComparisonDemo extends StatefulWidget {
  final String title;
  final String subtitle;
  final int sceneVariant;

  const LumoraHdComparisonDemo({
    super.key,
    required this.title,
    required this.subtitle,
    required this.sceneVariant,
  });

  @override
  State<LumoraHdComparisonDemo> createState() => _LumoraHdComparisonDemoState();
}

class _LumoraHdComparisonDemoState extends State<LumoraHdComparisonDemo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loopCtrl;
  bool _manual = false;
  double _split = 0.55;
  String? _pickedMediaPath;

  @override
  void initState() {
    super.initState();
    _loopCtrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 3400 + widget.sceneVariant * 400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _loopCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhotoOrGif() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f != null) {
      setState(() {
        _pickedMediaPath = f.path;
        _manual = true;
      });
    }
  }

  Widget _layer(bool hd) {
    if (_pickedMediaPath != null && File(_pickedMediaPath!).existsSync()) {
      final img = Image.file(
        File(_pickedMediaPath!),
        fit: BoxFit.cover,
        gaplessPlayback: true,
      );
      if (hd) {
        return ColorFiltered(
          colorFilter: const ColorFilter.matrix([
            1.16, 0, 0, 0, 8,
            0, 1.16, 0, 0, 8,
            0, 0, 1.18, 0, 10,
            0, 0, 0, 1, 0,
          ]),
          child: img,
        );
      }
      return ui.ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 4.5, sigmaY: 4.5),
        child: img,
      );
    }
    return CustomPaint(
      painter: _FigurativeAnimalScenePainter(
        isHd: hd,
        variant: widget.sceneVariant,
      ),
      size: Size.infinite,
    );
  }

   @override
  Widget build(BuildContext context) {
    return LiquidGlassBox(
      borderRadius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: LumoraTypography.heading(fontSize: 12),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.subtitle,
                      style: LumoraTypography.body(
                        fontSize: 11,
                        color: Colors.white60,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _pickPhotoOrGif,
                child: Text(
                  'UJI FOTO/GIF',
                  style: LumoraTypography.heading(fontSize: 10.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 155,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AnimatedBuilder(
                animation: _loopCtrl,
                builder: (context, _) {
                  final ratio = _manual ? _split : _loopCtrl.value;
                  return LayoutBuilder(
                    builder: (context, c) {
                      final w = c.maxWidth;
                      final x = (w * ratio).clamp(0.0, w);
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          _layer(false),
                          Positioned(
                            left: 0,
                            top: 0,
                            bottom: 0,
                            width: x,
                            child: ClipRect(
                              child: SizedBox(width: w, child: _layer(true)),
                            ),
                          ),
                          Positioned(
                            left: x - 1,
                            top: 0,
                            bottom: 0,
                            child: Container(width: 2, color: Colors.white),
                          ),
                          Positioned(top: 8, left: 8, child: _tag('HD 4K')),
                          Positioned(top: 8, right: 8, child: _tag('BELUM HD')),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ),
          Slider(
            value: _manual ? _split : _loopCtrl.value,
            activeColor: Colors.white,
            inactiveColor: Colors.white24,
            onChanged: (v) => setState(() {
              _manual = true;
              _split = v;
            }),
          ),
        ],
      ),
    );
  }

  Widget _tag(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          text,
          style: LumoraTypography.heading(fontSize: 9.5, letterSpacing: 0.5),
        ),
      );
}

class _FigurativeAnimalScenePainter extends CustomPainter {
  final bool isHd;
  final int variant;

  _FigurativeAnimalScenePainter({required this.isHd, required this.variant});

  @override
  void paint(Canvas canvas, Size size) {
    final palettes = [
      [const Color(0xFF161B33), const Color(0xFF2B3A67), const Color(0xFFE07A5F)],
      [const Color(0xFF132A13), const Color(0xFF2D6A4F), const Color(0xFFD8A47F)],
      [const Color(0xFF1D2D44), const Color(0xFF3E5C76), const Color(0xFFF0EBD8)],
      [const Color(0xFF261428), const Color(0xFF542344), const Color(0xFFF4A261)],
    ];
    final colors = palettes[variant % palettes.length];
    final bg = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isHd
            ? colors
            : colors.map((c) => c.withValues(alpha: 0.55)).toList(),
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);

    final sunOrMoon = Paint()
      ..color = isHd
          ? Colors.white.withValues(alpha: 0.9)
          : Colors.white.withValues(alpha: 0.25)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, isHd ? 2 : 18);
    canvas.drawCircle(
      Offset(size.width * 0.75, size.height * 0.28),
      isHd ? 18 : 26,
      sunOrMoon,
    );

    final fgPaint = Paint()
      ..color = isHd
          ? Colors.white.withValues(alpha: 0.92)
          : Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, isHd ? 0.5 : 9);

    final cx = size.width * 0.42;
    final cy = size.height * 0.58;

    switch (variant % 4) {
      case 0:
        canvas.drawCircle(Offset(cx, cy - 34), 12, fgPaint);
        final robe = Path()
          ..moveTo(cx - 18, cy + 36)
          ..quadraticCurveTo(cx - 10, cy - 16, cx, cy - 18)
          ..quadraticCurveTo(cx + 12, cy - 16, cx + 20, cy + 36)
          ..close();
        canvas.drawPath(robe, fgPaint);
        break;

      case 1:
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx, cy + 12), width: 52, height: 26),
          fgPaint,
        );
        canvas.drawCircle(Offset(cx + 22, cy - 6), 11, fgPaint);
        final antlerPaint = Paint()
          ..color = fgPaint.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = isHd ? 2.4 : 1.4
          ..maskFilter = fgPaint.maskFilter;
        canvas.drawLine(
            Offset(cx + 20, cy - 15), Offset(cx + 14, cy - 34), antlerPaint);
        canvas.drawLine(
            Offset(cx + 17, cy - 25), Offset(cx + 26, cy - 32), antlerPaint);
        canvas.drawLine(
            Offset(cx + 24, cy - 15), Offset(cx + 32, cy - 32), antlerPaint);
        break;

      case 2:
        final wing = Path()
          ..moveTo(cx - 46, cy - 10)
          ..quadraticCurveTo(cx - 18, cy - 32, cx, cy - 6)
          ..quadraticCurveTo(cx + 18, cy - 32, cx + 46, cy - 10)
          ..quadraticCurveTo(cx + 16, cy + 6, cx, cy + 14)
          ..quadraticCurveTo(cx - 16, cy + 6, cx - 46, cy - 10)
          ..close();
        canvas.drawPath(wing, fgPaint);
        break;

      default:
        canvas.drawCircle(Offset(cx - 14, cy - 26), 10, fgPaint);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset(cx - 14, cy + 8), width: 24, height: 42),
            const Radius.circular(10),
          ),
          fgPaint,
        );
        canvas.drawCircle(Offset(cx + 24, cy + 10), 11, fgPaint);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(cx + 24, cy + 26), width: 26, height: 18),
          fgPaint,
        );
        break;
    }

    if (isHd) {
      final line = Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..strokeWidth = 1;
      canvas.drawLine(
        Offset(0, size.height * 0.78),
        Offset(size.width, size.height * 0.78),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _FigurativeAnimalScenePainter oldDelegate) =>
      oldDelegate.isHd != isHd || oldDelegate.variant != variant;
}

// ============================================================================
// 5. POLAROID TEMPLATE STUDIO, + HD IN, AUDIO & SOCIAL EXPORT
// ============================================================================

Future<void> showExportPlatformSheet(
  BuildContext context, {
  required String projectTitle,
  String? filePath,
  String? songTitle,
}) async {
  String selectedResolution = '4K UHD (3840x2160)';
  final targets = [
    ('TIKTOK', Icons.music_note_rounded),
    ('INSTAGRAM', Icons.camera_alt_outlined),
    ('YOUTUBE', Icons.play_circle_outline),
    ('WHATSAPP', Icons.chat_bubble_outline),
  ];

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: const EdgeInsets.all(14),
            child: LiquidGlassBox(
              borderRadius: 26,
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'EKSPOR & BAGIKAN: $projectTitle',
                    style: LumoraTypography.heading(fontSize: 13.5),
                  ),
                  if (songTitle != null && songTitle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Audio: $songTitle',
                      style: LumoraTypography.body(
                        fontSize: 11,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: selectedResolution,
                    dropdownColor: const Color(0xFF1C1C1E),
                    style: LumoraTypography.body(
                      fontSize: 12,
                      color: Colors.white,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Resolusi Ekspor',
                      labelStyle: LumoraTypography.body(fontSize: 11),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: '1080p Full HD',
                        child: Text('1080p Full HD'),
                      ),
                      DropdownMenuItem(
                        value: '2K QHD',
                        child: Text('2K QHD'),
                      ),
                      DropdownMenuItem(
                        value: '4K UHD (3840x2160)',
                        child: Text('4K UHD (3840x2160)'),
                      ),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setModalState(() => selectedResolution = val);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'PILIH PLATFORM TUJUAN',
                    style: LumoraTypography.heading(
                      fontSize: 11,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: targets.map((t) {
                      return ActionChip(
                        avatar: Icon(t.$2, size: 17, color: Colors.black),
                        backgroundColor: Colors.white,
                        label: Text(
                          t.$1,
                          style: LumoraTypography.heading(
                            fontSize: 11,
                            color: Colors.black,
                          ),
                        ),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          final songInfo = (songTitle != null &&
                                  songTitle.isNotEmpty)
                              ? ' | Audio: $songTitle'
                              : '';
                          final caption =
                              '$projectTitle • LUMORA ($selectedResolution)$songInfo • ${t.$1}';
                          if (filePath != null && File(filePath).existsSync()) {
                            await SharePlus.instance.share(
                              ShareParams(
                                files: [XFile(filePath)],
                                text: caption,
                              ),
                            );
                          } else {
                            await SharePlus.instance.share(
                              ShareParams(text: caption),
                            );
                          }
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

enum PolaroidPresetStyle {
  vinylStereo,
  comicCrimson,
  silverDigicam,
  kunstVintage,
  classicStudio,
  midnightGold,
}

class LumoraSongTrack {
  final String title;
  final String artist;
  final String category;
  final String duration;
  final String? localFilePath;

  const LumoraSongTrack({
    required this.title,
    required this.artist,
    required this.category,
    required this.duration,
    this.localFilePath,
  });
}

class LumoraTemplateStudioTab extends StatefulWidget {
  final LumoraAppState state;

  const LumoraTemplateStudioTab({super.key, required this.state});

  @override
  State<LumoraTemplateStudioTab> createState() =>
      _LumoraTemplateStudioTabState();
}

class _LumoraTemplateStudioTabState extends State<LumoraTemplateStudioTab> {
  final GlobalKey _polaroidBoundaryKey = GlobalKey();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final TextEditingController _captionCtrl =
      TextEditingController(text: 'KUNST • 55/1 • 1979');

  PolaroidPresetStyle _presetStyle = PolaroidPresetStyle.vinylStereo;
  String? _photoPath;
  String? _whatsappPngPath;
  bool _aiAutoEnhanced = false;
  bool _hdInActive = false;
  Offset _hdInPos = const Offset(16, 178);
  double _contrastBoost = 1.0;
  double _brightnessOffset = 0.0;

  String _selectedSticker = 'VERIFIED 4K';
  IconData _selectedStickerIcon = Icons.verified;
  String _selectedIosIcon = 'iOS Sparkle';
  IconData _selectedIosGlyph = Icons.auto_awesome;
  Color _selectedIosColor = const Color(0xFFFFD60A);
  Offset _overlayPos = const Offset(18, 18);

  LumoraSongTrack? _selectedSong;
  bool _isPlayingPreview = false;

  static const List<LumoraSongTrack> kBuiltInSongCatalog = [
    LumoraSongTrack(
      title: 'Senja di Bandung',
      artist: 'Drik Acoustic',
      category: 'INDO',
      duration: '0:30',
    ),
    LumoraSongTrack(
      title: 'Langit Kota Kembang',
      artist: 'Nusa Indie',
      category: 'INDO',
      duration: '0:45',
    ),
    LumoraSongTrack(
      title: 'Midnight Velvet 4K',
      artist: 'Aether Wave',
      category: 'BARAT',
      duration: '0:30',
    ),
    LumoraSongTrack(
      title: 'Neon Drive 1984',
      artist: 'Chrome Pulse',
      category: 'BARAT',
      duration: '0:40',
    ),
    LumoraSongTrack(
      title: 'Viral Aesthetic Beat',
      artist: 'Lumora SoundLab',
      category: 'VIRAL',
      duration: '0:15',
    ),
    LumoraSongTrack(
      title: 'Lo-Fi Polaroid Tape',
      artist: 'Analog 55/1',
      category: 'INSTRUMENTAL',
      duration: '0:30',
    ),
  ];

  static const List<(String, IconData)> kBuiltInStickers = [
    ('VERIFIED 4K', Icons.verified),
    ('ULTRA HDR+', Icons.hdr_plus),
    ('STEREO VINYL', Icons.album),
    ('FILM ARCHIVE', Icons.photo_camera_back),
    ('STUDIO PROOF', Icons.workspace_premium),
  ];

  static const List<(String, IconData, Color)> kIphoneIcons = [
    ('iOS Sparkle', Icons.auto_awesome, Color(0xFFFFD60A)),
    ('iOS Heart', Icons.favorite, Color(0xFFFF375F)),
    ('iOS Star', Icons.star_rounded, Color(0xFFFFCC00)),
    ('iOS Flame', Icons.local_fire_department, Color(0xFFFF9F0A)),
    ('iOS Crown', Icons.workspace_premium, Color(0xFF64D2FF)),
  ];

  @override
  void dispose() {
    _audioPlayer.dispose();
    _captionCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickMainPhoto() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f != null) setState(() => _photoPath = f.path);
  }

  Future<void> _pickWhatsappPngSticker() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f != null) setState(() => _whatsappPngPath = f.path);
  }

  void _toggleHdIn() {
    setState(() {
      _hdInActive = !_hdInActive;
      if (_hdInActive) {
        _contrastBoost = max(_contrastBoost, 1.22);
        _brightnessOffset = max(_brightnessOffset, 10.0);
      }
    });
  }

  void _runAutoAiEdit() {
    setState(() {
      _aiAutoEnhanced = true;
      _hdInActive = true;
      _contrastBoost = 1.22;
      _brightnessOffset = 12.0;
      _selectedSticker = 'AI MASTERED 4K';
      _selectedStickerIcon = Icons.auto_fix_high;
      _selectedIosIcon = 'iOS Sparkle';
      _selectedIosGlyph = Icons.auto_awesome;
      _selectedIosColor = const Color(0xFFFFD60A);
      if (_presetStyle == PolaroidPresetStyle.kunstVintage) {
        _captionCtrl.text = 'KUNST • 55/1 • AI 4K';
      } else if (_presetStyle == PolaroidPresetStyle.vinylStereo) {
        _captionCtrl.text = 'STEREO VINYL • AI HD';
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Edit Otomatis AI + HD IN diterapkan pada Polaroid.'),
      ),
    );
  }

  Future<void> _openSongPickerSheet() async {
    String selectedCat = 'SEMUA';
    String searchQuery = '';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filtered = kBuiltInSongCatalog.where((s) {
              final matchCat =
                  selectedCat == 'SEMUA' || s.category == selectedCat;
              final matchQuery = searchQuery.isEmpty ||
                  s.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
                  s.artist.toLowerCase().contains(searchQuery.toLowerCase());
              return matchCat && matchQuery;
            }).toList();

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
                left: 14,
                right: 14,
                top: 14,
              ),
              child: LiquidGlassBox(
                borderRadius: 26,
                padding: const EdgeInsets.all(18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'PILIH LAGU POLAROID & VIDEO',
                          style: LumoraTypography.heading(fontSize: 13),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                          ),
                          onPressed: () async {
                            final result = await FilePicker.platform.pickFiles(
                              type: FileType.audio,
                            );
                            if (result != null &&
                                result.files.single.path != null) {
                              final file = result.files.single;
                              final customTrack = LumoraSongTrack(
                                title: file.name,
                                artist: 'Audio Perangkat',
                                category: 'LOKAL',
                                duration: 'CUSTOM',
                                localFilePath: file.path,
                              );
                              setState(() => _selectedSong = customTrack);
                              if (file.path != null) {
                                await _audioPlayer.setFilePath(file.path!);
                                await _audioPlayer.play();
                                setState(() => _isPlayingPreview = true);
                              }
                              if (ctx.mounted) Navigator.pop(ctx);
                            }
                          },
                          icon: const Icon(Icons.audio_file, size: 15),
                          label: Text(
                            'FILE HP',
                            style: LumoraTypography.heading(
                              fontSize: 10,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      style: LumoraTypography.body(
                        fontSize: 12,
                        color: Colors.white,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Cari judul lagu Indo, Barat, Viral...',
                        hintStyle: LumoraTypography.body(
                          fontSize: 11.5,
                          color: Colors.white54,
                        ),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: Colors.white60,
                          size: 18,
                        ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.08),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (v) => setModalState(() => searchQuery = v),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children:
                            ['SEMUA', 'INDO', 'BARAT', 'VIRAL', 'INSTRUMENTAL']
                                .map((cat) {
                          final sel = selectedCat == cat;
                          return Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(
                                cat,
                                style: LumoraTypography.heading(
                                  fontSize: 9.5,
                                  color: sel ? Colors.black : Colors.white,
                                ),
                              ),
                              selected: sel,
                              selectedColor: Colors.white,
                              backgroundColor: const Color(0xFF1C1C1E),
                              onSelected: (_) =>
                                  setModalState(() => selectedCat = cat),
                                                          ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 200,
                      child: ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (_, i) {
                          final track = filtered[i];
                          final active = _selectedSong?.title == track.title;
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              active ? Icons.equalizer : Icons.music_note,
                              color: Colors.white,
                            ),
                            title: Text(
                              track.title,
                              style: LumoraTypography.heading(fontSize: 12),
                            ),
                            subtitle: Text(
                              '${track.artist} • ${track.category} • ${track.duration}',
                              style: LumoraTypography.body(fontSize: 10.5),
                            ),
                            trailing: active
                                ? const Icon(Icons.check_circle,
                                    color: Colors.white)
                                : null,
                            onTap: () {
                              setState(() => _selectedSong = track);
                              Navigator.pop(ctx);
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<String?> _renderAndSavePolaroidToGallery() async {
    try {
      final boundary = _polaroidBoundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return null;
      final Uint8List pngBytes = byteData.buffer.asUint8List();

      await Gal.putImageBytes(
        pngBytes,
        name: 'LUMORA_${DateTime.now().millisecondsSinceEpoch}',
      );

      final tempDir = await getTemporaryDirectory();
      final tempFile = File(
        '${tempDir.path}/lumora_polaroid_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await tempFile.writeAsBytes(pngBytes);
      return tempFile.path;
    } catch (_) {
      return null;
    }
  }

  Widget _buildPhotoContent() {
    if (_photoPath != null && File(_photoPath!).existsSync()) {
      final img = Image.file(
        File(_photoPath!),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
      final c = _contrastBoost;
      final b = _brightnessOffset;
      return ColorFiltered(
        colorFilter: ColorFilter.matrix([
          c, 0, 0, 0, b,
          0, c, 0, 0, b,
          0, 0, c, 0, b,
          0, 0, 0, 1, 0,
        ]),
        child: img,
      );
    }

    return Container(
      color: const Color(0xFF0C0C0E),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.add_photo_alternate_outlined,
              color: Colors.white54, size: 30),
          const SizedBox(height: 6),
          Text(
            'KETUK ISI FOTO',
            style: LumoraTypography.body(fontSize: 10.5, color: Colors.white60),
          ),
        ],
      ),
    );
  }

  Widget _buildPolaroidCanvas() {
    Color frameBg;
    Color borderAccent;
    Widget? decorOverlay;

    switch (_presetStyle) {
      case PolaroidPresetStyle.vinylStereo:
        frameBg = const Color(0xFFF3F3F5);
        borderAccent = Colors.white;
        decorOverlay = Positioned(
          left: -48,
          top: 12,
          child: IgnorePointer(
            child: Container(
              width: 155,
              height: 155,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF141416),
                border: Border.all(color: Colors.white24, width: 2),
              ),
              alignment: Alignment.center,
              child: Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
                alignment: Alignment.center,
                child: Text(
                  'STEREO',
                  style: LumoraTypography.body(
                    fontSize: 7.5,
                    color: Colors.black,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        );
        break;

      case PolaroidPresetStyle.comicCrimson:
        frameBg = const Color(0xFF5A161A);
        borderAccent = const Color(0xFF8E242A);
        decorOverlay = Positioned(
          top: 8,
          left: 10,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFD32F2F)),
              ),
              child: Text(
                'COMIC ARCHIVE',
                style: LumoraTypography.heading(
                  fontSize: 9,
                  color: const Color(0xFFFF5252),
                ),
              ),
            ),
          ),
        );
        break;

      case PolaroidPresetStyle.silverDigicam:
        frameBg = const Color(0xFFECEAE4);
        borderAccent = Colors.white;
        decorOverlay = Positioned(
          right: 10,
          top: 10,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.85),
              ),
              child: const Icon(
                Icons.star_rounded,
                color: Colors.black87,
                size: 18,
              ),
            ),
          ),
        );
        break;

      case PolaroidPresetStyle.kunstVintage:
        frameBg = const Color(0xFFE7DFCF);
        borderAccent = const Color(0xFFD5CBB8);
        decorOverlay = Positioned(
          right: 10,
          bottom: 34,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFF4A141C),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '1979',
                style: LumoraTypography.body(
                  fontSize: 9,
                  color: const Color(0xFFE7DFCF),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        );
        break;

        case PolaroidPresetStyle.classicStudio:
        frameBg = Colors.white;
        borderAccent = const Color(0xFFE0E0E0);
        decorOverlay = null;
        break;

      case PolaroidPresetStyle.midnightGold:
        frameBg = const Color(0xFF16161A);
        borderAccent = const Color(0xFFD4AF37);
        decorOverlay = Positioned(
          right: 10,
          top: 10,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFD4AF37),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'GOLD 4K',
                style: LumoraTypography.heading(
                  fontSize: 8.5,
                  color: Colors.black,
                ),
              ),
            ),
          ),
        );
        break;
    }

    
    final isDarkFrame = _presetStyle == PolaroidPresetStyle.comicCrimson ||
        _presetStyle == PolaroidPresetStyle.midnightGold;
    final captionColor = isDarkFrame ? Colors.white : Colors.black87;

    return Center(
      child: RepaintBoundary(
        key: _polaroidBoundaryKey,
        child: Container(
          width: 285,
          decoration: BoxDecoration(
            color: frameBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderAccent, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.55),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: _pickMainPhoto,
                        child: Container(
                          height: 215,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0E0E10),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: _buildPhotoContent(),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _captionCtrl.text,
                        textAlign: TextAlign.center,
                        style: LumoraTypography.heading(
                          fontSize: 12,
                          color: captionColor,
                          ),
                      ),
                      if (_selectedSong != null) ...[
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.music_note,
                                  color: Colors.white, size: 12),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  '${_selectedSong!.title} • ${_selectedSong!.artist}',
                                  overflow: TextOverflow.ellipsis,
                                  style: LumoraTypography.body(
                                    fontSize: 9,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (decorOverlay != null) decorOverlay,
                if (_hdInActive)
                  Positioned(
                    left: _hdInPos.dx,
                    top: _hdInPos.dy,
                    child: GestureDetector(
                      onPanUpdate: (d) {
                        setState(() {
                          _hdInPos = Offset(
                            (_hdInPos.dx + d.delta.dx).clamp(0.0, 175.0),
                            (_hdInPos.dy + d.delta.dy).clamp(0.0, 225.0),
                          );
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.82),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white38),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.add_rounded,
                                color: Colors.white, size: 13),
                            const SizedBox(width: 3),
                            Text(
                              'HD IN',
                              style: LumoraTypography.heading(
                                fontSize: 9.5,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: _overlayPos.dx,
                  top: _overlayPos.dy,
                  child: GestureDetector(
                    onPanUpdate: (d) {
                      setState(() {
                        _overlayPos = Offset(
                          (_overlayPos.dx + d.delta.dx).clamp(0.0, 130.0),
                          (_overlayPos.dy + d.delta.dy).clamp(0.0, 185.0),
                        );
                      });
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_whatsappPngPath != null &&
                            File(_whatsappPngPath!).existsSync())
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Image.file(
                              File(_whatsappPngPath!),
                              width: 58,
                              height: 58,
                              fit: BoxFit.contain,
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white30),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(_selectedStickerIcon,
                                  color: Colors.white, size: 13),
                              const SizedBox(width: 4),
                              Text(
                                _selectedSticker,
                                style: LumoraTypography.body(
                                  fontSize: 9,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Icon(_selectedIosGlyph,
                                  color: _selectedIosColor, size: 14),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 105),
        children: [
          _buildPolaroidCanvas(),
          const SizedBox(height: 16),
          LiquidGlassBox(
            borderRadius: 20,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'STUDIO POLAROID, LAGU & EKSPOR',
                  style: LumoraTypography.heading(fontSize: 12),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                        ),
                        onPressed: _runAutoAiEdit,
                        icon: const Icon(Icons.auto_fix_high, size: 16),
                        label: Text(
                          'AUTO EDIT AI',
                          style: LumoraTypography.heading(
                            fontSize: 10.5,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor:
                            _hdInActive ? Colors.white : Colors.transparent,
                        foregroundColor:
                            _hdInActive ? Colors.black : Colors.white,
                        side: BorderSide(
                          color: _hdInActive ? Colors.white : Colors.white24,
                        ),
                      ),
                      onPressed: _toggleHdIn,
                      icon: const Icon(Icons.add_rounded, size: 17),
                      label: Text(
                        'HD IN',
                        style: LumoraTypography.heading(
                          fontSize: 10.5,
                          color: _hdInActive ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                        ),
                        onPressed: _openSongPickerSheet,
                        icon: const Icon(Icons.music_note, size: 16),
                        label: Text(
                          _selectedSong == null ? 'PILIH LAGU' : 'GANTI LAGU',
                          style: LumoraTypography.heading(fontSize: 10.5),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_selectedSong?.localFilePath != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Lagu Aktif: ${_selectedSong!.title}',
                          style: LumoraTypography.body(fontSize: 11),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          _isPlayingPreview ? Icons.pause : Icons.play_arrow,
                          color: Colors.white,
                        ),
                        onPressed: () async {
                          if (_isPlayingPreview) {
                            await _audioPlayer.pause();
                            setState(() => _isPlayingPreview = false);
                          } else {
                            await _audioPlayer.play();
                            setState(() => _isPlayingPreview = true);
                           }
                        },
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                        ),
                        onPressed: _pickMainPhoto,
                        icon: const Icon(Icons.photo_library, size: 16),
                        label: Text(
                          'GANTI FOTO',
                          style: LumoraTypography.heading(fontSize: 10.5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                        ),
                        onPressed: _pickWhatsappPngSticker,
                        icon: const Icon(Icons.image_outlined, size: 16),
                        label: Text(
                          'PNG WHATSAPP',
                          style: LumoraTypography.heading(fontSize: 10.5),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _captionCtrl,
                  onChanged: (_) => setState(() {}),
                  style: LumoraTypography.body(fontSize: 12, color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Teks Caption Bingkai Polaroid',
                    labelStyle: LumoraTypography.body(fontSize: 11),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.06),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                 const SizedBox(height: 10),
                Text(
                  'KETAJAMAN / KONTRAS MANUAL',
                  style: LumoraTypography.body(
                    fontSize: 10.5,
                    color: Colors.white60,
                  ),
                ),
                Slider(
                  value: _contrastBoost,
                  min: 0.8,
                  max: 1.5,
                  activeColor: Colors.white,
                  onChanged: (v) => setState(() => _contrastBoost = v),
                ),
                Text(
                  'PILIH BINGKAI POLAROID (6 GAYA)',
                  style: LumoraTypography.body(
                    fontSize: 10.5,
                    color: Colors.white60,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _frameChip('VINYL STEREO', PolaroidPresetStyle.vinylStereo),
                    _frameChip('COMIC CRIMSON', PolaroidPresetStyle.comicCrimson),
                    _frameChip('SILVER DIGICAM', PolaroidPresetStyle.silverDigicam),
                    _frameChip('KUNST 1979', PolaroidPresetStyle.kunstVintage),
                    _frameChip('CLASSIC WHITE', PolaroidPresetStyle.classicStudio),
                    _frameChip('MIDNIGHT GOLD', PolaroidPresetStyle.midnightGold),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'STIKER BAWAAN',
                  style: LumoraTypography.body(
                    fontSize: 10.5,
                    color: Colors.white60,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: kBuiltInStickers.map((st) {
                    final sel = _selectedSticker == st.$1;
                    return ChoiceChip(
                      label: Text(
                        st.$1,
                        style: LumoraTypography.body(
                          fontSize: 9.5,
                          color: sel ? Colors.black : Colors.white,
                        ),
                      ),
                      selected: sel,
                      selectedColor: Colors.white24,
                      backgroundColor: const Color(0xFF1C1C1E),
                      onSelected: (_) => setState(() {
                        _selectedIosIcon = ic.$1;
                        _selectedIosGlyph = ic.$2;
                        _selectedIosColor = ic.$3;
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        onPressed: () async {
                          final savedFile =
                              await _renderAndSavePolaroidToGallery();
                          await widget.state.addHistory(
                            EditHistoryItem(
                              id: 'pol_${DateTime.now().millisecondsSinceEpoch}',
                              title: _captionCtrl.text,
                              preset: _presetStyle.name.toUpperCase(),
                              resolution: _aiAutoEnhanced
                                  ? 'AI 4K UHD'
                                  : (_hdInActive ? 'HD IN' : 'STANDARD HD'),
                              songTitle: _selectedSong?.title,
                              mediaPath: savedFile ?? _photoPath,
                              timestamp: DateTime.now(),
                            ),
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                savedFile != null
                                    ? 'Berhasil disimpan ke Galeri HP & Riwayat.'
                                    : 'Tersimpan ke Riwayat (aktifkan izin galeri untuk simpan file).',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.download_rounded, size: 18),
                        label: Text(
                          'SIMPAN GALERI',
                          style: LumoraTypography.heading(
                            fontSize: 10.5,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white38),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                        onPressed: () async {
                          final savedFile =
                              await _renderAndSavePolaroidToGallery();
                          if (!context.mounted) return;
                          await showExportPlatformSheet(
                            context,
                            projectTitle: _captionCtrl.text,
                            filePath: savedFile ?? _photoPath,
                            songTitle: _selectedSong?.title,
                          );
                        },
                        icon: const Icon(Icons.ios_share_rounded, size: 18),
                        label: Text(
                          'EKSPOR SOSMED',
                          style: LumoraTypography.heading(fontSize: 10.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _frameChip(String label, PolaroidPresetStyle mode) {
    final sel = _presetStyle == mode;
    return ChoiceChip(
      label: Text(
        label,
        style: LumoraTypography.heading(
          fontSize: 9.5,
          color: sel ? Colors.black : Colors.white,
        ),
      ),
      selected: sel,
      selectedColor: Colors.white,
      backgroundColor: const Color(0xFF1C1C1E),
      onSelected: (_) => setState(() => _presetStyle = mode),
    );
  }
}

// ============================================================================
// 6. IPHONE CAMERA PRO TAB
// ============================================================================

class LumoraIphoneCameraTab extends StatefulWidget {
  final LumoraAppState state;

  const LumoraIphoneCameraTab({super.key, required this.state});

  @override
  State<LumoraIphoneCameraTab> createState() => _LumoraIphoneCameraTabState();
}

class _LumoraIphoneCameraTabState extends State<LumoraIphoneCameraTab> {
  CameraController? _cameraController;
  int _cameraIdx = 0;
  bool _isReady = false;
  bool _livePhotoEnabled = true;
  bool _hdrSmartEnabled = true;
  bool _gridEnabled = true;
  FlashMode _flashMode = FlashMode.off;
  String _lensMode = '1x';
  String _cameraMode = 'FOTO';
  String _photographicStyle = 'Standard';
  double _exposureOffset = 0.0;
  bool _isCapturingLive = false;

  @override
  void initState() {
    super.initState();
    _initCamera(0);
  }

  Future<void> _initCamera(int index) async {
    if (kAvailableCameras.isEmpty) return;
    await _cameraController?.dispose();
    final ctrl = CameraController(
      kAvailableCameras[index % kAvailableCameras.length],
      ResolutionPreset.max,
      enableAudio: true,
    );
    _cameraController = ctrl;
    try {
      await ctrl.initialize();
      await ctrl.setFlashMode(_flashMode);
      if (mounted) setState(() => _isReady = true);
    } catch (_) {
      if (mounted) setState(() => _isReady = false);
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _setLens(String lens) async {
    setState(() => _lensMode = lens);
    if (_cameraController == null || !_isReady) return;
    try {
      final minZ = await _cameraController!.getMinZoomLevel();
      final maxZ = await _cameraController!.getMaxZoomLevel();
      double target = 1.0;
      if (lens == '0.5') target = minZ;
      if (lens == '1x') target = 1.0.clamp(minZ, maxZ);
      if (lens == '2x') target = 2.0.clamp(minZ, maxZ);
      if (lens == '3x') target = 3.0.clamp(minZ, maxZ);
      await _cameraController!.setZoomLevel(target);
    } catch (_) {}
  }

  Future<void> _captureIphonePhoto() async {
    if (_livePhotoEnabled) {
      setState(() => _isCapturingLive = true);
      await Future.delayed(const Duration(milliseconds: 550));
      if (mounted) setState(() => _isCapturingLive = false);
    }
    String? savedPath;
    if (_cameraController != null && _isReady) {
      try {
        final file = await _cameraController!.takePicture();
        savedPath = file.path;
        if (widget.state.autoSaveToGallery) {
          await Gal.putImage(file.path);
        }
      } catch (_) {}
    }
    await widget.state.addHistory(
      EditHistoryItem(
        id: 'cam_${DateTime.now().millisecondsSinceEpoch}',
        title:
            'iPhone Camera ($_lensMode • ${_livePhotoEnabled ? 'LIVE' : 'HD'})',
        preset: _photographicStyle,
        resolution: '4K Smart HDR',
        mediaPath: savedPath,
        timestamp: DateTime.now(),
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          savedPath != null
              ? 'Foto HD ($_lensMode) disimpan ke Galeri & Riwayat.'
              : 'Kamera belum aktif di perangkat ini.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: LiquidGlassBox(
              borderRadius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(
                      _flashMode == FlashMode.off
                          ? Icons.flash_off
                          : Icons.flash_on,
                      color: _flashMode == FlashMode.off
                          ? Colors.white70
                          : Colors.amber,
                      size: 20,
                    ),
                    onPressed: () async {
                      final next = _flashMode == FlashMode.off
                          ? FlashMode.torch
                          : FlashMode.off;
                      setState(() => _flashMode = next);
                      await _cameraController?.setFlashMode(next);
                    },
                  ),
                  GestureDetector(
                    onTap: () =>
                        setState(() => _livePhotoEnabled = !_livePhotoEnabled),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: _livePhotoEnabled
                            ? Colors.amber.withValues(alpha: 0.22)
                            : Colors.white10,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color:
                              _livePhotoEnabled ? Colors.amber : Colors.white24,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.motion_photos_on,
                            size: 16,
                            color: _livePhotoEnabled
                                ? Colors.amber
                                : Colors.white60,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            _livePhotoEnabled ? 'LIVE' : 'LIVE OFF',
                            style: LumoraTypography.heading(
                              fontSize: 10,
                              color: _livePhotoEnabled
                                  ? Colors.amber
                                  : Colors.white60,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () =>
                        setState(() => _hdrSmartEnabled = !_hdrSmartEnabled),
                    child: Text(
                      _hdrSmartEnabled ? 'HDR 4K' : 'SDR',
                      style: LumoraTypography.heading(
                        fontSize: 11,
                        color: _hdrSmartEnabled ? Colors.white : Colors.white54,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.grid_on,
                      color: _gridEnabled ? Colors.white : Colors.white38,
                      size: 20,
                    ),
                    onPressed: () =>
                        setState(() => _gridEnabled = !_gridEnabled),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (_isReady && _cameraController != null)
                      CameraPreview(_cameraController!)
                    else
                      Container(
                        color: const Color(0xFF101012),
                        alignment: Alignment.center,
                        child: Text(
                          'PRATINJAU KAMERA iPHONE HD SIAP',
                          style: LumoraTypography.body(fontSize: 11.5),
                        ),
                      ),
                    if (_gridEnabled)
                      CustomPaint(painter: _RuleOfThirdsPainter()),
                    if (_isCapturingLive)
                      Positioned(
                        top: 14,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.amber,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              'LIVE • MEREKAM GERAKAN',
                              style: LumoraTypography.heading(
                                fontSize: 10.5,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 14,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: ['0.5', '1x', '2x', '3x'].map((lens) {
                              final active = _lensMode == lens;
                              return GestureDetector(
                                onTap: () => _setLens(lens),
                                child: Container(
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  width: 34,
                                  height: 34,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: active
                                        ? Colors.white.withValues(alpha: 0.22)
                                        : Colors.transparent,
                                  ),
                                  child: Text(
                                    lens,
                                    style: LumoraTypography.heading(
                                      fontSize: 11,
                                      color:
                                          active ? Colors.amber : Colors.white,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                const Icon(Icons.exposure, color: Colors.white70, size: 18),
                Expanded(
                  child: Slider(
                    value: _exposureOffset,
                    min: -2.0,
                    max: 2.0,
                    activeColor: Colors.amber,
                    inactiveColor: Colors.white24,
                    onChanged: (v) async {
                      setState(() => _exposureOffset = v);
                      await _cameraController?.setExposureOffset(v);
                    },
                  ),
                ),
                DropdownButton<String>(
                  value: _photographicStyle,
                  dropdownColor: const Color(0xFF1C1C1E),
                  underline: const SizedBox.shrink(),
                  style: LumoraTypography.body(fontSize: 11, color: Colors.white),
                  items: [
                    'Standard',
                    'Rich Contrast',
                    'Vibrant',
                    'Warm',
                    'Cool',
                  ]
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _photographicStyle = v);
                  },
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: ['VIDEO', 'FOTO', 'POTRET', 'MALAM'].map((m) {
              final sel = _cameraMode == m;
              return GestureDetector(
                onTap: () => setState(() => _cameraMode = m),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Text(
                    m,
                    style: LumoraTypography.heading(
                      fontSize: 11,
                      color: sel ? Colors.amber : Colors.white60,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 88),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const SizedBox(width: 44),
                GestureDetector(
                  onTap: _captureIphonePhoto,
                  child: Container(
                    width: 68,
                    height: 68,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _cameraMode == 'VIDEO'
                            ? Colors.redAccent
                            : Colors.white,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.cameraswitch_rounded,
                      color: Colors.white, size: 28),
                  onPressed: () {
                    setState(() => _cameraIdx++);
                    _initCamera(_cameraIdx);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RuleOfThirdsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.25)
      ..strokeWidth = 0.8;
    canvas.drawLine(
        Offset(size.width / 3, 0), Offset(size.width / 3, size.height), p);
    canvas.drawLine(Offset(size.width * 2 / 3, 0),
        Offset(size.width * 2 / 3, size.height), p);
    canvas.drawLine(
        Offset(0, size.height / 3), Offset(size.width, size.height / 3), p);
    canvas.drawLine(Offset(0, size.height * 2 / 3),
        Offset(size.width, size.height * 2 / 3), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ============================================================================
// 7. HISTORY & PROFILE TABS
// ============================================================================

class LumoraHistoryTab extends StatelessWidget {
  final LumoraAppState state;

  const LumoraHistoryTab({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          Text(
            'RIWAYAT PROYEK & KAMERA',
            style: LumoraTypography.heading(fontSize: 12, color: Colors.white70),
          ),
          const SizedBox(height: 12),
          ...state.history.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: LiquidGlassBox(
                borderRadius: 18,
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: item.mediaPath != null &&
                              File(item.mediaPath!).existsSync()
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(item.mediaPath!),
                                fit: BoxFit.cover,
                              ),
                            )
                          : const Icon(Icons.auto_awesome, color: Colors.white70),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: LumoraTypography.heading(fontSize: 12.5),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Preset: ${item.preset} • ${item.resolution}',
                            style: LumoraTypography.body(
                              fontSize: 10.5,
                              color: Colors.white60,
                            ),
                          ),
                          if (item.songTitle != null)
                            Text(
                              'Lagu: ${item.songTitle}',
                              style: LumoraTypography.body(
                                fontSize: 10,
                                color: Colors.white54,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.ios_share_rounded,
                          color: Colors.white),
                      onPressed: () => showExportPlatformSheet(
                        context,
                        projectTitle: item.title,
                        filePath: item.mediaPath,
                        songTitle: item.songTitle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class LumoraProfileTab extends StatelessWidget {
  final LumoraAppState state;

  const LumoraProfileTab({super.key, required this.state});

  void _editProfileDialog(BuildContext context) {
    final user = state.currentUser!;
    final nameCtrl = TextEditingController(text: user.fullName);
    final handleCtrl = TextEditingController(text: user.handle);
    final bioCtrl = TextEditingController(text: user.bio);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141416),
        title: Text('EDIT PROFIL', style: LumoraTypography.heading(fontSize: 15)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              style: LumoraTypography.body(fontSize: 12.5, color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Nama Tampilan',
                labelStyle: LumoraTypography.body(fontSize: 11),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: handleCtrl,
              style: LumoraTypography.body(fontSize: 12.5, color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Username (@handle)',
                labelStyle: LumoraTypography.body(fontSize: 11),
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: bioCtrl,
              style: LumoraTypography.body(fontSize: 12.5, color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Bio Kreator',
                labelStyle: LumoraTypography.body(fontSize: 11),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'BATAL',
              style: LumoraTypography.heading(
                  fontSize: 11, color: Colors.white60),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
            ),
            onPressed: () async {
              await state.updateProfile(
                fullName: nameCtrl.text,
                handle: handleCtrl.text,
                bio: bioCtrl.text,
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(
              'SIMPAN',
              style: LumoraTypography.heading(fontSize: 11, color: Colors.black),
            ),
          ),
        ],
      ),
    );
  }

  ImageProvider _resolveAvatar(LumoraUserAccount user) {
    if (user.avatarPath != null && File(user.avatarPath!).existsSync()) {
      return FileImage(File(user.avatarPath!));
    }
    return const AssetImage(LumoraAssets.tiktok);
  }

  Widget _resolveBanner(LumoraUserAccount user) {
    if (user.bannerPath != null && File(user.bannerPath!).existsSync()) {
      return Image.file(File(user.bannerPath!), fit: BoxFit.cover);
    }
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F1F24), Color(0xFF0D0D0F)],
        ),
      ),
    );
  }

  
  @override
  Widget build(BuildContext context) {
    final user = state.currentUser!;
    final picker = ImagePicker();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          LiquidGlassBox(
            borderRadius: 24,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                GestureDetector(
                  onTap: () async {
                    final f =
                        await picker.pickImage(source: ImageSource.gallery);
                    if (f != null) {
                      await state.updateProfile(bannerPath: f.path);
                    }
                  },
                  child: SizedBox(
                    height: 118,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _resolveBanner(user),
                        Container(
                          color: Colors.black.withValues(alpha: 0.25),
                        ),
                        Positioned(
                          right: 10,
                          top: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'GANTI BANNER',
                              style: LumoraTypography.heading(fontSize: 9),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                  child: Column(
                    children: [
                      Transform.translate(
                        offset: const Offset(0, -34),
                        child: GestureDetector(
                          onTap: () async {
                            final f = await picker.pickImage(
                              source: ImageSource.gallery,
                            );
                            if (f != null) {
                              await state.updateProfile(avatarPath: f.path);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black,
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                            ),
                            child: CircleAvatar(
                              radius: 38,
                              backgroundColor: const Color(0xFF1C1C1E),
                              backgroundImage: _resolveAvatar(user),
                            ),
                          ),
                        ),
                      ),
                      Transform.translate(
                        offset: const Offset(0, -22),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  user.fullName,
                                  style: LumoraTypography.heading(fontSize: 16),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.verified,
                                    color: Colors.white, size: 17),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${user.handle} • ${user.badge}',
                              style: LumoraTypography.body(
                                fontSize: 11,
                                color: Colors.white60,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                _stat('${state.history.length}', 'KARYA HD'),
                                _stat('4K UHD', 'KUALITAS'),
                                _stat('1.2K', 'SUKA'),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              user.bio,
                              textAlign: TextAlign.center,
                              style: LumoraTypography.body(fontSize: 12),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: const BorderSide(
                                          color: Colors.white24),
                                    ),
                                    onPressed: () =>
                                        _editProfileDialog(context),
                                    child: Text(
                                      'EDIT PROFIL',
                                      style: LumoraTypography.heading(
                                          fontSize: 11),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side:
                                        const BorderSide(color: Colors.white24),
                                  ),
                                  onPressed: () {
                                    SharePlus.instance.share(
                                      ShareParams(
                                        text:
                                            'Cek profil kreator ${user.fullName} (${user.handle}) di LUMORA!',
                                        ),
                                    );
                                  },
                                  icon: const Icon(Icons.share, size: 15),
                                  label: Text(
                                    'BAGIKAN',
                                    style: LumoraTypography.heading(
                                        fontSize: 11),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'GALERI KARYA KREATOR',
            style: LumoraTypography.heading(fontSize: 12, color: Colors.white70),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: state.history.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (_, i) {
              final item = state.history[i];
              return GestureDetector(
                onTap: () => showExportPlatformSheet(
                  context,
                  projectTitle: item.title,
                  filePath: item.mediaPath,
                  songTitle: item.songTitle,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (item.mediaPath != null &&
                          File(item.mediaPath!).existsSync())
                        Image.file(File(item.mediaPath!), fit: BoxFit.cover)
                      else
                        Container(
                          color: const Color(0xFF1A1A1E),
                          alignment: Alignment.center,
                          child: const Icon(Icons.photo_camera_back,
                              color: Colors.white54),
                        ),
                      Positioned(
                        left: 6,
                        right: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LumoraTypography.body(
                              fontSize: 8.5,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _stat(String val, String label) => Column(
        children: [
          Text(val, style: LumoraTypography.heading(fontSize: 13.5)),
          const SizedBox(height: 2),
          Text(
            label,
            style: LumoraTypography.body(fontSize: 9.5, color: Colors.white54),
          ),
        ],
      );
    }

    // ============================================================================
// 8. ABOUT (DEVELOPER BANNER + TIKTOK AVATAR & FOLLOW), SETTINGS & INFO PAGES
// ============================================================================

class LumoraAboutPage extends StatelessWidget {
  final LumoraAppState state;

  const LumoraAboutPage({super.key, required this.state});

  Widget _buildDeveloperBanner() {
    final path = state.developerBannerPath;
    if (path != null && File(path).existsSync()) {
      return Image.file(File(path), fit: BoxFit.cover);
    }
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF23232B), Color(0xFF101014)],
        ),
      ),
    );
  }

  Widget _buildDeveloperAvatar() {
    final path = state.developerAvatarPath;
    if (path != null && File(path).existsSync()) {
      return Image.file(File(path), fit: BoxFit.cover);
    }
    return LumoraAssets.image(
      LumoraAssets.tiktok,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => const Icon(
        Icons.person_rounded,
        color: Colors.white,
        size: 28,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final picker = ImagePicker();
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(
              'TENTANG APLIKASI',
              style: LumoraTypography.heading(fontSize: 15),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              LiquidGlassBox(
                borderRadius: 24,
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    const LumoraBrandIcon(size: 70, borderRadius: 18),
                    const SizedBox(height: 12),
                    Text('LUMORA', style: LumoraTypography.logo(fontSize: 20)),
                    const SizedBox(height: 6),
                    Text(
                      'VERSI 2.0.0 (BUILD 2026)',
                      style: LumoraTypography.body(fontSize: 11),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'AI Photo & Video HD Enhancer dengan Liquid Glass, Kamera Pro 0.5x Live Photo, dan Studio Polaroid.',
                      textAlign: TextAlign.center,
                      style: LumoraTypography.body(fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              LiquidGlassBox(
                borderRadius: 24,
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () async {
                        final f =
                            await picker.pickImage(source: ImageSource.gallery);
                        if (f != null) {
                          await state.updateSettings(
                            () => state.developerBannerPath = f.path,
                          );
                        }
                      },
                      child: SizedBox(
                        height: 124,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            _buildDeveloperBanner(),
                            Container(
                              color: Colors.black.withValues(alpha: 0.28),
                            ),
                            Positioned(
                              right: 10,
                              top: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.white24),
                                ),
                                child: Text(
                                  'ATUR BANNER',
                                  style: LumoraTypography.heading(fontSize: 9),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Transform.translate(
                            offset: const Offset(0, -28),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                GestureDetector(
                                  onTap: () async {
                                    final f = await picker.pickImage(
                                      source: ImageSource.gallery,
                                    );
                                    if (f != null) {
                                      await state.updateSettings(
                                        () => state.developerAvatarPath = f.path,
                                      );
                                    }
                                  },
                                  child: Container(
                                    width: 62,
                                    height: 62,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0xFF141416),
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: ClipOval(
                                      child: _buildDeveloperAvatar(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 4),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                'DRIK STUDIO',
                                                style: LumoraTypography.heading(
                                                  fontSize: 15,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            const Icon(
                                              Icons.verified,
                                              color: Colors.white,
                                              size: 17,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '@panggil.drikz.aja • TIKTOK CREATOR',
                                          style: LumoraTypography.body(
                                            fontSize: 10.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Transform.translate(
                            offset: const Offset(0, -14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'INFORMASI PENGEMBANG — Pengembang arsitektur visual 4K, efek kaca Liquid Glass, dan studio template Polaroid LUMORA.',
                                  style: LumoraTypography.body(fontSize: 12),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: state
                                                  .isFollowingDeveloperTiktok
                                              ? Colors.white24
                                              : Colors.white,
                                          foregroundColor: state
                                                  .isFollowingDeveloperTiktok
                                              ? Colors.white
                                              : Colors.black,
                                        ),
                                        onPressed: () async {
                                          final nextFollow = !state
                                              .isFollowingDeveloperTiktok;
                                          await state.updateSettings(
                                            () => state
                                                    .isFollowingDeveloperTiktok =
                                                nextFollow,
                                          );
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                nextFollow
                                                    ? 'Mengikuti TikTok @panggil.drikz.aja'
                                                    : 'Berhenti mengikuti @panggil.drikz.aja',
                                              ),
                                            ),
                                          );
                                        },
                                        icon: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          child: LumoraAssets.image(
                                            LumoraAssets.tiktok,
                                            width: 18,
                                            height: 18,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                const Icon(
                                              Icons.music_note_rounded,
                                              size: 16,
                                            ),
                                          ),
                                        ),
                                        label: Text(
                                          state.isFollowingDeveloperTiktok
                                              ? 'FOLLOWING TIKTOK'
                                              : 'FOLLOW TIKTOK',
                                          style: LumoraTypography.heading(
                                            fontSize: 10.5,
                                            color: state
                                                    .isFollowingDeveloperTiktok
                                                ? Colors.white
                                                : Colors.black,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: const BorderSide(
                                          color: Colors.white24,
                                        ),
                                      ),
                                      onPressed: () {
                                        SharePlus.instance.share(
                                          const ShareParams(
                                            text:
                                                'Follow TikTok pengembang LUMORA: https://www.tiktok.com/@panggil.drikz.aja',
                                          ),
                                        );
                                      },
                                      child: Text(
                                        'LINK',
                                        style: LumoraTypography.heading(
                                          fontSize: 10.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    _bannerTag('AI ENGINE 4.0'),
                                    _bannerTag('LIQUID GLASS'),
                                    _bannerTag('PRO CAMERA'),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _bannerTag(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white24),
        ),
        child: Text(text, style: LumoraTypography.heading(fontSize: 9.5)),
      );
}

class LumoraSettingsPage extends StatelessWidget {
  final LumoraAppState state;

  const LumoraSettingsPage({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final picker = ImagePicker();
    return AnimatedBuilder(
      animation: state,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(
              'PENGATURAN LENGKAP',
              style: LumoraTypography.heading(fontSize: 15),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _header('1. BACKGROUND HOME'),
              LiquidGlassBox(
                borderRadius: 20,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.image_outlined,
                          color: Colors.white70),
                      title: Text(
                        'Gunakan Gambar (Galeri)',
                        style: LumoraTypography.body(
                          fontSize: 12.5,
                          color: Colors.white,
                        ),
                      ),
                      trailing: state.homeBgMode == HomeBgMode.image
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                      onTap: () async {
                        final f =
                            await picker.pickImage(source: ImageSource.gallery);
                        if (f != null) {
                          await state.updateSettings(() {
                            state.homeBgMode = HomeBgMode.image;
                            state.homeMediaPath = f.path;
                          });
                        }
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.videocam_outlined,
                          color: Colors.white70),
                      title: Text(
                        'Gunakan Video (MP4 Loop)',
                        style: LumoraTypography.body(
                          fontSize: 12.5,
                          color: Colors.white,
                        ),
                      ),
                      trailing: state.homeBgMode == HomeBgMode.videoLoop
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                      onTap: () async {
                        final f =
                            await picker.pickVideo(source: ImageSource.gallery);
                        if (f != null) {
                          await state.updateSettings(() {
                            state.homeBgMode = HomeBgMode.videoLoop;
                            state.homeMediaPath = f.path;
                          });
                        }
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.refresh, color: Colors.white70),
                      title: Text(
                        'Reset ke Default Hitam',
                        style: LumoraTypography.body(
                          fontSize: 12.5,
                          color: Colors.white,
                        ),
                      ),
                      onTap: () => state.updateSettings(() {
                        state.homeBgMode = HomeBgMode.blackDefault;
                        state.homeMediaPath = null;
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _header('2. BACKGROUND & LIQUID GLASS KARTU SELAMAT DATANG'),
              LiquidGlassBox(
                borderRadius: 20,
                child: Column(
                  children: [
                    ListTile(
                      leading:
                          const Icon(Icons.auto_awesome, color: Colors.white70),
                      title: Text(
                        'Efek Liquid Glass Kaca Transparan',
                        style: LumoraTypography.body(
                          fontSize: 12.5,
                          color: Colors.white,
                         ),
                      ),
                      onTap: () => state.updateSettings(() {
                        state.homeBgMode = HomeBgMode.blackDefault;
                        state.homeMediaPath = null;
                      }),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _header('2. BACKGROUND & LIQUID GLASS KARTU SELAMAT DATANG'),
              LiquidGlassBox(
                borderRadius: 20,
                child: Column(
                  children: [
                    ListTile(
                      leading:
                          const Icon(Icons.auto_awesome, color: Colors.white70),
                      title: Text(
                        'Efek Liquid Glass Kaca Transparan',
                        style: LumoraTypography.body(
                          fontSize: 12.5,
                          color: Colors.white,
                        ),
                      ),
                      trailing: state.welcomeBgMode == WelcomeBgMode.liquidGlass
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                      onTap: () => state.updateSettings(
                        () => state.welcomeBgMode = WelcomeBgMode.liquidGlass,
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.square, color: Colors.white70),
                      title: Text(
                        'Warna Solid Monokrom (#1C1C1E)',
                        style: LumoraTypography.body(
                          fontSize: 12.5,
                          color: Colors.white,
                        ),
                      ),
                      trailing: state.welcomeBgMode == WelcomeBgMode.monochrome
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                      onTap: () => state.updateSettings(
                        () => state.welcomeBgMode = WelcomeBgMode.monochrome,
                      ),
                    ),
                    ListTile(
                      leading: const Icon(Icons.collections_outlined,
                          color: Colors.white70),
                      title: Text(
                        'Gunakan Foto Kustom',
                        style: LumoraTypography.body(
                          fontSize: 12.5,
                          color: Colors.white,
                        ),
                      ),
                      trailing: state.welcomeBgMode == WelcomeBgMode.image
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                      onTap: () async {
                        final f =
                            await picker.pickImage(source: ImageSource.gallery);
                        if (f != null) {
                          await state.updateSettings(() {
                            state.welcomeBgMode = WelcomeBgMode.image;
                            state.welcomeMediaPath = f.path;
                          });
                        }
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.videocam_outlined,
                          color: Colors.white70),
                      title: Text(
                        'Gunakan Video Kustom (MP4 Loop)',
                        style: LumoraTypography.body(
                          fontSize: 12.5,
                          color: Colors.white,
                        ),
                      ),
                      trailing: state.welcomeBgMode == WelcomeBgMode.videoLoop
                          ? const Icon(Icons.check, color: Colors.white)
                          : null,
                      onTap: () async {
                        final f =
                            await picker.pickVideo(source: ImageSource.gallery);
                        if (f != null) {
                          await state.updateSettings(() {
                            state.welcomeBgMode = WelcomeBgMode.videoLoop;
                            state.welcomeMediaPath = f.path;
                          });
                        }
                      },
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Blur Kaca: ${state.welcomeGlassBlur.round()}',
                            style: LumoraTypography.body(fontSize: 11.5),
                          ),
                          Slider(
                            value: state.welcomeGlassBlur,
                            min: 4,
                            max: 35,
                            activeColor: Colors.white,
                            onChanged: (v) => state.updateSettings(
                              () => state.welcomeGlassBlur = v,
                            ),
                          ),
                          Text(
                            'Transparansi Kaca: ${(state.welcomeGlassOpacity * 100).round()}%',
                            style: LumoraTypography.body(fontSize: 11.5),
                          ),
                          Slider(
                            value: state.welcomeGlassOpacity,
                            min: 0.04,
                            max: 0.45,
                            activeColor: Colors.white,
                            onChanged: (v) => state.updateSettings(
                              () => state.welcomeGlassOpacity = v,
                            ),
                          ),
                          Text(
                            'Kegelapan Latar: ${(state.welcomeScrimOpacity * 100).round()}%',
                            style: LumoraTypography.body(fontSize: 11.5),
                          ),
                          Slider(
                            value: state.welcomeScrimOpacity,
                            min: 0.0,
                            max: 0.85,
                            activeColor: Colors.white,
                            onChanged: (v) => state.updateSettings(
                              () => state.welcomeScrimOpacity = v,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _header('3. KUALITAS EKSPOR & PERFORMA AI'),
              LiquidGlassBox(
                borderRadius: 20,
                child: Column(
                  children: [
                    ListTile(
                      leading:
                          const Icon(Icons.high_quality, color: Colors.white70),
                      title: Text(
                        'Resolusi Ekspor Default',
                        style: LumoraTypography.body(
                          fontSize: 12,
                          color: Colors.white,
                        ),
                      ),
                      trailing: DropdownButton<String>(
                        value: state.defaultExportResolution,
                        dropdownColor: const Color(0xFF1C1C1E),
                        underline: const SizedBox.shrink(),
                        style: LumoraTypography.body(
                          fontSize: 11,
                          color: Colors.white,
                        ),
                        items: const [
                          '1080p Full HD',
                          '2K QHD',
                          '4K UHD (3840x2160)',
                        ]
                            .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            state.updateSettings(
                              () => state.defaultExportResolution = v,
                            );
                          }
                        },
                      ),
                    ),
                    SwitchListTile(
                      secondary:
                          const Icon(Icons.save_alt, color: Colors.white70),
                      title: Text(
                        'Simpan Otomatis ke Galeri',
                        style: LumoraTypography.body(
                          fontSize: 12,
                          color: Colors.white,
                        ),
                      ),
                      value: state.autoSaveToGallery,
                      activeThumbColor: Colors.white,
                      onChanged: (v) => state.updateSettings(
                        () => state.autoSaveToGallery = v,
                      ),
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.branding_watermark,
                          color: Colors.white70),
                      title: Text(
                        'Tampilkan Watermark LUMORA',
                        style: LumoraTypography.body(
                          fontSize: 12,
                          color: Colors.white,
                        ),
                      ),
                      value: state.watermarkEnabled,
                      activeThumbColor: Colors.white,
                      onChanged: (v) => state.updateSettings(
                        () => state.watermarkEnabled = v,
                      ),
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.memory, color: Colors.white70),
                      title: Text(
                        'Akselerasi GPU Neural Engine',
                        style: LumoraTypography.body(
                          fontSize: 12,
                          color: Colors.white,
                        ),
                      ),
                      value: state.highPerformanceGpu,
                      activeThumbColor: Colors.white,
                      onChanged: (v) => state.updateSettings(
                        () => state.highPerformanceGpu = v,
                      ),
                    ),
                    SwitchListTile(
                      secondary:
                          const Icon(Icons.vibration, color: Colors.white70),
                      title: Text(
                        'Getaran Haptik Kamera',
                        style: LumoraTypography.body(
                          fontSize: 12,
                          color: Colors.white,
                        ),
                      ),
                      value: state.hapticFeedback,
                      activeThumbColor: Colors.white,
                      onChanged: (v) => state.updateSettings(
                        () => state.hapticFeedback = v,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _header(String t) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(
          t,
          style: LumoraTypography.heading(fontSize: 11.5, color: Colors.white60),
        ),
      );
}

class LumoraTutorialPage extends StatelessWidget {
  const LumoraTutorialPage({super.key});

  @override
  Widget build(BuildContext context) {
    final guides = [
      (
        'LANGKAH 1 • DATABASE AKUN & OTP',
        'Daftar atau masuk memakai Nama, Username, dan Kata Sandi 8 digit lalu masukkan 6 digit OTP untuk membuka studio.'
      ),
      (
        'LANGKAH 2 • STUDIO POLAROID & LAGU',
        'Pilih bingkai Polaroid, tekan Auto Edit AI atau + HD IN, tambah stiker bawaan/PNG WhatsApp, lalu pilih lagu dan simpan ke Galeri.'
      ),
      (
        'LANGKAH 3 • KAMERA iPHONE & EKSPOR',
        'Gunakan lensa 0.5x–3x, mode LIVE, lalu bagikan hasil proyek ke TikTok, Instagram, YouTube, atau WhatsApp.'
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          'CARA MENGGUNAKAN',
          style: LumoraTypography.heading(fontSize: 15),
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: guides.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => LiquidGlassBox(
          borderRadius: 18,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(guides[i].$1, style: LumoraTypography.heading(fontSize: 13)),
              const SizedBox(height: 6),
              Text(guides[i].$2, style: LumoraTypography.body(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class LumoraPresetGuidePage extends StatelessWidget {
  const LumoraPresetGuidePage({super.key});

  @override
  Widget build(BuildContext context) {
    final presets = [
      ('HD', 'Meningkatkan ketajaman dasar foto secara cepat.'),
      ('UHD', 'Menyusun ulang detail resolusi tinggi hingga 4K.'),
      ('AI HD', 'Rekonstruksi figur, hewan & detail objek otomatis.'),
      ('HDR+', 'Kontras sinematik dengan warna lebih hidup.'),
    ];
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          'PANDUAN PRESET AI',
          style: LumoraTypography.heading(fontSize: 15),
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: presets.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => LiquidGlassBox(
          borderRadius: 16,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  presets[i].$1,
                  style: LumoraTypography.heading(
                    fontSize: 12,
                    color: Colors.black,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  presets[i].$2,
                  style: LumoraTypography.body(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LumoraHelpAndPrivacyPage extends StatelessWidget {
  final bool isPrivacy;

  const LumoraHelpAndPrivacyPage({super.key, required this.isPrivacy});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          isPrivacy ? 'PRIVASI & KEAMANAN' : 'BANTUAN & FAQ',
          style: LumoraTypography.heading(fontSize: 15),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: LiquidGlassBox(
          borderRadius: 20,
          padding: const EdgeInsets.all(18),
          child: Text(
            isPrivacy
                ? 'Akun pengguna (Nama, Username, dan hash SHA-256 kata sandi) disimpan di database lokal perangkat dan melewati verifikasi OTP 6 digit.'
                : '1. Pastikan file font dan ikon ditaruh di folder assets/fonts/ serta assets/images/.\n'
                    '2. Tekan SIMPAN GALERI di tab Template untuk menyimpan hasil Polaroid ke galeri HP.\n'
                    '3. Tekan EKSPOR SOSMED untuk mengirim karya ke TikTok, Instagram, YouTube, atau WhatsApp.',
            style: LumoraTypography.body(fontSize: 12.5),
          ),
        ),
      ),
    );
  }
}

Future<void> showRateAppDialog(BuildContext context) async {
  int stars = 5;
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        backgroundColor: const Color(0xFF141416),
        title: Text(
          'BERI RATING LUMORA',
          style: LumoraTypography.heading(fontSize: 15),
        ),
        content: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (i) {
            return IconButton(
              icon: Icon(
                i < stars ? Icons.star : Icons.star_border,
                color: Colors.white,
              ),
              onPressed: () => setState(() => stars = i + 1),
            );
          }),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'BATAL',
              style: LumoraTypography.heading(
                  fontSize: 11, color: Colors.white60),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Rating $stars bintang berhasil dikirim.'),
                ),
              );
            },
            child: Text(
              'KIRIM',
              style: LumoraTypography.heading(fontSize: 11, color: Colors.black),
            ),
          ),
        ],
      ),
    ),
  );
}

  
