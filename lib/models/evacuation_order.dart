import 'package:equatable/equatable.dart';

/// An evacuation order broadcast through Supabase (`evacuation_orders`).
class EvacuationOrder extends Equatable {
  const EvacuationOrder({
    required this.id,
    required this.issuedBy,
    required this.workerId,
    required this.message,
    required this.issuedAt,
    this.latitude,
    this.longitude,
    this.clearedAt,
  });

  final String id;

  /// Supabase Auth user id of the device that issued the order.
  final String issuedBy;

  /// Worker id (device UUID) of the issuer, for display.
  final String workerId;
  final String message;
  final DateTime issuedAt;
  final double? latitude;
  final double? longitude;
  final DateTime? clearedAt;

  bool get isActive => clearedAt == null;
  bool get hasLocation => latitude != null && longitude != null;

  factory EvacuationOrder.fromJson(Map<String, dynamic> json) {
    return EvacuationOrder(
      id: json['id'] as String,
      issuedBy: json['issued_by'] as String,
      workerId: json['worker_id'] as String,
      message: json['message'] as String,
      issuedAt: DateTime.parse(json['issued_at'] as String).toLocal(),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      clearedAt: json['cleared_at'] == null
          ? null
          : DateTime.parse(json['cleared_at'] as String).toLocal(),
    );
  }

  @override
  List<Object?> get props =>
      [id, issuedBy, workerId, message, issuedAt, latitude, longitude, clearedAt];
}
