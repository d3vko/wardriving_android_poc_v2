import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:wardriving_rf_village_mx/core/observability/crash_reporting.dart';

void main() {
  test('redacta password y JWT, no el resto', () {
    final cleaned = redactSensitiveMap({
      'username': 'operator',
      'password': 'secret',
      'Authorization': 'Bearer abc.def',
      'nested': {'access': 'jwt-value', 'ok': true},
    });

    expect(cleaned['username'], 'operator');
    expect(cleaned['password'], '[redacted]');
    expect(cleaned['Authorization'], '[redacted]');
    expect((cleaned['nested'] as Map)['access'], '[redacted]');
    expect((cleaned['nested'] as Map)['ok'], true);
  });

  test('redacta coordenadas GPS sintéticas', () {
    final cleaned = redactSensitiveMap({
      'ssid': 'lab-ap',
      'latitude': 1.2345678,
      'longitude': -9.8765432,
      'accuracyMeters': 12.0,
    });

    expect(cleaned['ssid'], 'lab-ap');
    expect(cleaned['latitude'], '[redacted]');
    expect(cleaned['longitude'], '[redacted]');
    expect(cleaned['accuracyMeters'], '[redacted]');
  });

  test('scrubSentryEvent quita user y headers de auth', () {
    final event = SentryEvent(
      user: SentryUser(id: 'u1', email: 'ops@example.com'),
      request: SentryRequest(
        url: 'https://example.com/auth/login/',
        headers: {'Authorization': 'Bearer abc'},
        data: {'password': 'secret', 'username': 'operator'},
      ),
      breadcrumbs: [
        Breadcrumb(
          message: 'login',
          data: {'lat': 1.2345678, 'path': '/live'},
        ),
      ],
    );

    final scrubbed = scrubSentryEvent(event, Hint());
    expect(scrubbed, isNotNull);
    expect(scrubbed!.user, isNull);
    expect(scrubbed.request!.headers['Authorization'], '[redacted]');
    expect((scrubbed.request!.data as Map)['password'], '[redacted]');
    expect((scrubbed.request!.data as Map)['username'], 'operator');
    expect(scrubbed.breadcrumbs?.single.data?['lat'], '[redacted]');
    expect(scrubbed.breadcrumbs?.single.data?['path'], '/live');
  });

  group('shouldCaptureHttpError', () {
    test('no captura 401/403 en cualquier ruta', () {
      expect(CrashReporting.shouldCaptureHttpError('/wardriving/api/v1/files-uploaded/', 401), isFalse);
      expect(CrashReporting.shouldCaptureHttpError('/wardriving/api/v1/files-uploaded/', 403), isFalse);
    });

    test('no captura 4xx en rutas de auth (flujo de producto)', () {
      expect(CrashReporting.shouldCaptureHttpError('/wardriving/api/v1/auth/login/', 400), isFalse);
      expect(CrashReporting.shouldCaptureHttpError('/wardriving/api/v1/auth/login/', 422), isFalse);
      expect(CrashReporting.shouldCaptureHttpError('/wardriving/api/v1/auth/register/', 400), isFalse);
      expect(CrashReporting.shouldCaptureHttpError('/wardriving/api/v1/auth/password/reset/', 400), isFalse);
    });

    test('sí captura 4xx fuera de auth y 5xx siempre', () {
      expect(CrashReporting.shouldCaptureHttpError('/wardriving/api/v1/files-uploaded/', 400), isTrue);
      expect(CrashReporting.shouldCaptureHttpError('/wardriving/api/v1/auth/login/', 500), isTrue);
      expect(CrashReporting.shouldCaptureHttpError('/wardriving/api/v1/auth/login/', null), isTrue);
    });
  });

  group('isOperationalNetworkError', () {
    DioException dio(DioExceptionType type) {
      return DioException(
        requestOptions: RequestOptions(path: '/files-uploaded/'),
        type: type,
      );
    }

    test('timeouts, DNS y pin TLS no son crash', () {
      expect(CrashReporting.isOperationalNetworkError(dio(DioExceptionType.connectionTimeout)), isTrue);
      expect(CrashReporting.isOperationalNetworkError(dio(DioExceptionType.receiveTimeout)), isTrue);
      expect(CrashReporting.isOperationalNetworkError(dio(DioExceptionType.connectionError)), isTrue);
      expect(CrashReporting.isOperationalNetworkError(dio(DioExceptionType.badCertificate)), isTrue);
    });

    test('HTTP 4xx/5xx de upload sí se reportan', () {
      expect(CrashReporting.isOperationalNetworkError(dio(DioExceptionType.badResponse)), isFalse);
    });
  });
}
