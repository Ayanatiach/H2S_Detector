import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../models/dosimeter_reading.dart';
import '../../../../providers/evacuation_provider.dart';
import '../../../../providers/readings_provider.dart';
import '../../../../providers/worker_provider.dart';
import '../../../../widgets/evacuation_widgets.dart';
import '../models/worker_marker_data.dart';
import '../providers/facility_map_provider.dart';
import '../providers/hotspot_provider.dart';
import '../widgets/dose_advisory_card.dart';
import '../widgets/hotspot_layer.dart';
import '../widgets/worker_badge_marker.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../l10n/localized_labels.dart';
import '../../profile/profile_provider.dart';

/// The ZONES tab: the worker's real position and latest reading, the team's
/// located readings as exposure hotspots, active evacuation orders, and the
/// evacuation broadcast button.
class FacilityMapScreen extends ConsumerStatefulWidget {
  const FacilityMapScreen({
    super.key,
    this.onNavigateToLogs,
    this.isVisible = true,
  });

  final VoidCallback? onNavigateToLogs;

  /// Whether the tab is on screen. GPS runs only while it is.
  final bool isVisible;

  @override
  ConsumerState<FacilityMapScreen> createState() => _FacilityMapScreenState();
}

enum MapLayerMode { satellite, darkMatter }

class _FacilityMapScreenState extends ConsumerState<FacilityMapScreen> {
  final MapController _mapController = MapController();
  MapLayerMode _layerMode = MapLayerMode.satellite;
  bool _centeredOnFix = false;
  bool _fittedHotspots = false;
  bool _mapReady = false;

  static const LatLng _worldCenter = LatLng(20, 0);

  @override
  void initState() {
    super.initState();
    if (widget.isVisible) _startTracking();
  }

