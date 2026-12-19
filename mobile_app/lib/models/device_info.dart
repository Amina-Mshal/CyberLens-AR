/// The device identity the user confirms. Serial numbers are intentionally NOT modelled.
class DeviceInfo {
  final String manufacturer;
  final String model;
  final String? hardwareVersion;
  final String? firmwareVersion;

  const DeviceInfo({
    required this.manufacturer,
    required this.model,
    this.hardwareVersion,
    this.firmwareVersion,
  });

  String get displayName => '$manufacturer $model';

  Map<String, dynamic> toJson() => {
        'manufacturer': manufacturer,
        'model': model,
        'hardware_version': hardwareVersion,
        'firmware_version': firmwareVersion,
      };

  factory DeviceInfo.fromJson(Map<String, dynamic> j) => DeviceInfo(
        manufacturer: j['manufacturer'] ?? '',
        model: j['model'] ?? '',
        hardwareVersion: j['hardware_version'],
        firmwareVersion: j['firmware_version'],
      );
}
