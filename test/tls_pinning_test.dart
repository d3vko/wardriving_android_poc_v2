import 'package:flutter_test/flutter_test.dart';
import 'package:wardriving_rf_village_mx/core/security/tls_pinning.dart';

void main() {
  test('pinnea solo hosts de rf-village-mx.com', () {
    expect(TlsPinning.isPinnedHost('wardriving-ctf.rf-village-mx.com'), isTrue);
    expect(TlsPinning.isPinnedHost('errors-handler.rf-village-mx.com'), isTrue);
    expect(TlsPinning.isPinnedHost('tiles.openfreemap.org'), isFalse);
  });

  test('rechaza DER vacío en host pinneado', () {
    expect(
      TlsPinning.allows(host: 'wardriving-ctf.rf-village-mx.com', der: const []),
      isFalse,
    );
  });

  test('deja pasar hosts no pinneados (mapa, etc.)', () {
    expect(
      TlsPinning.allows(host: 'demotiles.maplibre.org', der: const [1, 2, 3]),
      isTrue,
    );
  });

  test('rechaza un DER distinto al pin de hoja', () {
    expect(
      TlsPinning.allows(
        host: 'wardriving-ctf.rf-village-mx.com',
        der: List<int>.filled(32, 7),
      ),
      isFalse,
    );
  });

  test('acepta la hoja rotada 2026-12-17 y conserva la previa', () {
    expect(
      TlsPinning.leafDerSha256Hex.contains(
        '064b500c486377f19053ab52a5f9e25a96e74b4897bee40d94253932dc8b6f7b',
      ),
      isTrue,
    );
    expect(
      TlsPinning.leafDerSha256Hex.contains(
        'afc0a8a8650f50a6e81a7f7243a18973aab1c35d39cbbf5837bc52ad82e40f93',
      ),
      isTrue,
    );
    expect(TlsPinning.spkiSha256Base64, contains('s/tdAOmUzd8syaTuqfgGvFcn6DzA5Cmb+Vby1ST+U3Y='));
    expect(TlsPinning.spkiSha256Base64.length, 5);
  });
}
