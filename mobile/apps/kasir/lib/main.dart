import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pos_data/pos_data.dart';
import 'package:pos_ui/pos_ui.dart';

import 'app/backup.dart';
import 'app/demo_boot.dart';
import 'app/license/license.dart';
import 'app/license/license_controller.dart';
import 'app/providers.dart';
import 'app/receipt_printer.dart';
import 'app/router.dart';

Future<void> main() async {
  final started = DateTime.now();
  WidgetsFlutterBinding.ensureInitialized();
  // PRD: layar kasir landscape penuh di tablet. HP hanya berdiri (portrait).
  final view = WidgetsBinding.instance.platformDispatcher.views.first;
  var size = view.physicalSize / view.devicePixelRatio;
  if (size.isEmpty) {
    // Di Android ukuran layar baru terisi setelah main() mulai; tanpa menunggu, HP dikira tablet.
    final ready = Completer<void>();
    final dispatcher = view.platformDispatcher;
    final previous = dispatcher.onMetricsChanged;
    dispatcher.onMetricsChanged = () {
      previous?.call();
      if (!view.physicalSize.isEmpty && !ready.isCompleted) ready.complete();
    };
    await ready.future.timeout(const Duration(seconds: 2), onTimeout: () {});
    dispatcher.onMetricsChanged = previous;
    size = view.physicalSize / view.devicePixelRatio;
  }
  // Ukuran tetap kosong setelah menunggu (mis. di test) dianggap tablet.
  final phone = !size.isEmpty && size.shortestSide < PosBreakpoints.phone;
  // Pulihkan cadangan yang menunggu dan simpan salinan sebelum migrasi, sebelum DB dibuka.
  await Future.wait([
    SystemChrome.setPreferredOrientations(
      phone
          ? [DeviceOrientation.portraitUp]
          : [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight],
    ),
    prepareDatabaseFile(PosDatabase.currentSchemaVersion),
  ]);
  final container = ProviderContainer();
  if (isDemoBuild) {
    // Seeding pertama bisa puluhan detik di browser; tampilkan pesan supaya tidak terlihat macet.
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: posTheme(),
        home: const SplashScreen(message: 'Menyiapkan data contoh…'),
      ),
    );
    await bootDemo(container);
  }
  // Muat pengaturan dulu supaya splash langsung memakai tema (Hangat/Terang/Gelap) dan warna merek
  // yang tersimpan, bukan tema bawaan yang lalu berganti.
  // Tanpa pendengar, stream pengaturan dijeda dan future-nya tidak pernah selesai.
  final keep = container.listen(settingsProvider, (_, _) {});
  try {
    await container
        .read(settingsProvider.future)
        .timeout(const Duration(seconds: 3));
  } on Object {
    // Gagal atau lambat: KasirApp tetap jalan dengan tema bawaan.
  }
  keep.close();
  // Waktu muat sebenarnya dihitung ke dalam durasi minimal splash, jadi tidak ada jeda tambahan
  // di perangkat yang lambat.
  final remaining = KasirApp.defaultSplash - DateTime.now().difference(started);
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: KasirApp(
        splashMinimum: remaining.isNegative ? Duration.zero : remaining,
      ),
    ),
  );
}

class KasirApp extends ConsumerStatefulWidget {
  const KasirApp({super.key, this.splashMinimum = defaultSplash});

  static const defaultSplash = Duration(milliseconds: 700);

  /// Splash tampil sedikitnya selama ini, supaya animasinya terbaca dan tidak berkedip.
  final Duration splashMinimum;

  @override
  ConsumerState<KasirApp> createState() => _KasirAppState();
}

class _KasirAppState extends ConsumerState<KasirApp> {
  late var _splashDone = widget.splashMinimum == Duration.zero;
  var _step = 0;

  /// Tablet bisa menyala berhari-hari: status lisensi dihitung ulang tiap ganti
  /// hari WIB, dan saat app dibuka lagi karena timer tidak jalan selagi tidur.
  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;

  void _recheckLicense() {
    ref.invalidate(licenseStatusProvider);
    _scheduleLicenseCheck();
  }

  void _scheduleLicenseCheck() {
    _midnight?.cancel();
    _midnight = Timer(
      untilNextWibMidnight(ref.read(clockProvider)()),
      _recheckLicense,
    );
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  /// Tahap yang tampil di splash, berganti merata selama [KasirApp.splashMinimum].
  static const _steps = [
    'Memuat pengaturan…',
    'Menyiapkan data toko…',
    'Hampir siap…',
  ];

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _recheckLicense);
    _scheduleLicenseCheck();
    if (_splashDone) return;
    final slice = widget.splashMinimum ~/ _steps.length;
    for (var i = 1; i < _steps.length; i++) {
      Future.delayed(slice * i, () {
        if (mounted) setState(() => _step = i);
      });
    }
    Future.delayed(widget.splashMinimum, () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    // Tunggu pengaturan dan lisensi pertama supaya redirect setup/aktivasi tidak berkedip.
    // Keduanya di-watch sejak awal supaya dimuat selagi splash tampil.
    final hasSettings = ref.watch(settingsProvider.select((s) => s.hasValue));
    final hasLicense = ref.watch(
      licenseStatusProvider.select((s) => s != null),
    );
    final ready = _splashDone && hasSettings && hasLicense;
    final settingsError = ref.watch(settingsProvider.select((s) => s.error));
    // Lisensi berhenti aktif: tutup dialog dan halaman bayar yang masih terbuka,
    // karena tombol simpannya tidak lagi memeriksa izin.
    ref.listen(licenseStatusProvider, (prev, next) {
      if (prev == LicenseStatus.active && next != LicenseStatus.active) {
        // Setelah frame ini: refresh router yang dipicu status yang sama akan
        // memasang lagi /bayar bila ditutup lebih dulu.
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => rootNavigatorKey.currentState?.popUntil((r) => r.isFirst),
        );
        WidgetsBinding.instance.ensureVisualUpdate();
      }
    });
    final brand = ref.watch(
      settingsProvider.select((s) => s.value?.brandColor),
    );
    final scheme = PosScheme.fromDb(
      ref.watch(settingsProvider.select((s) => s.value?.colorScheme)),
    );
    // Warna dibaca dari PosColors, bukan dari Theme: halaman yang disimpan (cabang navigasi)
    // atau berisi widget const tidak ikut membangun ulang sendiri. Bangun ulang semuanya,
    // state tetap terjaga.
    ref.listen(settingsProvider.select((s) => s.value?.colorScheme), (
      prev,
      next,
    ) {
      if (prev != null && prev != next) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => WidgetsBinding.instance.reassembleApplication(),
        );
      }
    });
    final theme = posTheme(
      scheme: scheme,
      brand: brand == null ? null : Color(brand),
    );
    if (!ready) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme,
        // DB gagal dibuka (mis. migrasi): tampilkan sebabnya, jangan splash tanpa akhir.
        home: SplashScreen(
          status: settingsError == null
              ? _steps[_step]
              : 'Gagal membuka data: $settingsError',
        ),
      );
    }
    return MaterialApp.router(
      title: 'Bayarin',
      debugShowCheckedModeBanner: false,
      theme: theme,
      scaffoldMessengerKey: messengerKey,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
