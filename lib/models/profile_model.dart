import 'dart:ui';

class UserProfile {
  final String id;
  final String username;
  final String? avatarUrl;
  final bool isGuest;
  final bool isPublic;
  final String? bgTemplateId;
  final String? customBgLocal;

  const UserProfile({
    required this.id,
    required this.username,
    this.avatarUrl,
    this.isGuest = true,
    this.isPublic = true,
    this.bgTemplateId,
    this.customBgLocal,
  });

  factory UserProfile.guest() => const UserProfile(
        id: 'local-guest',
        username: 'Mehmon foydalanuvchi',
        isGuest: true,
        isPublic: false,
      );

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      username: map['username'] as String? ?? 'Foydalanuvchi',
      avatarUrl: map['avatar_url'] as String?,
      isGuest: map['is_guest'] as bool? ?? true,
      isPublic: map['is_public'] as bool? ?? true,
      bgTemplateId: map['bg_template_id'] as String?,
      customBgLocal: map['custom_bg_local'] as String?,
    );
  }

  UserProfile copyWith({
    String? username,
    String? avatarUrl,
    bool? isGuest,
    bool? isPublic,
    String? bgTemplateId,
    String? customBgLocal,
  }) {
    return UserProfile(
      id: id,
      username: username ?? this.username,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isGuest: isGuest ?? this.isGuest,
      isPublic: isPublic ?? this.isPublic,
      bgTemplateId: bgTemplateId ?? this.bgTemplateId,
      customBgLocal: customBgLocal ?? this.customBgLocal,
    );
  }
}

class BackgroundTemplate {
  final String id;
  final String title;
  final String category;
  final String mediaType; // 'image' | 'video' | 'gradient'
  final String fileUrl;
  final List<Color> colors;

  const BackgroundTemplate({
    required this.id,
    required this.title,
    required this.category,
    required this.mediaType,
    required this.fileUrl,
    required this.colors,
  });

  static List<BackgroundTemplate> get defaults => const [
        BackgroundTemplate(
          id: 'emerald-night',
          title: 'Zumrad Kecha',
          category: 'emerald',
          mediaType: 'gradient',
          fileUrl: '',
          colors: [Color(0xFF0C1110), Color(0xFF15221E), Color(0xFF223831)],
        ),
        BackgroundTemplate(
          id: 'mint-neon',
          title: 'Yalpiz Neon',
          category: 'neon',
          mediaType: 'gradient',
          fileUrl: '',
          colors: [Color(0xFF0A1914), Color(0xFF123529), Color(0xFF2D6B52)],
        ),
        BackgroundTemplate(
          id: 'ocean-deep',
          title: 'Okean Chuqurligi',
          category: 'ambient',
          mediaType: 'gradient',
          fileUrl: '',
          colors: [Color(0xFF091418), Color(0xFF0F2933), Color(0xFF1A4552)],
        ),
        BackgroundTemplate(
          id: 'dark-forest',
          title: "Tungi O'rmon",
          category: 'emerald',
          mediaType: 'gradient',
          fileUrl: '',
          colors: [Color(0xFF070D0B), Color(0xFF132920), Color(0xFF1F4435)],
        ),
      ];

  factory BackgroundTemplate.fromMap(Map<String, dynamic> map) {
    final rawColors = (map['colors_json'] as List?)?.cast<String>() ?? [];
    final parsed = rawColors
        .map((hex) => Color(int.parse(hex.replaceFirst('#', '0xFF'))))
        .toList();
    return BackgroundTemplate(
      id: map['id'] as String,
      title: map['title'] as String? ?? 'Template',
      category: map['category'] as String? ?? 'emerald',
      mediaType: map['media_type'] as String? ?? 'gradient',
      fileUrl: map['file_url'] as String? ?? '',
      colors: parsed.isNotEmpty
          ? parsed
          : const [Color(0xFF0C1110), Color(0xFF15221E), Color(0xFF223831)],
    );
  }
}

class ActiveListener {
  final String id;
  final String username;
  final String? avatarUrl;
  final int totalPlays;
  final int totalMinutes;

  const ActiveListener({
    required this.id,
    required this.username,
    this.avatarUrl,
    required this.totalPlays,
    required this.totalMinutes,
  });

  factory ActiveListener.fromMap(Map<String, dynamic> map) {
    return ActiveListener(
      id: map['id'] as String,
      username: map['username'] as String? ?? 'Tinglovchi',
      avatarUrl: map['avatar_url'] as String?,
      totalPlays: (map['total_plays'] as num?)?.toInt() ?? 0,
      totalMinutes: (map['total_minutes'] as num?)?.toInt() ?? 0,
    );
  }
}
