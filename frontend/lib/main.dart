import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

void main() {
  runApp(const SocialMediaApp());
}

const String kBaseUrl = 'http://127.0.0.1:8000';

const Color accent = Color(0xFF7C3AED);
const Color accentCyan = Color(0xFF06B6D4);
const Color accentPink = Color(0xFFEC4899);
const Color darkBg = Color(0xFF070913);
const Color lightBg = Color(0xFFF1F5F9);
const Color mutedColor = Color(0xFF94A3B8);

const LinearGradient brandGradient = LinearGradient(
  colors: [accent, accentPink],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient cyberGradient = LinearGradient(
  colors: [accentCyan, accent, accentPink],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier<ThemeMode>(
  ThemeMode.dark,
);

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class SocialMediaApp extends StatelessWidget {
  const SocialMediaApp({super.key});

  ThemeData _lightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.light,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFF0F172A),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white.withValues(alpha: .85),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: accent, width: 1.8),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white.withValues(alpha: .88),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
    );
  }

  ThemeData _darkTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF13182B).withValues(alpha: .85),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.white.withValues(alpha: .08)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: accentCyan, width: 1.6),
        ),
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF111629).withValues(alpha: .78),
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: Colors.white.withValues(alpha: .08)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (context, mode, _) {
        return MaterialApp(
          title: 'Sosyal Medya Uygulaması',
          debugShowCheckedModeBanner: false,
          theme: _lightTheme(),
          darkTheme: _darkTheme(),
          themeMode: mode,
          home: const LoginScreen(),
        );
      },
    );
  }
}

bool isValidEmail(String email) {
  final regex = RegExp(r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$');
  return regex.hasMatch(email.trim());
}

dynamic safeJsonDecode(String body) {
  if (body.trim().isEmpty) return null;
  try {
    return jsonDecode(body);
  } catch (_) {
    return null;
  }
}

String extractDetail(dynamic data, String fallback) {
  if (data is Map && data['detail'] != null) {
    return safeString(data['detail'], fallback);
  }
  return fallback;
}

void showAppMessage(
  BuildContext context,
  String message, {
  bool error = false,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Row(
        children: [
          Icon(
            error
                ? Icons.error_outline_rounded
                : Icons.check_circle_outline_rounded,
            color: Colors.white,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      backgroundColor: error
          ? const Color(0xFFDC2626)
          : const Color(0xFF059669),
    ),
  );
}

int? toInt(dynamic value) {
  return int.tryParse(value?.toString() ?? '');
}

String safeString(dynamic value, [String fallback = '']) {
  return value?.toString() ?? fallback;
}

class AmbientBackground extends StatelessWidget {
  final Widget child;
  const AmbientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        Positioned.fill(child: Container(color: isDark ? darkBg : lightBg)),
        Positioned(
          top: -120,
          left: -100,
          child: _glowOrb(
            color: accent.withValues(alpha: isDark ? .22 : .12),
            size: 360,
          ),
        ),
        Positioned(
          top: 180,
          right: -130,
          child: _glowOrb(
            color: accentPink.withValues(alpha: isDark ? .16 : .10),
            size: 340,
          ),
        ),
        Positioned(
          bottom: -140,
          left: 80,
          child: _glowOrb(
            color: accentCyan.withValues(alpha: isDark ? .15 : .10),
            size: 320,
          ),
        ),
        Positioned.fill(child: child),
      ],
    );
  }

  Widget _glowOrb({required Color color, required double size}) {
    return IgnorePointer(
      child: ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
        child: Container(
          height: size,
          width: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
      ),
    );
  }
}

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 24,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        color: isDark
            ? const Color(0xFF12172A).withValues(alpha: .72)
            : Colors.white.withValues(alpha: .82),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: .09)
              : Colors.white.withValues(alpha: .9),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: .28)
                : accent.withValues(alpha: .06),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Padding(
          padding: padding ?? const EdgeInsets.all(18),
          child: child,
        ),
      ),
    );
  }
}

