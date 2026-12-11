import 'package:characters/characters.dart';

/// Where a worker's own photo is in the supervisor's review.
enum PhotoStatus {
  none,
  pending,
  approved,
  rejected,
  removed;

  static PhotoStatus parse(Object? raw) => PhotoStatus.values.firstWhere(
        (s) => s.name == raw,
        orElse: () => PhotoStatus.none,
      );
}

/// A name in English and (optionally) Hindi, as entered by the supervisor.
/// The Hindi name is shown when the app is in Hindi and one exists.
String pickName(String name, String? nameHi, String languageCode) {
  final hi = nameHi?.trim();
  if (languageCode == 'hi' && hi != null && hi.isNotEmpty) return hi;
  return name;
}

/// Up to two initials for an avatar without a photo. Works for Devanagari
/// (takes whole user-perceived characters, not code units).
String initialsOf(String name) {
  final words =
      name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return '';
  final first = words.first.characters.first;
  if (words.length == 1) return first.toUpperCase();
  return (first + words.last.characters.first).toUpperCase();
}

/// The worker record this device has claimed (what `my_profile()` returns).
class WorkerProfile {
  const WorkerProfile({
    required this.workerId,
    required this.employeeId,
    required this.name,
    this.nameHi,
    this.photoStatus = PhotoStatus.none,
    this.photoPath,
    this.approvedPhotoPath,
    this.deviceIds = const [],
  });

  final String workerId;
  final String employeeId;
  final String name;
  final String? nameHi;
  final PhotoStatus photoStatus;
  final String? photoPath;
  final String? approvedPhotoPath;
  final List<String> deviceIds;

  String displayName(String languageCode) =>
      pickName(name, nameHi, languageCode);

  factory WorkerProfile.fromJson(Map<String, dynamic> j) => WorkerProfile(
        workerId: j['worker_id'] as String,
        employeeId: j['employee_id'] as String,
        name: j['name'] as String,
        nameHi: j['name_hi'] as String?,
        photoStatus: PhotoStatus.parse(j['photo_status']),
        photoPath: j['photo_path'] as String?,
        approvedPhotoPath: j['approved_photo_path'] as String?,
        deviceIds: (j['device_ids'] as List?)?.cast<String>() ?? const [],
      );

  Map<String, dynamic> toJson() => {
        'worker_id': workerId,
        'employee_id': employeeId,
        'name': name,
        'name_hi': nameHi,
        'photo_status': photoStatus.name,
        'photo_path': photoPath,
        'approved_photo_path': approvedPhotoPath,
        'device_ids': deviceIds,
      };
}

/// One row of the shared worker directory (what teammates may see).
class DirectoryEntry {
  const DirectoryEntry({
    required this.workerId,
    required this.employeeId,
    required this.name,
    this.nameHi,
    this.approvedPhotoPath,
    this.deviceIds = const [],
  });

  final String workerId;
  final String employeeId;
  final String name;
  final String? nameHi;
  final String? approvedPhotoPath;
  final List<String> deviceIds;

  String displayName(String languageCode) =>
      pickName(name, nameHi, languageCode);

  factory DirectoryEntry.fromJson(Map<String, dynamic> j) => DirectoryEntry(
        workerId: j['id'] as String,
        employeeId: j['employee_id'] as String,
        name: j['name'] as String,
        nameHi: j['name_hi'] as String?,
        approvedPhotoPath: j['approved_photo_path'] as String?,
        deviceIds: (j['device_ids'] as List?)?.cast<String>() ?? const [],
      );

  Map<String, dynamic> toJson() => {
        'id': workerId,
        'employee_id': employeeId,
        'name': name,
        'name_hi': nameHi,
        'approved_photo_path': approvedPhotoPath,
        'device_ids': deviceIds,
      };
}

/// Looks up the directory entry for whatever id is stamped on a reading
/// (the worker's own id or any device id registered to them).
class WorkerDirectory {
  WorkerDirectory(Iterable<DirectoryEntry> entries) {
    for (final e in entries) {
      _byId[e.workerId] = e;
      for (final d in e.deviceIds) {
        _byId[d] = e;
      }
    }
  }

  static final WorkerDirectory empty = WorkerDirectory(const []);

  final Map<String, DirectoryEntry> _byId = {};

  DirectoryEntry? entryFor(String id) => _byId[id];
  bool get isEmpty => _byId.isEmpty;
}
