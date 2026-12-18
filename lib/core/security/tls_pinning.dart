import 'package:crypto/crypto.dart';

/// Pinning TLS para hosts de RF Village MX.
///
/// Flutter/Dart no confía CAs de usuario (Burp típico ya falla). Además:
/// - `findProxy = DIRECT` evita el proxy del sistema.
/// - `badCertificateCallback` siempre false.
/// - Para `*.rf-village-mx.com` se exige el hash del certificado hoja.
///
/// Pins de cadena homologados con v1 (`network_security_config.xml` + TlsPins).
/// Hoja rotada 2026-12-17 (Let's Encrypt YE2). Se conservan hoja previa y YE1
/// por solape; YE2 e ISRG Root X2 cubren la rotación de intermedia.
class TlsPinning {
  TlsPinning._();

  static const pinnedDomainSuffix = 'rf-village-mx.com';

  /// SHA-256 hex del DER de hojas conocidas (`CN=rf-village-mx.com`).
  static const leafDerSha256Hex = {
    // 2026-12-17
    '064b500c486377f19053ab52a5f9e25a96e74b4897bee40d94253932dc8b6f7b',
    // 2026-10-31 (solape hasta caducar)
    'afc0a8a8650f50a6e81a7f7243a18973aab1c35d39cbbf5837bc52ad82e40f93',
  };

  /// SPKI SHA-256 base64 (Android `pin-set` y documentación).
  static const spkiSha256Base64 = [
    // hoja 2026-12-17
    'qedxLGeNKjCxSDK6oj4VmvU8BNM6qtV2Ben4UxjoBQE=',
    // hoja 2026-10-31
    'VUwGnQVqxR8x/NGJqYOufLnpjwBR3B6RCI2AsBduMXQ=',
    // Let's Encrypt YE2 (emisor actual)
    's/tdAOmUzd8syaTuqfgGvFcn6DzA5Cmb+Vby1ST+U3Y=',
    // Let's Encrypt YE1 (emisor previo)
    'brzvtCELCIZUo4sD/qPX0ccRtPsd3DY6RfmxpOU9oB4=',
    // ISRG Root X2
    'diGVwiVYbubAI3RW4hB9xU8e/CH2GnkuvVFZE8zmgzI=',
  ];

  static bool isPinnedHost(String host) {
    final h = host.toLowerCase().trim();
    return h == pinnedDomainSuffix || h.endsWith('.$pinnedDomainSuffix');
  }

  /// Extra check after system TLS. Hosts fuera de RF Village no se pinnean
  /// (Dio no habla con MapLibre; esos van por el stack nativo).
  static bool allows({required String host, required List<int> der}) {
    if (!isPinnedHost(host)) return true;
    if (der.isEmpty) return false;
    final digest = sha256.convert(der).toString();
    return leafDerSha256Hex.contains(digest);
  }
}