  @override
  void didUpdateWidget(FacilityMapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isVisible != oldWidget.isVisible) {
      widget.isVisible ? _startTracking() : _stopTracking();
    }
  }

  void _startTracking() {
    // After the first frame: providers must not change during build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(facilityMapProvider.notifier).startTracking();
      ref.read(hotspotProvider.notifier).setVisible(true);
    });
  }

  void _stopTracking() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(facilityMapProvider.notifier).stopTracking();
      ref.read(hotspotProvider.notifier).setVisible(false);
    });
  }

  /// With no GPS fix of our own the camera would stay on the whole world,
  /// where the team's hotspots are unreadable specks. Frame them instead,
  /// once. A real fix takes over afterwards (see the facilityMapProvider
  /// listener in build).
  void _fitToHotspots(List<DosimeterReading> hotspots) {
    if (_fittedHotspots || !_mapReady || hotspots.isEmpty) return;
    if (ref.read(facilityMapProvider).position != null) return;
    _fittedHotspots = true;
    final points = [
      for (final r in hotspots) LatLng(r.latitude!, r.longitude!),
    ];
    if (points.length == 1) {
      _mapController.move(points.first, 17);
    } else {
      _mapController.fitCamera(CameraFit.coordinates(
        coordinates: points,
        // Leave room for the reading card above and the controls below.
        padding: const EdgeInsets.fromLTRB(56, 260, 56, 180),
        maxZoom: 17,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final mapState = ref.watch(facilityMapProvider);
    final latest = ref.watch(latestReadingProvider);
    final evac = ref.watch(evacuationProvider);
    final hotspots = ref.watch(hotspotProvider);
    final workerId = ref.watch(workerIdProvider);
    final hasBottomNav = !Navigator.of(context).canPop();
    final bottomInset = hasBottomNav ? 96.0 : 24.0;

    // Centre on the first real fix.
    ref.listen<FacilityMapState>(facilityMapProvider, (prev, next) {
      final pos = next.position;
      if (pos != null && !_centeredOnFix && _mapReady) {
        _centeredOnFix = true;
        _mapController.move(pos, 17);
      }
    });

    ref.listen<HotspotState>(hotspotProvider, (prev, next) {
      _fitToHotspots(next.hotspots);
    });

    final position = mapState.position;
    final orderMarkers = evac.activeOrders.where((o) => o.hasLocation);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: position ?? _worldCenter,
              initialZoom: position == null ? 2 : 17,
              minZoom: 2,
              maxZoom: 19.5,
              onMapReady: () {
                _mapReady = true;
                _fitToHotspots(ref.read(hotspotProvider).hotspots);
                final pos = ref.read(facilityMapProvider).position;
                if (pos != null && !_centeredOnFix) {
                  _centeredOnFix = true;
                  _mapController.move(pos, 17);
                }
              },
            ),
            children: [
              if (_layerMode == MapLayerMode.satellite)
                TileLayer(
                  urlTemplate:
                      'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
                  userAgentPackageName: 'com.aegis.h2s_sentinel',
                  maxZoom: 19.5,
                )
              else
                TileLayer(
                  urlTemplate:
                      'https://{s}.basemaps.cartocdn.com/rastertiles/dark_all/{z}/{x}/{y}@2x.png',
                  subdomains: const ['a', 'b', 'c', 'd'],
                  userAgentPackageName: 'com.aegis.h2s_sentinel',
                  maxZoom: 20,
                ),

              // GPS accuracy circle
              if (position != null && mapState.accuracyMeters != null)
                CircleLayer(
                  circles: [
                    CircleMarker(
                      point: position,
                      radius: mapState.accuracyMeters!,
                      useRadiusInMeter: true,
                      color: AppColors.reticle.withValues(alpha: 0.12),
                      borderColor: AppColors.reticle.withValues(alpha: 0.5),
                      borderStrokeWidth: 1,
                    ),
                  ],
                ),

              // Team exposure hotspots: where located readings were taken
              ...buildHotspotLayers(
                hotspots: hotspots.hotspots,
                myWorkerId: workerId,
                now: DateTime.now(),
                onTap: (r) => showHotspotDetails(context,
                    reading: r,
                    myWorkerId: workerId,
                    workerName: ref.read(workerNamesProvider).nameOf(
                        r.workerId,
                        Localizations.localeOf(context).languageCode)),
              ),

              // Where active evacuation orders were issued
              if (orderMarkers.isNotEmpty)
                MarkerLayer(
                  markers: [
                    for (final o in orderMarkers)
                      Marker(
                        point: LatLng(o.latitude!, o.longitude!),
                        width: 40,
                        height: 40,
                        child: Tooltip(
                          message: context.l10n.mapEvacIssuedHere,
                          child: const Icon(Icons.emergency_rounded,
                              color: AppColors.critical, size: 34),
                        ),
                      ),
                  ],
                ),

              // This worker
              if (position != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: position,
                      width: 96,
                      height: 74,
                      child: WorkerBadgeMarker(
                        data: WorkerMarkerData(
                          badgeId: ref.watch(workerNamesProvider).labelOf(workerId,
                              Localizations.localeOf(context).languageCode),
                          position: position,
                          estimatedPpm: latest?.estimatedPpm,
                          status: latest?.status,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),

          // Latest reading + GPS state
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: DoseAdvisoryCard(
                latestReading: latest,
                gpsLabel: mapState.status == LocationStatus.live &&
                        mapState.accuracyMeters != null
                    ? context.l10n.locAccuracy(
                        mapState.accuracyMeters!.toStringAsFixed(0))
                    : mapState.status.localizedLabel(context.l10n),
                isGpsLive: mapState.status == LocationStatus.live,
                onBack: () {
                  if (widget.onNavigateToLogs != null) {
                    widget.onNavigateToLogs!();
                  } else {
                    Navigator.of(context).pop();
                  }
                },
              ),
            ),
          ),

          // No position and nothing to show: explain why, offer a fix. When
          // there ARE hotspots the same message goes into the legend instead,
          // so it never sits on top of them.
          if (position == null && hotspots.hotspots.isEmpty)
            _LocationNotice(status: mapState.status),

          // Map controls
          Positioned(
            right: 16,
            bottom: bottomInset + 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildMapControl(
                  icon: Icons.my_location_rounded,
                  tooltip: context.l10n.mapRecenter,
                  onTap: position == null
                      ? null
                      : () => _mapController.move(position, 17.2),
                ),
                const SizedBox(height: 10),
                _buildMapControl(
                  icon: Icons.zoom_in_rounded,
                  tooltip: context.l10n.mapZoomIn,
                  onTap: () => _mapController.move(
                      _mapController.camera.center,
                      _mapController.camera.zoom + 1),
                ),
                const SizedBox(height: 6),
                _buildMapControl(
                  icon: Icons.zoom_out_rounded,
                  tooltip: context.l10n.mapZoomOut,
                  onTap: () => _mapController.move(
                      _mapController.camera.center,
                      _mapController.camera.zoom - 1),
                ),
                const SizedBox(height: 10),
                _buildMapControl(
                  icon: _layerMode == MapLayerMode.satellite
                      ? Icons.satellite_alt_rounded
                      : Icons.map_rounded,
                  tooltip: _layerMode == MapLayerMode.satellite
                      ? context.l10n.mapToDark
                      : context.l10n.mapToSatellite,
                  isActive: _layerMode == MapLayerMode.satellite,
                  onTap: () => setState(() {
                    _layerMode = _layerMode == MapLayerMode.satellite
                        ? MapLayerMode.darkMatter
                        : MapLayerMode.satellite;
                  }),
                ),
              ],
            ),
          ),

          // Hotspot summary and colour key, above the EVACUATE button
          Positioned(
            left: 16,
            right: 88,
            bottom: bottomInset + 24 + 64,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: HotspotLegend(
                state: hotspots,
                footer: position == null && hotspots.hotspots.isNotEmpty
                    ? _CompactLocationNotice(status: mapState.status)
                    : null,
              ),
            ),
          ),

          // Evacuation broadcast
          Positioned(
            left: 16,
            bottom: bottomInset + 24,
            child: FloatingActionButton.extended(
              heroTag: 'evacuate',
              backgroundColor: AppColors.critical,
              foregroundColor: Colors.white,
              onPressed: evac.isBroadcasting
                  ? null
                  : () => confirmAndBroadcastEvacuation(context, ref),
              icon: evac.isBroadcasting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : const Icon(Icons.campaign_rounded),
              label: Text(
                context.l10n.mapEvacuateButton,
                style: GoogleFonts.jetBrainsMono(
                    fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
            ),
          ),

          // Tile attribution required by Esri / CARTO / OpenStreetMap
          // (OPEN-11). Sits above the bottom navigation bar.
          Positioned(
            left: 16,
            right: 16,
            bottom: bottomInset,
            child: IgnorePointer(
              child: Text(
                _layerMode == MapLayerMode.satellite
                    ? 'Imagery © Esri, Maxar, Earthstar Geographics'
                    : '© OpenStreetMap contributors © CARTO',
                textAlign: TextAlign.left,
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 9,
                  shadows: const [Shadow(blurRadius: 3)],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapControl({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onTap,
    bool isActive = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.accent
            : AppColors.surface.withValues(alpha: 0.9),
        shape: BoxShape.circle,
        border: Border.all(color: isActive ? Colors.white : AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        icon: Icon(
          icon,
          color: onTap == null
              ? AppColors.textDisabled
              : (isActive ? Colors.white : AppColors.textPrimary),
          size: 20,
        ),
        tooltip: tooltip,
        onPressed: onTap,
      ),
    );
  }
}

/// What to tell the user about a missing position, and the action (if any)
/// that can fix it.
(String, String?, Future<void> Function()?) _locationNoticeCopy(
    LocationStatus status, WidgetRef ref, AppLocalizations l) {
  return switch (status) {
    LocationStatus.permissionDenied => (
        l.locPermissionOffNotice,
        l.openSettings,
        () async {
          await Geolocator.openAppSettings();
        },
      ),
    LocationStatus.serviceDisabled => (
        l.locServicesOffNotice,
        l.turnOn,
        () async {
          await Geolocator.openLocationSettings();
        },
      ),
    LocationStatus.error => (
        l.locUnavailableNotice,
        l.retry,
        () => ref.read(facilityMapProvider.notifier).startTracking(),
      ),
    _ => (l.locWaitingNotice, null, null),
  };
}

class _LocationNotice extends ConsumerWidget {
  const _LocationNotice({required this.status});

  final LocationStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (text, action, onAction) = _locationNoticeCopy(status, ref, context.l10n);

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 40),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              status == LocationStatus.searching ||
                      status == LocationStatus.idle
                  ? Icons.gps_not_fixed_rounded
                  : Icons.location_off_rounded,
              color: AppColors.warning,
            ),
            const SizedBox(height: 8),
            Text(
              text,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                  color: AppColors.textPrimary, fontSize: 13, height: 1.4),
            ),
            if (action != null) ...[
              const SizedBox(height: 10),
              TextButton(
                onPressed: onAction,
                child: Text(action,
                    style: GoogleFonts.jetBrainsMono(
                        color: AppColors.accent,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The same message as [_LocationNotice], as a compact line for the legend.
class _CompactLocationNotice extends ConsumerWidget {
  const _CompactLocationNotice({required this.status});

  final LocationStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (text, action, onAction) = _locationNoticeCopy(status, ref, context.l10n);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.location_off_rounded,
            size: 14, color: AppColors.warning),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            style: GoogleFonts.inter(
                color: AppColors.textSecondary, fontSize: 10, height: 1.3),
          ),
        ),
        if (action != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 32),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: Text(action,
                style: GoogleFonts.jetBrainsMono(
                    color: AppColors.accent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold)),
          ),
      ],
    );
  }
}
