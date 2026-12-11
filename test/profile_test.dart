import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:h2s_sentinel/features/profile/photo_processing.dart';
import 'package:h2s_sentinel/features/profile/profile_provider.dart';
import 'package:h2s_sentinel/features/profile/profile_screen.dart';
import 'package:h2s_sentinel/features/profile/profile_service.dart';
import 'package:h2s_sentinel/features/profile/worker_avatar.dart';
import 'package:h2s_sentinel/features/profile/worker_profile.dart';
import 'package:h2s_sentinel/l10n/app_localizations.dart';
import 'package:h2s_sentinel/providers/locale_provider.dart';
import 'package:h2s_sentinel/providers/worker_provider.dart';

const _device = 'dev-aaaa-0000';

WorkerProfile _profile({
  PhotoStatus status = PhotoStatus.none,
  String? photoPath,
}) =>
    WorkerProfile(
      workerId: 'w-1',
      employeeId: 'E-100',
      name: 'Ramesh Kumar',
      nameHi: 'रमेश कुमार',
      photoStatus: status,
      photoPath: photoPath,
      deviceIds: const [_device],
    );

class FakeProfileService implements ProfileService {
  FakeProfileService({this.validCode = 'AAAAA-BBBBB'});

  final String validCode;
  ClaimFailure? forcedFailure;
  WorkerProfile? stored;
  bool myProfileThrows = false;
  bool uploadThrows = false;
  List<DirectoryEntry> entries = const [];
  final claims = <(String, String)>[];
  final uploads = <Uint8List>[];

  @override
  Future<ClaimResult> claim(String code, String deviceId) async {
    claims.add((code, deviceId));
    if (forcedFailure != null) return ClaimResult.failed(forcedFailure!);
    final norm = code.toUpperCase().replaceAll('-', '');
    if (norm != validCode.replaceAll('-', '')) {
      return const ClaimResult.failed(ClaimFailure.invalid);
    }
    stored = _profile();
    return ClaimResult.ok(stored!);
  }

  @override
  Future<WorkerProfile?> myProfile() async {
    if (myProfileThrows) throw const ProfileOfflineException();
    return stored;
  }

  @override
  Future<WorkerProfile> uploadPhoto(String workerId, Uint8List jpeg) async {
    if (uploadThrows) throw const ProfileOfflineException();
    uploads.add(jpeg);
    return stored = _profile(
        status: PhotoStatus.pending, photoPath: '$workerId/x.jpg');
  }

  @override
  Future<Uint8List?> downloadPhoto(String path) async => null;

  @override
  Future<List<DirectoryEntry>> directory() async => entries;
}

