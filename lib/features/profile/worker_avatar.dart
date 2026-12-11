import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/worker_provider.dart';
import 'profile_provider.dart';
import 'worker_profile.dart';

/// A worker's picture: their own photo (always), a teammate's *approved*
/// photo, otherwise the supervisor-given initials, otherwise [fallback].
class WorkerAvatar extends ConsumerWidget {
  const WorkerAvatar({
    super.key,
    required this.workerId,
    this.radius = 20,
    this.backgroundColor,
    this.foregroundColor = Colors.white,
    this.fallback,
  });

  final String workerId;
  final double radius;
  final Color? backgroundColor;
  final Color foregroundColor;

  /// Shown when there is neither a photo nor a name (e.g. an icon).
  final Widget? fallback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = ref.watch(workerNamesProvider);
    final lang = Localizations.localeOf(context).languageCode;
    final isMe = names.isMe(workerId);

    Uint8List? photo;
    if (isMe) {
      photo = ref.watch(profileProvider.select((s) => s.photo));
    } else {
      final path = names.directory.entryFor(workerId)?.approvedPhotoPath;
      if (path != null) {
        photo = ref.watch(workerPhotoProvider(path)).valueOrNull;
      }
    }

    final name = names.nameOf(workerId, lang);
    Widget? child;
    if (photo == null) {
      if (name != null && initialsOf(name).isNotEmpty) {
        child = Text(
          initialsOf(name),
          style: TextStyle(
            color: foregroundColor,
            fontWeight: FontWeight.w800,
            fontSize: radius * 0.8,
            letterSpacing: 0,
          ),
        );
      } else {
        child = fallback;
      }
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      foregroundImage: photo == null ? null : MemoryImage(photo),
      child: child,
    );
  }
}

/// The profile id for "my" avatar: this device's own id.
final myWorkerIdProvider = workerIdProvider;
