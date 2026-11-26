import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../providers/app_providers.dart';

/// 9-ekran: Sozlamalar (Ijro, Ekvalayzer, Yuklash papkalarini boshqarish, Fonlar katalogi, Kesh)
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  double _cacheMb = 0.0;

  @override
  void initState() {
    super.initState();
    _loadCacheSize();
  }

  Future<void> _loadCacheSize() async {
    final mb = await ref.read(localStorageProvider).getCacheSizeMb();
    if (mounted) setState(() => _cacheMb = mb);
  }

  Future<void> _pickAndSaveFolder(
    String title,
    Future<void> Function(String) onSave,
  ) async {
    final picked = await FilePicker.platform.getDirectoryPath(dialogTitle: title);
    if (picked != null) {
      await onSave(picked);
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final local = ref.watch(localStorageProvider);
    final eqPreset = ref.watch(playerProvider.select((s) => s.equalizerPreset));
    final ambientBlur = ref.watch(ambientBlurProvider);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('Sozlamalar'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          _SectionTitle('IJRO VA OVOZ'),
          _SettingsCard(
            children: [
              SwitchListTile(
                title: const Text('Fonda ijro',
                    style: TextStyle(color: AppColors.textPrimary)),
                subtitle: const Text('Ekran qulflanganda ham tinglash',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                value: local.backgroundPlayback,
                onChanged: (v) async {
                  await local.setBackgroundPlayback(v);
                  setState(() {});
                },
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Avtomatik davom',
                    style: TextStyle(color: AppColors.textPrimary)),
                value: local.autoContinue,
                onChanged: (v) async {
                  await local.setAutoContinue(v);
                  setState(() {});
                },
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text('Ekvalayzer',
                    style: TextStyle(color: AppColors.textPrimary)),
                subtitle: Text(eqPreset,
                    style: const TextStyle(color: AppColors.mintAccent)),
                trailing: DropdownButton<String>(
                  value: eqPreset,
                  dropdownColor: AppColors.surfaceCard,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 'Standart', child: Text('Standart')),
                    DropdownMenuItem(value: 'Bass Boost', child: Text('Bass Boost')),
                    DropdownMenuItem(value: 'Vocal', child: Text('Vocal')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      ref.read(playerProvider.notifier).setEqualizerPreset(v);
                    }
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),
          _SectionTitle('YUKLAB OLISH'),
          _SettingsCard(
            children: [
              SwitchListTile(
                title: const Text('Faqat Wi-Fi orqali yuklash',
                    style: TextStyle(color: AppColors.textPrimary)),
                value: local.wifiOnlyDownload,
                onChanged: (v) async {
                  await local.setWifiOnlyDownload(v);
                  setState(() {});
                },
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text("Har gal yuklashdan oldin manzilni so'rash",
                    style: TextStyle(color: AppColors.textPrimary)),
                value: local.askFolderBeforeDownload,
                onChanged: (v) async {
                  await local.setAskFolderBeforeDownload(v);
                  setState(() {});
                },
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.audio_file_rounded,
                    color: AppColors.mintAccent),
                title: const Text('Audio papkasi',
                    style: TextStyle(color: AppColors.textPrimary)),
                subtitle: Text(local.audioFolder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 11)),
                trailing: const Icon(Icons.folder_open_rounded,
                    color: AppColors.textSecondary),
                onTap: () => _pickAndSaveFolder(
                    'Audio papkasini tanlang', local.setAudioFolder),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.video_file_rounded,
                    color: AppColors.mintAccent),
                title: const Text('Video / Klip papkasi',
                    style: TextStyle(color: AppColors.textPrimary)),
                subtitle: Text(local.videoFolder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 11)),
                trailing: const Icon(Icons.folder_open_rounded,
                    color: AppColors.textSecondary),
                onTap: () => _pickAndSaveFolder(
                    'Video papkasini tanlang', local.setVideoFolder),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.subtitles_rounded,
                    color: AppColors.mintAccent),
                title: const Text('Subtitrlar (.srt/.lrc) papkasi',
                    style: TextStyle(color: AppColors.textPrimary)),
                subtitle: Text(local.subtitleFolder,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 11)),
                trailing: const Icon(Icons.folder_open_rounded,
                    color: AppColors.textSecondary),
                onTap: () => _pickAndSaveFolder(
                    'Subtitr papkasini tanlang', local.setSubtitleFolder),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.cleaning_services_rounded,
                    color: AppColors.warning),
                title: const Text('Keshni tozalash',
                    style: TextStyle(color: AppColors.textPrimary)),
                subtitle: Text('${_cacheMb.toStringAsFixed(1)} MB band',
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12)),
                onTap: () async {
                  await local.clearCache();
                  await _loadCacheSize();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Kesh tozalandi!')),
                    );
                  }
                },
              ),
            ],
          ),

          const SizedBox(height: 18),
          _SectionTitle("KO'RINISH VA TIL"),
          _SettingsCard(
            children: [
              SwitchListTile(
                title: const Text('Muqovaga mos Ambient Blur',
                    style: TextStyle(color: AppColors.textPrimary)),
                value: ambientBlur,
                onChanged: (v) async {
                  await local.setAmbientBlurEnabled(v);
                  ref.read(ambientBlurProvider.notifier).state = v;
                },
              ),
              const Divider(height: 1),
              ListTile(
                title: const Text('Til',
                    style: TextStyle(color: AppColors.textPrimary)),
                trailing: DropdownButton<String>(
                  value: local.language,
                  dropdownColor: AppColors.surfaceCard,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: "O'zbekcha", child: Text("O'zbekcha")),
                    DropdownMenuItem(value: 'English', child: Text('English')),
                    DropdownMenuItem(value: 'Русский', child: Text('Русский')),
                  ],
                  onChanged: (v) async {
                    if (v != null) {
                      await local.setLanguage(v);
                      setState(() {});
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.mintAccent,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;
  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(children: children),
    );
  }
}