Future<ProviderContainer> _container(FakeProfileService? service) async {
  SharedPreferences.setMockInitialValues({});
  final c = ProviderContainer(overrides: [
    workerIdProvider.overrideWithValue(_device),
    profileServiceProvider.overrideWithValue(service),
  ]);
  addTearDown(c.dispose);
  c.read(profileProvider);
  await Future<void>.delayed(Duration.zero);
  return c;
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('names', () {
    test('initials handle English and Devanagari', () {
      expect(initialsOf('Ramesh Kumar'), 'RK');
      // Whole user-perceived letters: क + ु is one letter, कु.
      expect(initialsOf('रमेश कुमार'), 'रकु');
      expect(initialsOf('Sita'), 'S');
      expect(initialsOf('  '), '');
    });

    test('Hindi name is used in Hindi when the supervisor gave one', () {
      final p = _profile();
      expect(p.displayName('en'), 'Ramesh Kumar');
      expect(p.displayName('hi'), 'रमेश कुमार');
      const noHindi = WorkerProfile(
          workerId: 'w', employeeId: 'e', name: 'Sita Devi');
      expect(noHindi.displayName('hi'), 'Sita Devi');
    });

    test('directory resolves the worker id and every registered device id',
        () {
      final dir = WorkerDirectory(const [
        DirectoryEntry(
          workerId: 'w-2',
          employeeId: 'E-2',
          name: 'Asha',
          deviceIds: ['old-phone', 'new-phone'],
        ),
      ]);
      expect(dir.entryFor('w-2')?.name, 'Asha');
      expect(dir.entryFor('old-phone')?.name, 'Asha');
      expect(dir.entryFor('new-phone')?.name, 'Asha');
      expect(dir.entryFor('someone-else'), isNull);
    });

    test('unnamed workers fall back to WRK-XXXX; own name wins', () {
      final names = WorkerNames(
        deviceId: _device,
        profile: _profile(),
        directory: WorkerDirectory(const [
          DirectoryEntry(workerId: 'w-2', employeeId: 'E-2', name: 'Asha'),
        ]),
      );
      expect(names.labelOf('w-2', 'en'), 'Asha');
      expect(names.labelOf(_device, 'hi'), 'रमेश कुमार');
      expect(names.labelOf('abcd1234-0000', 'en'), 'WRK-ABCD');
      expect(names.isMe(_device), isTrue);
      expect(names.isMe('w-2'), isFalse);
    });

    test('profile survives a JSON round trip', () {
      final p = _profile(status: PhotoStatus.approved, photoPath: 'w-1/a.jpg');
      final back = WorkerProfile.fromJson(p.toJson());
      expect(back.name, p.name);
      expect(back.nameHi, p.nameHi);
      expect(back.photoStatus, PhotoStatus.approved);
      expect(back.deviceIds, [_device]);
    });
  });

  group('ProfileNotifier', () {
    test('a valid claim links the device and sends this device\'s id',
        () async {
      final svc = FakeProfileService();
      final c = await _container(svc);
      final r = await c.read(profileProvider.notifier).claim('aaaaa-bbbbb');
      expect(r.isOk, isTrue);
      expect(c.read(profileProvider).isLinked, isTrue);
      expect(c.read(profileProvider).profile!.name, 'Ramesh Kumar');
      expect(svc.claims.single.$2, _device);
    });

    test('a wrong code leaves the device unlinked', () async {
      final c = await _container(FakeProfileService());
      final r = await c.read(profileProvider.notifier).claim('ZZZZZ-ZZZZZ');
      expect(r.failure, ClaimFailure.invalid);
      expect(c.read(profileProvider).isLinked, isFalse);
    });

    test('offline claim reports offline', () async {
      final svc = FakeProfileService()..forcedFailure = ClaimFailure.offline;
      final c = await _container(svc);
      final r = await c.read(profileProvider.notifier).claim('AAAAA-BBBBB');
      expect(r.failure, ClaimFailure.offline);
    });

    test('without cloud, claiming reports offline instead of crashing',
        () async {
      final c = await _container(null);
      final r = await c.read(profileProvider.notifier).claim('AAAAA-BBBBB');
      expect(r.failure, ClaimFailure.offline);
    });

    test('the claim is remembered across launches', () async {
      final svc = FakeProfileService();
      final c = await _container(svc);
      await c.read(profileProvider.notifier).claim('AAAAA-BBBBB');

      // A fresh container reading the same stored preferences.
      final again = ProviderContainer(overrides: [
        workerIdProvider.overrideWithValue(_device),
        profileServiceProvider.overrideWithValue(null),
      ]);
      addTearDown(again.dispose);
      again.read(profileProvider);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(again.read(profileProvider).profile?.employeeId, 'E-100');
    });

    test('offline refresh keeps the saved profile', () async {
      final svc = FakeProfileService();
      final c = await _container(svc);
      await c.read(profileProvider.notifier).claim('AAAAA-BBBBB');
      svc.myProfileThrows = true;
      await c.read(profileProvider.notifier).refresh();
      expect(c.read(profileProvider).isLinked, isTrue);
    });

    test('a claim that no longer exists on the server unlinks the device',
        () async {
      final svc = FakeProfileService();
      final c = await _container(svc);
      await c.read(profileProvider.notifier).claim('AAAAA-BBBBB');
      svc.stored = null; // deactivated, or claimed on another phone
      await c.read(profileProvider.notifier).refresh();
      expect(c.read(profileProvider).isLinked, isFalse);
    });

    test('a new photo shows at once and goes for approval', () async {
      final svc = FakeProfileService();
      final c = await _container(svc);
      final n = c.read(profileProvider.notifier);
      await n.claim('AAAAA-BBBBB');

      final jpeg = Uint8List.fromList([1, 2, 3]);
      expect(await n.setPhoto(jpeg), isTrue);
      final s = c.read(profileProvider);
      expect(s.photo, jpeg);
      expect(s.profile!.photoStatus, PhotoStatus.pending);
      expect(s.upload, PhotoUploadState.uploaded);
      expect(svc.uploads.single, jpeg);
    });

    test('a failed upload keeps the photo on this phone', () async {
      final svc = FakeProfileService()..uploadThrows = true;
      final c = await _container(svc);
      final n = c.read(profileProvider.notifier);
      await n.claim('AAAAA-BBBBB');

      final jpeg = Uint8List.fromList([9]);
      expect(await n.setPhoto(jpeg), isFalse);
      expect(c.read(profileProvider).photo, jpeg);
      expect(c.read(profileProvider).upload, PhotoUploadState.failed);
    });

    test('no photo can be set before linking', () async {
      final c = await _container(FakeProfileService());
      expect(
          await c
              .read(profileProvider.notifier)
              .setPhoto(Uint8List.fromList([1])),
          isFalse);
    });
  });

  group('photo processing', () {
    testWidgets('crops to a 256 px square JPEG', (t) async {
      final wide = img.Image(width: 600, height: 300);
      img.fill(wide, color: img.ColorRgb8(200, 30, 30));
      final out = await t
          .runAsync(() => processProfilePhoto(img.encodePng(wide)));
      final decoded = img.decodeJpg(out!)!;
      expect(decoded.width, profilePhotoSize);
      expect(decoded.height, profilePhotoSize);
      expect(out.length, lessThan(200 * 1024)); // bucket limit
    });

    testWidgets('a small image is not enlarged', (t) async {
      final small = img.Image(width: 100, height: 120);
      final out =
          await t.runAsync(() => processProfilePhoto(img.encodePng(small)));
      final decoded = img.decodeJpg(out!)!;
      expect(decoded.width, 100);
      expect(decoded.height, 100);
    });

    testWidgets('garbage bytes give null, not a crash', (t) async {
      final out = await t
          .runAsync(() => processProfilePhoto(Uint8List.fromList([0, 1, 2])));
      expect(out, isNull);
    });
  });

  group('ProfileScreen', () {
    Future<(FakeProfileService, ProviderContainer)> pump(
      WidgetTester t, {
      Locale? locale,
      bool linked = false,
    }) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = const Size(800, 1800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final svc = FakeProfileService();
      if (linked) svc.stored = _profile();
      final c = ProviderContainer(overrides: [
        workerIdProvider.overrideWithValue(_device),
        profileServiceProvider.overrideWithValue(svc),
        if (locale != null)
          initialLocaleProvider.overrideWithValue(locale),
      ]);
      addTearDown(c.dispose);
      if (linked) await c.read(profileProvider.notifier).claim('AAAAA-BBBBB');
      await t.pumpWidget(UncontrolledProviderScope(
        container: c,
        child: Consumer(builder: (context, ref, _) {
          return MaterialApp(
            locale: ref.watch(localeProvider),
            supportedLocales: supportedAppLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: const ProfileScreen(),
          );
        }),
      ));
      await t.pumpAndSettle();
      return (svc, c);
    }

    testWidgets('not linked: shows the claim form, no photo button',
        (t) async {
      await pump(t);
      expect(find.byKey(const Key('claim-code')), findsOneWidget);
      expect(find.byKey(const Key('change-photo')), findsNothing);
      expect(find.text('WRK-DEV-'), findsNothing);
      expect(find.text('NOT LINKED TO A WORKER YET'), findsOneWidget);
    });

    testWidgets('a wrong code shows an error and stays unlinked', (t) async {
      await pump(t);
      await t.enterText(find.byKey(const Key('claim-code')), 'zzzzz-zzzzz');
      await t.tap(find.byKey(const Key('link-button')));
      await t.pumpAndSettle();
      expect(find.textContaining("wasn't recognised"), findsOneWidget);
      expect(find.byKey(const Key('claim-code')), findsOneWidget);
    });

    testWidgets('the right code links and shows the supervisor\'s name',
        (t) async {
      await pump(t);
      await t.enterText(find.byKey(const Key('claim-code')), 'aaaaa-bbbbb');
      await t.tap(find.byKey(const Key('link-button')));
      await t.pumpAndSettle();
      expect(find.text('Ramesh Kumar'), findsOneWidget);
      expect(find.textContaining('E-100'), findsOneWidget);
      expect(find.byKey(const Key('change-photo')), findsOneWidget);
      expect(find.byKey(const Key('claim-code')), findsNothing);
      // The name is displayed, never editable.
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('linked worker sees Hindi name after switching language',
        (t) async {
      await pump(t, linked: true);
      expect(find.text('Ramesh Kumar'), findsOneWidget);
      await t.tap(find.byKey(const Key('lang-hi')));
      await t.pumpAndSettle();
      expect(find.text('रमेश कुमार'), findsOneWidget);
      expect(find.text('प्रोफ़ाइल'), findsOneWidget);
      await t.tap(find.byKey(const Key('lang-en')));
      await t.pumpAndSettle();
      expect(find.text('PROFILE'), findsOneWidget);
    });

    testWidgets('pending photo explains it is awaiting approval', (t) async {
      final (svc, c) = await pump(t, linked: true);
      // The supervisor has not reviewed the photo yet.
      svc.stored = _profile(status: PhotoStatus.pending, photoPath: 'w-1/a.jpg');
      await c.read(profileProvider.notifier).refresh();
      await t.pump();
      expect(find.byKey(const Key('photo-status')), findsOneWidget);
      expect(find.textContaining('waiting for your supervisor'),
          findsOneWidget);
    });

    testWidgets('language choice is saved', (t) async {
      final (_, c) = await pump(t);
      await t.tap(find.byKey(const Key('lang-hi')));
      await t.pumpAndSettle();
      expect(c.read(localeProvider), const Locale('hi'));
      expect(await loadSavedLocale(), const Locale('hi'));
      await t.tap(find.byKey(const Key('lang-system')));
      await t.pumpAndSettle();
      expect(c.read(localeProvider), isNull);
    });
  });

  group('WorkerAvatar', () {
    testWidgets('initials for a named teammate with no approved photo',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer(overrides: [
        workerIdProvider.overrideWithValue(_device),
        profileServiceProvider.overrideWithValue(null),
        directoryProvider.overrideWith((ref) async => WorkerDirectory(const [
              DirectoryEntry(
                  workerId: 'w-2',
                  employeeId: 'E-2',
                  name: 'Asha Rao',
                  deviceIds: ['asha-phone']),
            ])),
      ]);
      addTearDown(c.dispose);
      await c.read(directoryProvider.future);
      await t.pumpWidget(UncontrolledProviderScope(
        container: c,
        child: const MaterialApp(
          home: Column(children: [
            WorkerAvatar(workerId: 'asha-phone'),
            WorkerAvatar(
                workerId: 'stranger-1', fallback: Icon(Icons.badge_rounded)),
          ]),
        ),
      ));
      await t.pump();
      expect(find.text('AR'), findsOneWidget);
      expect(find.byIcon(Icons.badge_rounded), findsOneWidget);
    });
  });
}
