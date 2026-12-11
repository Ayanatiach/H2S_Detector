import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/theme/app_palette.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/locale_provider.dart';
import '../../providers/worker_provider.dart';
import 'photo_processing.dart';
import 'profile_provider.dart';
import 'profile_service.dart';
import 'worker_avatar.dart';
import 'worker_profile.dart';

/// Opened from the profile picture at the top right: language, photo, and
/// linking this phone to the worker record the supervisor created.
///
/// The name is the supervisor's and is deliberately not editable here.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, this.imagePicker});

  /// Tests inject a fake picker.
  final ImagePicker? imagePicker;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _code = TextEditingController();
  bool _linking = false;
  String? _claimError;

  @override
  void initState() {
    super.initState();
    // Pick up review decisions and restore the photo after a reinstall.
    Future.microtask(() async {
      final n = ref.read(profileProvider.notifier);
      await n.refresh();
      await n.restorePhotoIfMissing();
    });
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _link() async {
    final l = context.l10n;
    final code = _code.text.trim();
    if (code.isEmpty || _linking) return;
    setState(() {
      _linking = true;
      _claimError = null;
    });
    final result = await ref.read(profileProvider.notifier).claim(code);
    if (!mounted) return;
    setState(() {
      _linking = false;
      _claimError = switch (result.failure) {
        null => null,
        ClaimFailure.invalid => l.claimInvalid,
        ClaimFailure.tooMany => l.claimTooMany,
        ClaimFailure.offline => l.claimNoNetwork,
        ClaimFailure.failed => l.claimFailed,
      };
    });
    final profile = result.profile;
    if (profile != null) {
      _code.clear();
      final lang = Localizations.localeOf(context).languageCode;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(l.claimSuccess(profile.displayName(lang))),
      ));
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await (widget.imagePicker ?? ImagePicker()).pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 90,
        preferredCameraDevice: CameraDevice.front,
      );
      if (picked == null) return;
      final jpeg = await processProfilePhoto(await picked.readAsBytes());
      if (jpeg == null) throw const FormatException('unreadable image');
      final ok = await ref.read(profileProvider.notifier).setPhoto(jpeg);
      messenger.showSnackBar(
          SnackBar(content: Text(ok ? l.photoUploaded : l.photoFailed)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l.photoFailed)));
    }
  }

  void _choosePhotoSource() {
    final l = context.l10n;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.palette.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: Text(l.takePhoto),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: Text(l.chooseFromGallery),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final p = context.palette;
    final state = ref.watch(profileProvider);
    final profile = state.profile;
    final deviceId = ref.watch(workerIdProvider);
    final lang = Localizations.localeOf(context).languageCode;

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        elevation: 0,
        foregroundColor: p.textPrimary,
        title: Text(
          l.profileTitle,
          style: GoogleFonts.jetBrainsMono(
              fontSize: 14, fontWeight: FontWeight.bold, color: p.textPrimary),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // ── Photo + name ────────────────────────────────────────────────
          Center(
            child: Stack(
              children: [
                WorkerAvatar(
                  workerId: deviceId,
                  radius: 52,
                  backgroundColor: p.surfaceVariant,
                  foregroundColor: p.textPrimary,
                  fallback: Icon(Icons.person_rounded,
                      size: 54, color: p.textSecondary),
                ),
                if (profile != null)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Material(
                      color: AppColors.accent,
                      shape: const CircleBorder(),
                      child: IconButton(
                        key: const Key('change-photo'),
                        tooltip: l.changePhoto,
                        onPressed: state.upload == PhotoUploadState.uploading
                            ? null
                            : _choosePhotoSource,
                        icon: const Icon(Icons.photo_camera_rounded,
                            color: Colors.white, size: 18),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (profile != null) ...[
            Text(
              profile.displayName(lang),
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: p.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              '${l.employeeId}: ${profile.employeeId}',
              textAlign: TextAlign.center,
              style: GoogleFonts.jetBrainsMono(
                  fontSize: 11, color: p.textSecondary),
            ),
            const SizedBox(height: 6),
            Text(
              l.nameLockedNote,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(fontSize: 12, color: p.textDisabled),
            ),
            const SizedBox(height: 10),
            _PhotoStatusLine(state: state),
          ] else ...[
            Text(
              workerLabel(deviceId),
              textAlign: TextAlign.center,
              style: GoogleFonts.jetBrainsMono(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: p.textPrimary),
            ),
            const SizedBox(height: 18),
            _ClaimCard(
              controller: _code,
              linking: _linking,
              error: _claimError,
              onLink: _link,
            ),
          ],

          const SizedBox(height: 28),
          // ── Language ────────────────────────────────────────────────────
          _SectionLabel(l.languageTitle),
          const SizedBox(height: 8),
          const _LanguagePicker(),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: GoogleFonts.jetBrainsMono(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: context.palette.textSecondary,
        ),
      );
}

class _PhotoStatusLine extends StatelessWidget {
  const _PhotoStatusLine({required this.state});
  final ProfileState state;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final String? text;
    Color color = context.palette.textSecondary;
    if (state.upload == PhotoUploadState.uploading) {
      text = l.photoUploading;
    } else if (state.upload == PhotoUploadState.failed) {
      text = l.photoFailed;
      color = AppColors.warning;
    } else {
      switch (state.profile?.photoStatus ?? PhotoStatus.none) {
        case PhotoStatus.pending:
          text = l.photoPending;
        case PhotoStatus.approved:
          text = l.photoApproved;
          color = AppColors.safe;
        case PhotoStatus.rejected:
        case PhotoStatus.removed:
          text = l.photoRejected;
          color = AppColors.warning;
        case PhotoStatus.none:
          text = null;
      }
    }
    if (text == null) return const SizedBox.shrink();
    return Text(
      text,
      key: const Key('photo-status'),
      textAlign: TextAlign.center,
      style: GoogleFonts.inter(fontSize: 12, height: 1.4, color: color),
    );
  }
}

class _ClaimCard extends StatelessWidget {
  const _ClaimCard({
    required this.controller,
    required this.linking,
    required this.error,
    required this.onLink,
  });

  final TextEditingController controller;
  final bool linking;
  final String? error;
  final VoidCallback onLink;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.notLinkedTitle,
            style: GoogleFonts.jetBrainsMono(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.warning),
          ),
          const SizedBox(height: 8),
          Text(
            l.notLinkedBody,
            style: GoogleFonts.inter(
                fontSize: 13, height: 1.5, color: p.textSecondary),
          ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('claim-code'),
            controller: controller,
            enabled: !linking,
            textCapitalization: TextCapitalization.characters,
            autocorrect: false,
            enableSuggestions: false,
            maxLength: 11,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9A-Za-z-]')),
              _UpperCaseFormatter(),
            ],
            style: GoogleFonts.jetBrainsMono(
                fontSize: 18, letterSpacing: 2, color: p.textPrimary),
            decoration: InputDecoration(
              labelText: l.claimCodeLabel,
              hintText: 'XXXXX-XXXXX',
              errorText: error,
              errorMaxLines: 3,
              counterText: '',
            ),
            onSubmitted: (_) => onLink(),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              key: const Key('link-button'),
              onPressed: linking ? null : onLink,
              child: Text(linking ? l.linking : l.linkAction),
            ),
          ),
        ],
      ),
    );
  }
}

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
          TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.copyWith(text: newValue.text.toUpperCase());
}

class _LanguagePicker extends ConsumerWidget {
  const _LanguagePicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final p = context.palette;
    final current = ref.watch(localeProvider)?.languageCode;
    final notifier = ref.read(localeProvider.notifier);

    Widget tile(String key, String label, String? code, Locale? locale) {
      final selected = current == code;
      return Material(
        color: selected ? AppColors.accent.withValues(alpha: 0.14) : p.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: Key(key),
          borderRadius: BorderRadius.circular(12),
          onTap: () => notifier.setLocale(locale),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: selected ? AppColors.accent : p.border,
                  width: selected ? 1.5 : 1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary),
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle_rounded,
                      color: AppColors.accent, size: 20),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        tile('lang-system', l.languageSystem, null, null),
        const SizedBox(height: 8),
        tile('lang-en', l.languageEnglish, 'en', const Locale('en')),
        const SizedBox(height: 8),
        tile('lang-hi', l.languageHindi, 'hi', const Locale('hi')),
      ],
    );
  }
}
