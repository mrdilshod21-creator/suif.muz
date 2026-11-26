import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme/app_theme.dart';
import '../providers/app_providers.dart';
import 'settings_screen.dart';

/// 8-ekran: Profil (Mehmon rejimi, Hisobga kirish, Public/Yashirin maxfiylik, Ilova foni)
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Future<void> _showAuthSheet() async {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    bool isRegister = true;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isRegister ? "Hisob yaratish (Mehmon ma'lumotlari saqlanadi)" : 'Hisobga kirish',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 14),
              if (isRegister) ...[
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(hintText: 'Foydalanuvchi nomi'),
                ),
                const SizedBox(height: 10),
              ],
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(hintText: 'Email manzil'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(hintText: 'Parol'),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () async {
                  try {
                    final supa = ref.read(supabaseServiceProvider);
                    if (isRegister) {
                      await supa.signUpOrLinkEmail(
                        emailCtrl.text.trim(),
                        passCtrl.text,
                        nameCtrl.text.trim().isEmpty
                            ? 'Foydalanuvchi'
                            : nameCtrl.text.trim(),
                      );
                    } else {
                      await supa.signInWithEmail(
                        emailCtrl.text.trim(),
                        passCtrl.text,
                      );
                    }
                    final updated = await supa.fetchMyProfile();
                    if (updated != null) {
                      ref.read(userProfileProvider.notifier).state = updated;
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text('Xatolik: $e')),
                      );
                    }
                  }
                },
                child: Text(isRegister ? "Ro'yxatdan o'tish" : 'Kirish'),
              ),
              TextButton(
                onPressed: () => setModalState(() => isRegister = !isRegister),
                child: Text(
                  isRegister
                      ? 'Hisobingiz bormi? Kirish'
                      : "Hisobingiz yo'qmi? Ro'yxatdan o'tish",
                  style: const TextStyle(color: AppColors.mintAccent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickGalleryBackground() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file != null) {
      await ref.read(localStorageProvider).setCustomBgLocalPath(file.path);
      ref.read(customBgPathProvider.notifier).state = file.path;
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final local = ref.watch(localStorageProvider);
    final downloads = ref.watch(downloadManagerProvider);
    final templatesAsync = ref.watch(backgroundTemplatesProvider);
    final selectedTemplateId = ref.watch(selectedBgTemplateIdProvider);
    final customBgPath = ref.watch(customBgPathProvider);

    final favCount = local.getFavorites().length;
    final playlistCount = local.playlistCount;
    final dlCount = downloads.length;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Profil',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.settings_rounded, color: AppColors.mintAccent),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Mehmon rejimi / Foydalanuvchi kartasi
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.activeRow,
                  child: Icon(
                    profile.isGuest ? Icons.person_outline : Icons.person_rounded,
                    color: AppColors.mintAccent,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.username,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        profile.isGuest
                            ? "Mehmon rejimi • Ma'lumotlar qurilmada"
                            : (profile.isPublic
                                ? 'Public profil (Hamma ko‘radi)'
                                : 'Ghost rejimi (Yashirin)'),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (profile.isGuest)
                  ElevatedButton(
                    onPressed: _showAuthSheet,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                    child: const Text('Kirish →'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Statistika: Sevimli | Pleylist | Yuklama
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _StatCol(label: 'Sevimli', value: '$favCount'),
                Container(width: 1, height: 28, color: AppColors.borderSubtle),
                _StatCol(label: 'Pleylist', value: '$playlistCount'),
                Container(width: 1, height: 28, color: AppColors.borderSubtle),
                _StatCol(label: 'Yuklama', value: '$dlCount'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // Profil maxfiyligi (Public / Yashirin)
          Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceCard.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: SwitchListTile(
              title: const Text(
                "Profilni boshqalarga ko'rsatish",
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                profile.isPublic
                    ? 'Public: Faol tinglovchilar ro‘yxatida ko‘rinasiz'
                    : 'Hidden / Ghost: Serverda yashirin',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
              value: profile.isPublic,
              onChanged: (val) async {
                ref.read(userProfileProvider.notifier).state =
                    profile.copyWith(isPublic: val);
                await ref
                    .read(supabaseServiceProvider)
                    .updateProfileVisibility(val);
              },
            ),
          ),
          const SizedBox(height: 20),
          // Ilova foni (Template / Galereya)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Ilova foni (Template / Galereya)',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton.icon(
                onPressed: _pickGalleryBackground,
                icon: const Icon(Icons.photo_library_rounded,
                    color: AppColors.mintAccent, size: 18),
                label: const Text('Galereya',
                    style: TextStyle(color: AppColors.mintAccent)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 95,
            child: templatesAsync.when(
              data: (templates) => ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: templates.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final tpl = templates[index];
                  final isSelected =
                      customBgPath == null && selectedTemplateId == tpl.id;
                  return GestureDetector(
                    onTap: () async {
                      await local.setCustomBgLocalPath(null);
                      await local.setSelectedBgTemplateId(tpl.id);
                      ref.read(customBgPathProvider.notifier).state = null;
                      ref.read(selectedBgTemplateIdProvider.notifier).state =
                          tpl.id;
                    },
                    child: Container(
                      width: 110,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: tpl.colors),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.mintAccent
                              : AppColors.borderSubtle,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: Text(
                          tpl.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ),
          if (customBgPath != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextButton(
                onPressed: () async {
                  await local.setCustomBgLocalPath(null);
                  ref.read(customBgPathProvider.notifier).state = null;
                },
                child: const Text(
                  'Galereya fonini bekor qilish',
                  style: TextStyle(color: AppColors.danger),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCol extends StatelessWidget {
  final String label;
  final String value;
  const _StatCol({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.mintAccent,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}