Widget centeredContent({required Widget child, double maxWidth = 660}) {
  return Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

Widget userAvatar(String username, {String? avatarUrl, double radius = 22}) {
  final cleanUrl = (avatarUrl ?? '').trim();
  final diameter = radius * 2;

  Widget fallback() => Container(
    width: diameter,
    height: diameter,
    color: const Color(0xFF13182B),
    alignment: Alignment.center,
    child: Text(
      username.isNotEmpty ? username[0].toUpperCase() : '?',
      style: TextStyle(
        color: Colors.white,
        fontSize: radius * 0.78,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  return Container(
    padding: const EdgeInsets.all(2.2),
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      gradient: cyberGradient,
    ),
    child: ClipOval(
      child: cleanUrl.isNotEmpty
          ? Image.network(
              cleanUrl,
              width: diameter,
              height: diameter,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback(),
            )
          : fallback(),
    ),
  );
}

Widget gradientButton({
  required VoidCallback? onPressed,
  required Widget child,
  double height = 52,
}) {
  return Container(
    height: height,
    decoration: BoxDecoration(
      gradient: brandGradient,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: accent.withValues(alpha: .35),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.transparent,
        shadowColor: Colors.transparent,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: child,
    ),
  );
}

Widget themeToggleButton() {
  return ValueListenableBuilder<ThemeMode>(
    valueListenable: appThemeMode,
    builder: (context, mode, _) {
      final isDark = mode == ThemeMode.dark;
      return IconButton(
        tooltip: isDark ? 'Açık temaya geç' : 'Koyu temaya geç',
        onPressed: () {
          appThemeMode.value = isDark ? ThemeMode.light : ThemeMode.dark;
        },
        icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
      );
    },
  );
}

Future<String?> pickAndUploadImage({
  required void Function(String message) onError,
}) async {
  try {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    if (bytes.length > 8 * 1024 * 1024) {
      onError('Görsel en fazla 8 MB olabilir.');
      return null;
    }

    final response = await http.post(
      Uri.parse('$kBaseUrl/upload'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'filename': picked.name,
        'data_base64': base64Encode(bytes),
      }),
    );

    final data = safeJsonDecode(response.body);
    if (response.statusCode == 201 && data is Map && data['url'] != null) {
      return data['url'].toString();
    }
    onError(extractDetail(data, 'Görsel yüklenemedi.'));
    return null;
  } catch (e) {
    onError('Görsel yükleme hatası: $e');
    return null;
  }
}

Future<void> showUserListSheet({
  required BuildContext context,
  required String title,
  required String endpoint,
  required void Function(int targetUserId) onOpenProfile,
}) async {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
      return Container(
        height: MediaQuery.of(sheetContext).size.height * 0.65,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0E1324) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: Colors.white.withValues(alpha: .1)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: mutedColor.withValues(alpha: .4),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder<http.Response>(
                future: http.get(Uri.parse('$kBaseUrl$endpoint')),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError ||
                      snapshot.data == null ||
                      snapshot.data!.statusCode != 200) {
                    return const Center(child: Text('Liste yüklenemedi.'));
                  }
                  final decoded = safeJsonDecode(snapshot.data!.body);
                  if (decoded is! List || decoded.isEmpty) {
                    return const Center(
                      child: Text(
                        'Henüz kimse yok.',
                        style: TextStyle(color: mutedColor),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(14),
                    itemCount: decoded.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final raw = decoded[index];
                      if (raw is! Map) return const SizedBox.shrink();
                      final uid =
                          toInt(raw['user_id']) ??
                          toInt(raw['following_id']) ??
                          toInt(raw['follower_id']) ??
                          0;
                      final uname = safeString(raw['username'], 'kullanici');
                      final uAvatar = safeString(raw['avatar_url']);
                      final uBio = safeString(raw['bio']);

                      return GlassCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        borderRadius: 18,
                        child: ListTile(
                          leading: userAvatar(
                            uname,
                            avatarUrl: uAvatar,
                            radius: 22,
                          ),
                          title: Text(
                            '@$uname',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: uBio.isNotEmpty
                              ? Text(
                                  uBio,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              : const Text('Sosyal Alan kullanıcısı'),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: mutedColor,
                          ),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            onOpenProfile(uid);
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _EditProfileDialog extends StatefulWidget {
  final Map<String, dynamic> initialData;
  final int userId;

  const _EditProfileDialog({required this.initialData, required this.userId});

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final TextEditingController unameCtrl;
  late final TextEditingController emailCtrl;
  late final TextEditingController bioCtrl;
  late final TextEditingController avatarCtrl;
  final currentPassCtrl = TextEditingController();
  final newPassCtrl = TextEditingController();

  bool saving = false;
  bool uploadingAvatar = false;
  String? dialogError;

  @override
  void initState() {
    super.initState();
    unameCtrl = TextEditingController(
      text: safeString(widget.initialData['username']),
    );
    emailCtrl = TextEditingController(
      text: safeString(widget.initialData['email']),
    );
    bioCtrl = TextEditingController(
      text: safeString(widget.initialData['bio']),
    );
    avatarCtrl = TextEditingController(
      text: safeString(widget.initialData['avatar_url']),
    );
  }

  @override
  void dispose() {
    unameCtrl.dispose();
    emailCtrl.dispose();
    bioCtrl.dispose();
    avatarCtrl.dispose();
    currentPassCtrl.dispose();
    newPassCtrl.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final uname = unameCtrl.text.trim();
    final email = emailCtrl.text.trim();
    final bio = bioCtrl.text.trim();
    final avatar = avatarCtrl.text.trim();
    final currentPass = currentPassCtrl.text;
    final newPass = newPassCtrl.text;

    if (uname.isEmpty) {
      setState(() => dialogError = 'Kullanıcı adı boş olamaz.');
      return;
    }

    if (email.isEmpty || !isValidEmail(email)) {
      setState(
        () => dialogError =
            'Lütfen geçerli bir e-posta adresi girin (örn. ornek@gmail.com).',
      );
      return;
    }

    if (newPass.trim().isNotEmpty && currentPass.isEmpty) {
      setState(
        () => dialogError = 'Şifreyi değiştirmek için mevcut şifreni gir.',
      );
      return;
    }

    setState(() {
      saving = true;
      dialogError = null;
    });

    final payload = <String, dynamic>{
      'username': uname,
      'email': email,
      'bio': bio,
      'avatar_url': avatar,
    };
    if (newPass.trim().isNotEmpty) {
      payload['current_password'] = currentPass;
      payload['new_password'] = newPass;
    }

    try {
      final response = await http.put(
        Uri.parse('$kBaseUrl/users/${widget.userId}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      final resData = safeJsonDecode(response.body);
      if (response.statusCode == 200 && resData is Map) {
        if (mounted) {
          Navigator.pop(context, Map<String, dynamic>.from(resData));
        }
      } else if (mounted) {
        setState(() {
          dialogError = extractDetail(resData, 'Güncelleme başarısız.');
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => dialogError = 'Bağlantı hatası: $e');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final avatarPreview = avatarCtrl.text.trim();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Profili Düzenle',
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: unameCtrl,
                onChanged: (_) {
                  if (dialogError != null) setState(() => dialogError = null);
                },
                decoration: const InputDecoration(
                  labelText: 'Kullanıcı adı',
                  prefixIcon: Icon(Icons.alternate_email_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                enableSuggestions: false,
                onChanged: (_) {
                  if (dialogError != null) setState(() => dialogError = null);
                },
                decoration: const InputDecoration(
                  labelText: 'E-posta',
                  hintText: 'ornek@gmail.com',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bioCtrl,
                maxLines: 3,
                maxLength: 250,
                decoration: const InputDecoration(
                  labelText: 'Biyografi (Bio)',
                  hintText: 'Kendinden kısaca bahset...',
                  prefixIcon: Icon(Icons.info_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: avatarCtrl,
                keyboardType: TextInputType.url,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Profil fotoğrafı URL (isteğe bağlı)',
                  hintText: 'https://...',
                  prefixIcon: const Icon(Icons.image_outlined),
                  suffixIcon: avatarPreview.isNotEmpty
                      ? IconButton(
                          tooltip: 'Fotoğrafı kaldır',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            avatarCtrl.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  userAvatar(
                    unameCtrl.text.trim().isNotEmpty
                        ? unameCtrl.text.trim()
                        : '?',
                    avatarUrl: avatarPreview,
                    radius: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: uploadingAvatar
                          ? null
                          : () async {
                              setState(() {
                                uploadingAvatar = true;
                                dialogError = null;
                              });
                              final url = await pickAndUploadImage(
                                onError: (msg) {
                                  if (mounted) {
                                    setState(() => dialogError = msg);
                                  }
                                },
                              );
                              if (mounted) {
                                setState(() {
                                  uploadingAvatar = false;
                                  if (url != null) avatarCtrl.text = url;
                                });
                              }
                            },
                      icon: uploadingAvatar
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.upload_rounded, size: 18),
                      label: Text(
                        uploadingAvatar
                            ? 'Yükleniyor...'
                            : 'Bilgisayardan Fotoğraf Seç',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Şifre Değiştir (isteğe bağlı)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: mutedColor,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: currentPassCtrl,
                obscureText: true,
                onChanged: (_) {
                  if (dialogError != null) setState(() => dialogError = null);
                },
                decoration: const InputDecoration(
                  labelText: 'Mevcut şifre',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: newPassCtrl,
                obscureText: true,
                onChanged: (_) {
                  if (dialogError != null) setState(() => dialogError = null);
                },
                decoration: const InputDecoration(
                  labelText: 'Yeni şifre',
                  prefixIcon: Icon(Icons.lock_reset_rounded),
                ),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626).withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFDC2626).withValues(alpha: .4),
                    ),
                  ),
                  child: Text(
                    dialogError!,
                    style: const TextStyle(
                      color: Color(0xFFEF4444),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: (saving || uploadingAvatar)
              ? null
              : () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: accent),
          onPressed: (saving || uploadingAvatar) ? null : save,
          child: saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Kaydet'),
        ),
      ],
    );
  }
}

class _EditPostDialog extends StatefulWidget {
  final int postId;
  final int userId;
  final String initialContent;
  final String initialImageUrl;

  const _EditPostDialog({
    required this.postId,
    required this.userId,
    required this.initialContent,
    required this.initialImageUrl,
  });

  @override
  State<_EditPostDialog> createState() => _EditPostDialogState();
}

class _EditPostDialogState extends State<_EditPostDialog> {
  late final TextEditingController contentCtrl;
  late final TextEditingController imgCtrl;

  bool saving = false;
  bool uploadingImage = false;
  String? dialogError;

  @override
  void initState() {
    super.initState();
    contentCtrl = TextEditingController(text: widget.initialContent);
    imgCtrl = TextEditingController(text: widget.initialImageUrl);
  }

  @override
  void dispose() {
    contentCtrl.dispose();
    imgCtrl.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final text = contentCtrl.text.trim();
    if (text.isEmpty) {
      setState(() => dialogError = 'Gönderi metni boş olamaz.');
      return;
    }

    setState(() {
      saving = true;
      dialogError = null;
    });

    try {
      final response = await http.put(
        Uri.parse('$kBaseUrl/posts/${widget.postId}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': widget.userId,
          'content': text,
          'image_url': imgCtrl.text.trim().isEmpty ? null : imgCtrl.text.trim(),
        }),
      );

      if (response.statusCode == 200) {
        if (mounted) Navigator.pop(context, true);
      } else {
        final d = safeJsonDecode(response.body);
        if (mounted) {
          setState(() {
            dialogError = extractDetail(d, 'Güncellenemedi.');
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => dialogError = 'Hata: $e');
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewUrl = imgCtrl.text.trim();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text(
        'Gönderiyi Düzenle',
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: contentCtrl,
                maxLines: 5,
                minLines: 3,
                onChanged: (_) {
                  if (dialogError != null) setState(() => dialogError = null);
                },
                decoration: const InputDecoration(labelText: 'Gönderi metni'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: imgCtrl,
                keyboardType: TextInputType.url,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: 'Görsel bağlantısı (isteğe bağlı)',
                  prefixIcon: const Icon(Icons.image_outlined),
                  suffixIcon: previewUrl.isNotEmpty
                      ? IconButton(
                          tooltip: 'Görseli kaldır',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            imgCtrl.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  onPressed: uploadingImage
                      ? null
                      : () async {
                          setState(() {
                            uploadingImage = true;
                            dialogError = null;
                          });
                          final url = await pickAndUploadImage(
                            onError: (msg) {
                              if (mounted) setState(() => dialogError = msg);
                            },
                          );
                          if (mounted) {
                            setState(() {
                              uploadingImage = false;
                              if (url != null) imgCtrl.text = url;
                            });
                          }
                        },
                  icon: uploadingImage
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.upload_rounded, size: 18),
                  label: Text(
                    uploadingImage
                        ? 'Yükleniyor...'
                        : 'Bilgisayardan Görsel Seç',
                  ),
                ),
              ),
              if (previewUrl.isNotEmpty) ...[
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    previewUrl,
                    height: 160,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      height: 70,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(8),
                      color: const Color(0xFFDC2626).withValues(alpha: .12),
                      child: const Text(
                        'Görsel bu bağlantıyla görüntülenemiyor.',
                        style: TextStyle(
                          color: Color(0xFFEF4444),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              if (dialogError != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626).withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    dialogError!,
                    style: const TextStyle(
                      color: Color(0xFFEF4444),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: (saving || uploadingImage)
              ? null
              : () => Navigator.pop(context, false),
          child: const Text('İptal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: accent),
          onPressed: (saving || uploadingImage) ? null : save,
          child: saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Kaydet'),
        ),
      ],
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isRegisterMode = false;
  bool isLoading = false;
  bool obscurePassword = true;
  String? errorText;

  final usernameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  void fillDemoUser(String email, String password) {
    setState(() {
      isRegisterMode = false;
      errorText = null;
    });
    emailController.text = email;
    passwordController.text = password;
  }

  Future<void> submit() async {
    final username = usernameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty ||
        password.isEmpty ||
        (isRegisterMode && username.isEmpty)) {
      setState(() => errorText = 'Lütfen gerekli tüm alanları doldurun.');
      return;
    }

    if (!isValidEmail(email)) {
      setState(
        () => errorText =
            'Lütfen geçerli bir e-posta adresi girin (örn. ornek@gmail.com).',
      );
      return;
    }

    setState(() {
      isLoading = true;
      errorText = null;
    });

    try {
      final endpoint = isRegisterMode ? '/register' : '/login';
      final payload = isRegisterMode
          ? {'username': username, 'email': email, 'password': password}
          : {'email': email, 'password': password};

      final response = await http.post(
        Uri.parse('$kBaseUrl$endpoint'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );

      final data = safeJsonDecode(response.body);
      final expectedStatus = isRegisterMode ? 201 : 200;

      if (response.statusCode == expectedStatus && data is Map && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                MainShellScreen(currentUser: Map<String, dynamic>.from(data)),
          ),
        );
      } else if (mounted) {
        setState(() => errorText = extractDetail(data, 'İşlem başarısız.'));
      }
    } catch (e) {
      if (mounted) setState(() => errorText = 'API bağlantı hatası: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: AmbientBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: themeToggleButton(),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        gradient: cyberGradient,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: accent.withValues(alpha: .35),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Sosyal Alan.\nYeni Nesil Topluluk.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              height: 1.15,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.6,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Fikirlerini paylaş, insanları takip et ve gündemi yakala.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: .88),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    GlassCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            isRegisterMode
                                ? 'Hesap oluştur'
                                : 'Tekrar hoş geldin',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isRegisterMode
                                ? 'Topluluğa katılmak için bilgilerini gir.'
                                : 'Devam etmek için hesabına giriş yap.',
                            style: TextStyle(color: theme.hintColor),
                          ),
                          const SizedBox(height: 22),
                          if (isRegisterMode) ...[
                            TextField(
                              controller: usernameController,
                              onChanged: (_) {
                                if (errorText != null) {
                                  setState(() => errorText = null);
                                }
                              },
                              decoration: const InputDecoration(
                                labelText: 'Kullanıcı adı',
                                prefixIcon: Icon(Icons.person_outline_rounded),
                              ),
                            ),
                            const SizedBox(height: 13),
                          ],
                          TextField(
                            controller: emailController,
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            enableSuggestions: false,
                            onChanged: (_) {
                              if (errorText != null) {
                                setState(() => errorText = null);
                              }
                            },
                            decoration: const InputDecoration(
                              labelText: 'E-posta adresi',
                              hintText: 'ornek@gmail.com',
                              prefixIcon: Icon(Icons.mail_outline_rounded),
                            ),
                          ),
                          const SizedBox(height: 13),
                          TextField(
                            controller: passwordController,
                            obscureText: obscurePassword,
                            onChanged: (_) {
                              if (errorText != null) {
                                setState(() => errorText = null);
                              }
                            },
                            decoration: InputDecoration(
                              labelText: 'Şifre',
                              prefixIcon: const Icon(
                                Icons.lock_outline_rounded,
                              ),
                              suffixIcon: IconButton(
                                onPressed: () => setState(
                                  () => obscurePassword = !obscurePassword,
                                ),
                                icon: Icon(
                                  obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                              ),
                            ),
                            onSubmitted: (_) => submit(),
                          ),
                          if (errorText != null) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFFDC2626,
                                ).withValues(alpha: .14),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(
                                    0xFFDC2626,
                                  ).withValues(alpha: .4),
                                ),
                              ),
                              child: Text(
                                errorText!,
                                style: const TextStyle(
                                  color: Color(0xFFEF4444),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          gradientButton(
                            onPressed: isLoading ? null : submit,
                            child: isLoading
                                ? const SizedBox(
                                    height: 21,
                                    width: 21,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    isRegisterMode
                                        ? 'Hesap oluştur'
                                        : 'Giriş yap',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: () => setState(() {
                              isRegisterMode = !isRegisterMode;
                              errorText = null;
                            }),
                            child: Text(
                              isRegisterMode
                                  ? 'Zaten hesabın var mı? Giriş yap'
                                  : 'Hesabın yok mu? Hemen kayıt ol',
                              style: const TextStyle(
                                color: accentCyan,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        ActionChip(
                          label: const Text('Ahmet'),
                          onPressed: () =>
                              fillDemoUser('ahmet@gmail.com', '12345_ahmet'),
                        ),
                        ActionChip(
                          label: const Text('Zeynep'),
                          onPressed: () =>
                              fillDemoUser('zeynep@gmail.com', '67890_zeynep'),
                        ),
                        ActionChip(
                          label: const Text('Mert'),
                          onPressed: () =>
                              fillDemoUser('mert@gmail.com', '11223_mert'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MainShellScreen extends StatefulWidget {
  final Map<String, dynamic> currentUser;

  const MainShellScreen({super.key, required this.currentUser});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  static const List<_NavItem> _navItems = [
    _NavItem(
      icon: Icons.dynamic_feed_outlined,
      activeIcon: Icons.dynamic_feed_rounded,
      label: 'Akış',
    ),
    _NavItem(
      icon: Icons.add_box_outlined,
      activeIcon: Icons.add_box_rounded,
      label: 'Paylaş',
    ),
    _NavItem(
      icon: Icons.group_add_outlined,
      activeIcon: Icons.group_add_rounded,
      label: 'Keşfet',
    ),
    _NavItem(
      icon: Icons.account_circle_outlined,
      activeIcon: Icons.account_circle_rounded,
      label: 'Profil',
    ),
    _NavItem(
      icon: Icons.chat_bubble_outline_rounded,
      activeIcon: Icons.chat_rounded,
      label: 'Mesajlar',
    ),
  ];

  late Map<String, dynamic> currentUser;

  int currentTab = 0;
  bool onlyFollowingFeed = false;

  List<dynamic> posts = [];
  List<dynamic> allUsers = [];
  Map<String, dynamic>? profileData;

  final Set<int> likedPostIds = {};
  final Set<int> likingPostIds = {};
  final Set<int> followedUserIds = {};

  int? animatingPostId;

  bool isLoadingPosts = false;
  bool isLoadingProfile = false;
  bool isLoadingUsers = false;
  bool isLoadingFollowing = false;
  bool isUploadingPostImage = false;

  final postContentController = TextEditingController();
  final postImageController = TextEditingController();
  final followSearchController = TextEditingController();
  final feedSearchController = TextEditingController();

  int get userId => toInt(currentUser['user_id']) ?? 0;
  String get username => safeString(currentUser['username']);
  String get userAvatarUrl => safeString(currentUser['avatar_url']);

  @override
  void initState() {
    super.initState();
    currentUser = Map<String, dynamic>.from(widget.currentUser);
    fetchFeed();
    fetchProfile();
    fetchUsers();
    fetchFollowing();
  }

  void notify(String message, {bool error = false}) {
    if (!mounted) return;
    showAppMessage(context, message, error: error);
  }

  void triggerHeartPop(int postId) {
    setState(() => animatingPostId = postId);
    Future.delayed(const Duration(milliseconds: 220), () {
      if (mounted && animatingPostId == postId) {
        setState(() => animatingPostId = null);
      }
    });
  }

  void switchTab(int i) {
    setState(() => currentTab = i);
    if (i == 0) fetchFeed();
    if (i == 2) {
      fetchUsers();
      fetchFollowing();
    }
    if (i == 3) fetchProfile();
  }

  void openUserProfile(int targetId) {
    if (targetId <= 0) return;
    if (targetId == userId) {
      switchTab(3);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            UserProfileScreen(currentUser: currentUser, targetUserId: targetId),
      ),
    ).then((_) {
      if (!mounted) return;
      fetchFeed();
      fetchFollowing();
      fetchProfile();
    });
  }

  void openDirectChat(int otherId, String otherUsername, {String? avatarUrl}) {
    if (otherId <= 0 || otherId == userId) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          currentUser: currentUser,
          otherUserId: otherId,
          otherUsername: otherUsername,
          otherAvatarUrl: avatarUrl,
        ),
      ),
    );
  }

  Future<void> fetchFeed() async {
    if (!mounted) return;
    setState(() => isLoadingPosts = true);
    try {
      final q = feedSearchController.text.trim();
      final Uri uri = onlyFollowingFeed
          ? Uri.parse(
              '$kBaseUrl/feed/$userId',
            ).replace(queryParameters: q.isNotEmpty ? {'q': q} : null)
          : Uri.parse('$kBaseUrl/posts').replace(
              queryParameters: {'user_id': '$userId', if (q.isNotEmpty) 'q': q},
            );
      final response = await http.get(uri);
      if (response.statusCode == 200) {
        final decoded = safeJsonDecode(response.body);
        if (!mounted || decoded is! List) return;
        setState(() {
          posts = decoded;
          for (final item in decoded) {
            if (item is Map) {
              final pid = toInt(item['post_id']);
              if (pid != null) {
                if (item['is_liked'] == true) {
                  likedPostIds.add(pid);
                } else {
                  likedPostIds.remove(pid);
                }
              }
            }
          }
        });
      }
    } catch (e) {
      notify('Bağlantı hatası: $e', error: true);
    } finally {
      if (mounted) setState(() => isLoadingPosts = false);
    }
  }

  Future<void> fetchProfile() async {
    if (!mounted) return;
    setState(() => isLoadingProfile = true);
    try {
      final response = await http.get(
        Uri.parse('$kBaseUrl/profile/$userId?viewer_id=$userId'),
      );
      if (response.statusCode == 200 && mounted) {
        final decoded = safeJsonDecode(response.body);
        if (decoded is Map) {
          final map = Map<String, dynamic>.from(decoded);
          setState(() {
            profileData = map;
            currentUser['username'] =
                map['username'] ?? currentUser['username'];
            currentUser['email'] = map['email'] ?? currentUser['email'];
            currentUser['bio'] = map['bio'] ?? '';
            currentUser['avatar_url'] = map['avatar_url'] ?? '';
          });
        }
      }
    } catch (e) {
      notify('Profil bilgisi alınamadı: $e', error: true);
    } finally {
      if (mounted) setState(() => isLoadingProfile = false);
    }
  }

  Future<void> fetchUsers() async {
    if (!mounted) return;
    setState(() => isLoadingUsers = true);
    try {
      final response = await http.get(Uri.parse('$kBaseUrl/users'));
      if (response.statusCode == 200) {
        final data = safeJsonDecode(response.body);
        if (data is List && mounted) setState(() => allUsers = data);
      }
    } catch (e) {
      notify('Kullanıcılar yüklenemedi: $e', error: true);
    } finally {
      if (mounted) setState(() => isLoadingUsers = false);
    }
  }

  Future<void> fetchFollowing() async {
    if (!mounted) return;
    setState(() => isLoadingFollowing = true);
    try {
      final response = await http.get(Uri.parse('$kBaseUrl/follows/$userId'));
      if (response.statusCode == 200) {
        final data = safeJsonDecode(response.body);
        if (data is List && mounted) {
          final ids = <int>{};
          for (final item in data) {
            if (item is Map) {
              final id = toInt(item['following_id']);
              if (id != null && id > 0) ids.add(id);
            }
          }
          setState(() {
            followedUserIds
              ..clear()
              ..addAll(ids);
          });
        }
      }
    } catch (e) {
      notify('Takip bilgileri alınamadı: $e', error: true);
    } finally {
      if (mounted) setState(() => isLoadingFollowing = false);
    }
  }

  Future<void> showEditProfileDialog() async {
    final data = profileData ?? currentUser;
    final resData =
        await showDialog
        (
          context: context,
          builder: (_) => _EditProfileDialog(initialData: data, userId: userId),
        );
    if (resData != null && mounted) {
      setState(() {
        currentUser['username'] = resData['username'];
        currentUser['email'] = resData['email'];
        currentUser['bio'] = resData['bio'] ?? '';
        currentUser['avatar_url'] = resData['avatar_url'] ?? '';
      });
      notify('Profil güncellendi.');
      await fetchProfile();
      await fetchFeed();
      await fetchUsers();
    }
  }

  Future<void> showEditPostDialog(
    int postId,
    String currentContent,
    String currentImage,
  ) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => _EditPostDialog(
        postId: postId,
        userId: userId,
        initialContent: currentContent,
        initialImageUrl: currentImage,
      ),
    );
    if (updated == true && mounted) {
      notify('Gönderi güncellendi.');
      await fetchFeed();
      await fetchProfile();
    }
  }

  Future<void> sharePost() async {
    final content = postContentController.text.trim();
    final imageUrl = postImageController.text.trim();
    if (content.isEmpty) {
      notify('Gönderi metni boş olamaz.', error: true);
      return;
    }
    try {
      final response = await http.post(
        Uri.parse('$kBaseUrl/posts'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': userId,
          'content': content,
          'image_url': imageUrl.isEmpty ? null : imageUrl,
        }),
      );
      final data = safeJsonDecode(response.body);
      if (response.statusCode == 201) {
        postContentController.clear();
        postImageController.clear();
        notify('Gönderi paylaşıldı.');
        await fetchFeed();
        await fetchProfile();
        if (mounted) setState(() => currentTab = 0);
      } else {
        notify(extractDetail(data, 'Gönderi paylaşılamadı.'), error: true);
      }
    } catch (e) {
      notify('İstek hatası: $e', error: true);
    }
  }

  Future<void> deletePost(int postId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Gönderiyi Sil'),
        content: const Text('Bu gönderiyi kalıcı olarak silmek istiyor musun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final response = await http.delete(
        Uri.parse('$kBaseUrl/posts/$postId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId}),
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        likedPostIds.remove(postId);
        notify('Gönderi silindi.');
        await fetchFeed();
        await fetchProfile();
      }
    } catch (e) {
      notify('Silme hatası: $e', error: true);
    }
  }

  Future<void> toggleLikePost(int postId) async {
    if (likingPostIds.contains(postId)) return;
    likingPostIds.add(postId);
    triggerHeartPop(postId);
    try {
      final response = await http.post(
        Uri.parse('$kBaseUrl/likes/toggle'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId, 'post_id': postId}),
      );
      final data = safeJsonDecode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data is Map &&
          mounted) {
        final nowLiked = data['is_liked'] == true;
        final newCount = toInt(data['like_count']);
        setState(() {
          if (nowLiked) {
            likedPostIds.add(postId);
          } else {
            likedPostIds.remove(postId);
          }
          for (final p in posts) {
            if (p is Map && toInt(p['post_id']) == postId) {
              p['is_liked'] = nowLiked;
              if (newCount != null) p['like_count'] = newCount;
            }
          }
          final myPosts = profileData?['posts'];
          if (myPosts is List) {
            for (final mp in myPosts) {
              if (mp is Map && toInt(mp['post_id']) == postId) {
                mp['is_liked'] = nowLiked;
                if (newCount != null) mp['like_count'] = newCount;
              }
            }
          }
        });
      } else {
        notify(extractDetail(data, 'Beğeni başarısız.'), error: true);
      }
    } catch (e) {
      notify('İstek hatası: $e', error: true);
    } finally {
      likingPostIds.remove(postId);
    }
  }

  Future<void> followTargetUser(int targetId) async {
    if (targetId == userId || followedUserIds.contains(targetId)) return;
    try {
      final response = await http.post(
        Uri.parse('$kBaseUrl/follows'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'follower_id': userId, 'following_id': targetId}),
      );
      if (response.statusCode == 201) {
        await fetchFollowing();
        await fetchFeed();
      }
    } catch (e) {
      notify('Takip hatası: $e', error: true);
    }
  }

  Future<void> unfollowTargetUser(int targetId) async {
    try {
      final response = await http.delete(
        Uri.parse(
          '$kBaseUrl/follows?follower_id=$userId&following_id=$targetId',
        ),
      );
      if (response.statusCode == 200) {
        setState(() => followedUserIds.remove(targetId));
        await fetchFeed();
      }
    } catch (e) {
      notify('Takipten çıkma hatası: $e', error: true);
    }
  }

  void logout() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  void dispose() {
    postContentController.dispose();
    postImageController.dispose();
    followSearchController.dispose();
    feedSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;
    final tabs = [
      buildFeedTab(),
      buildCreatePostTab(),
      buildFollowTab(),
      buildProfileTab(),
      MessagesScreen(currentUser: currentUser, onOpenProfile: openUserProfile),
    ];

    return Scaffold(
      extendBody: true,
      appBar: isWide
          ? null
          : AppBar(
              toolbarHeight: 68,
              title: Text('@$username'),
              actions: [
                themeToggleButton(),
                IconButton(
                  onPressed: logout,
                  icon: const Icon(Icons.logout_rounded),
                ),
              ],
            ),
      body: AmbientBackground(
        child: SafeArea(
          bottom: false,
          child: Row(
            children: [
              if (isWide) _buildDesktopSidebar(context),
              Expanded(child: tabs[currentTab]),
            ],
          ),
        ),
      ),
      bottomNavigationBar: isWide ? null : _buildFloatingDock(context),
    );
  }

  Widget _buildDesktopSidebar(BuildContext context) {
    return Container(
      width: 240,
      margin: const EdgeInsets.all(16),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Sosyal Alan',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 20),
            ...List.generate(_navItems.length, (i) {
              final item = _navItems[i];
              final selected = currentTab == i;
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  selected: selected,
                  leading: Icon(selected ? item.activeIcon : item.icon),
                  title: Text(item.label),
                  onTap: () => switchTab(i),
                ),
              );
            }),
            const Spacer(),
            OutlinedButton.icon(
              onPressed: logout,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Çıkış'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingDock(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_navItems.length, (i) {
              final item = _navItems[i];
              final selected = currentTab == i;
              return IconButton(
                onPressed: () => switchTab(i),
                icon: Icon(
                  selected ? item.activeIcon : item.icon,
                  color: selected ? accentPink : mutedColor,
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  Widget buildFeedTab() {
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: fetchFeed,
      child: centeredContent(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 100),
          children: [
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Tümü'),
                  selected: !onlyFollowingFeed,
                  onSelected: (_) {
                    setState(() => onlyFollowingFeed = false);
                    fetchFeed();
                  },
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Takip edilenler'),
                  selected: onlyFollowingFeed,
                  onSelected: (_) {
                    setState(() => onlyFollowingFeed = true);
                    fetchFeed();
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (isLoadingPosts)
              const Center(child: CircularProgressIndicator())
            else
              ...posts.map((raw) {
                if (raw is! Map) return const SizedBox.shrink();
                final postId = toInt(raw['post_id']) ?? 0;
                final ownerId = toInt(raw['user_id']) ?? 0;
                final author = safeString(
                  raw['author_username'] ?? raw['username'],
                  'kullanici',
                );
                final isOwner = ownerId == userId;
                final content = safeString(raw['content']);
                final imageUrl = safeString(raw['image_url']).trim();
                final liked = likedPostIds.contains(postId);
                final likeCount = toInt(raw['like_count']) ?? 0;
                final popping = animatingPostId == postId;

                return GlassCard(
                  margin: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          userAvatar(
                            author,
                            avatarUrl: safeString(raw['avatar_url']),
                            radius: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text('@$author')),
                          if (isOwner) ...[
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () =>
                                  showEditPostDialog(postId, content, imageUrl),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline_rounded),
                              onPressed: () => deletePost(postId),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(content),
                      if (imageUrl.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            imageUrl,
                            height: 240,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              height: 100,
                              color: theme.colorScheme.surfaceContainerHighest,
                              alignment: Alignment.center,
                              child: const Text('Görsel yüklenemedi'),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => toggleLikePost(postId),
                            icon: AnimatedScale(
                              scale: popping ? 1.25 : 1,
                              duration: const Duration(milliseconds: 160),
                              child: Icon(
                                liked
                                    ? Icons.favorite_rounded
                                    : Icons.favorite_border_rounded,
                                color: liked ? accentPink : mutedColor,
                              ),
                            ),
                          ),
                          Text('$likeCount'),
                          const Spacer(),
                          TextButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CommentsScreen(
                                  currentUser: currentUser,
                                  postId: postId,
                                  onOpenProfile: openUserProfile,
                                ),
                              ),
                            ),
                            child: const Text('Yorumlar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget buildCreatePostTab() {
    final previewUrl = postImageController.text.trim();
    return centeredContent(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: postContentController,
                  maxLines: 5,
                  decoration: const InputDecoration(labelText: 'Gönderi metni'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: postImageController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Görsel URL (isteğe bağlı)',
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: isUploadingPostImage
                      ? null
                      : () async {
                          setState(() => isUploadingPostImage = true);
                          final url = await pickAndUploadImage(
                            onError: (msg) => notify(msg, error: true),
                          );
                          if (mounted) {
                            setState(() {
                              isUploadingPostImage = false;
                              if (url != null) postImageController.text = url;
                            });
                          }
                        },
                  icon: const Icon(Icons.upload_rounded),
                  label: Text(
                    isUploadingPostImage
                        ? 'Yükleniyor...'
                        : 'Bilgisayardan Görsel Seç',
                  ),
                ),
                if (previewUrl.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Image.network(
                    previewUrl,
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Text('Önizleme açılamadı'),
                  ),
                ],
                const SizedBox(height: 16),
                gradientButton(
                  onPressed: isUploadingPostImage ? null : sharePost,
                  child: const Text('Paylaş'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget buildFollowTab() {
    final users = allUsers
        .where((u) => u is Map && toInt(u['user_id']) != userId)
        .toList();
    return centeredContent(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: users.map((raw) {
          final u = raw as Map;
          final tid = toInt(u['user_id']) ?? 0;
          final uname = safeString(u['username']);
          final following = followedUserIds.contains(tid);
          return GlassCard(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: userAvatar(
                uname,
                avatarUrl: safeString(u['avatar_url']),
              ),
              title: Text('@$uname'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chat_bubble_outline_rounded),
                    onPressed: () => openDirectChat(tid, uname),
                  ),
                  FilledButton(
                    onPressed: () => following
                        ? unfollowTargetUser(tid)
                        : followTargetUser(tid),
                    child: Text(following ? 'Bırak' : 'Takip'),
                  ),
                ],
              ),
              onTap: () => openUserProfile(tid),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget buildProfileTab() {
    final data = profileData ?? currentUser;
    final myPosts = data['posts'] is List ? data['posts'] as List : const [];
    return centeredContent(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    userAvatar(username, avatarUrl: userAvatarUrl, radius: 32),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '@$username',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(safeString(data['bio'])),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: showEditProfileDialog,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text('Gönderi: ${data['post_count'] ?? myPosts.length}'),
                    TextButton(
                      onPressed: () => showUserListSheet(
                        context: context,
                        title: 'Takipçiler',
                        endpoint: '/followers/$userId',
                        onOpenProfile: openUserProfile,
                      ),
                      child: Text('Takipçi: ${data['follower_count'] ?? 0}'),
                    ),
                    TextButton(
                      onPressed: () => showUserListSheet(
                        context: context,
                        title: 'Takip edilenler',
                        endpoint: '/follows/$userId',
                        onOpenProfile: openUserProfile,
                      ),
                      child: Text('Takip: ${data['following_count'] ?? 0}'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ...myPosts.map((mp) {
            final p = mp as Map;
            final pid = toInt(p['post_id']) ?? 0;
            final liked = likedPostIds.contains(pid) || (p['is_liked'] == true);
            final likeCount = toInt(p['like_count']) ?? 0;
            return GlassCard(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(safeString(p['content'])),
                subtitle: Text('$likeCount beğeni'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(
                        liked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: liked ? accentPink : mutedColor,
                      ),
                      onPressed: () => toggleLikePost(pid),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () => deletePost(pid),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class UserProfileScreen extends StatefulWidget {
  final Map<String, dynamic> currentUser;
  final int targetUserId;

  const UserProfileScreen({
    super.key,
    required this.currentUser,
    required this.targetUserId,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  Map<String, dynamic>? profile;
  bool isLoading = true;
  int get myUserId => toInt(widget.currentUser['user_id']) ?? 0;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final r = await http.get(
        Uri.parse(
          '$kBaseUrl/profile/${widget.targetUserId}?viewer_id=$myUserId',
        ),
      );
      if (r.statusCode == 200 && mounted) {
        final d = safeJsonDecode(r.body);
        if (d is Map) {
          setState(() => profile = Map<String, dynamic>.from(d));
        }
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uname = safeString(profile?['username'], 'Profil');
    final postsList = profile?['posts'] is List
        ? profile!['posts'] as List
        : const [];
    return Scaffold(
      appBar: AppBar(title: Text('@$uname')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                GlassCard(child: Text(safeString(profile?['bio']))),
                const SizedBox(height: 12),
                ...postsList.map(
                  (p) => GlassCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Text(safeString((p as Map)['content'])),
                  ),
                ),
              ],
            ),
    );
  }
}

class CommentsScreen extends StatefulWidget {
  final Map<String, dynamic> currentUser;
  final int postId;
  final void Function(int userId)? onOpenProfile;

  const CommentsScreen({
    super.key,
    required this.currentUser,
    required this.postId,
    this.onOpenProfile,
  });

  @override
  State<CommentsScreen> createState() => _CommentsScreenState();
}

class _CommentsScreenState extends State<CommentsScreen> {
  List<dynamic> comments = [];
  final commentController = TextEditingController();
  int get userId => toInt(widget.currentUser['user_id']) ?? 0;

  @override
  void initState() {
    super.initState();
    fetchComments();
  }

  Future<void> fetchComments() async {
    final r = await http.get(
      Uri.parse('$kBaseUrl/posts/${widget.postId}/comments'),
    );
    if (r.statusCode == 200 && mounted) {
      final d = safeJsonDecode(r.body);
      if (d is List) setState(() => comments = d);
    }
  }

  Future<void> addComment() async {
    final text = commentController.text.trim();
    if (text.isEmpty) return;
    final r = await http.post(
      Uri.parse('$kBaseUrl/comments'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'post_id': widget.postId,
        'user_id': userId,
        'content': text,
      }),
    );
    if (r.statusCode == 201) {
      commentController.clear();
      await fetchComments();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yorumlar')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: comments.map((c) {
                final m = c as Map;
                return GlassCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    title: Text('@${safeString(m['username'])}'),
                    subtitle: Text(safeString(m['content'])),
                  ),
                );
              }).toList(),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: commentController,
                  decoration: const InputDecoration(hintText: 'Yorum yaz...'),
                ),
              ),
              IconButton(
                onPressed: addComment,
                icon: const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class MessagesScreen extends StatefulWidget {
  final Map<String, dynamic> currentUser;
  final void Function(int userId)? onOpenProfile;

  const MessagesScreen({
    super.key,
    required this.currentUser,
    this.onOpenProfile,
  });

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  List<dynamic> conversations = [];
  int get userId => toInt(widget.currentUser['user_id']) ?? 0;

  @override
  void initState() {
    super.initState();
    fetchConversations();
  }

  Future<void> fetchConversations() async {
    final r = await http.get(Uri.parse('$kBaseUrl/conversations/$userId'));
    if (r.statusCode == 200 && mounted) {
      final d = safeJsonDecode(r.body);
      if (d is List) setState(() => conversations = d);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: conversations.map((raw) {
        final m = raw as Map;
        final oid = toInt(m['other_user_id']) ?? 0;
        final uname = safeString(m['username']);
        return GlassCard(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            title: Text('@$uname'),
            subtitle: Text(safeString(m['last_message'])),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(
                  currentUser: widget.currentUser,
                  otherUserId: oid,
                  otherUsername: uname,
                ),
              ),
            ).then((_) => fetchConversations()),
          ),
        );
      }).toList(),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final Map<String, dynamic> currentUser;
  final int otherUserId;
  final String otherUsername;
  final String? otherAvatarUrl;

  const ChatScreen({
    super.key,
    required this.currentUser,
    required this.otherUserId,
    required this.otherUsername,
    this.otherAvatarUrl,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  List<dynamic> messages = [];
  final messageController = TextEditingController();
  int get userId => toInt(widget.currentUser['user_id']) ?? 0;

  @override
  void initState() {
    super.initState();
    loadMessages();
  }

  Future<void> loadMessages() async {
    final r = await http.get(
      Uri.parse('$kBaseUrl/messages/$userId/${widget.otherUserId}'),
    );
    if (r.statusCode == 200 && mounted) {
      final d = safeJsonDecode(r.body);
      if (d is List) setState(() => messages = d);
    }
  }

  Future<void> sendMessage() async {
    final text = messageController.text.trim();
    if (text.isEmpty) return;
    final r = await http.post(
      Uri.parse('$kBaseUrl/messages'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'sender_id': userId,
        'receiver_id': widget.otherUserId,
        'content': text,
      }),
    );
    if (r.statusCode == 201) {
      messageController.clear();
      await loadMessages();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('@${widget.otherUsername}')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: messages.map((raw) {
                final m = raw as Map;
                final mine = toInt(m['sender_id']) == userId;
                return Align(
                  alignment: mine
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: mine ? accent : Colors.white12,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(safeString(m['content'])),
                  ),
                );
              }).toList(),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: messageController,
                  decoration: const InputDecoration(hintText: 'Mesaj yaz...'),
                ),
              ),
              IconButton(
                onPressed: sendMessage,
                icon: const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
