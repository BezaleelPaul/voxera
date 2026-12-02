import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/core/constants/app_constants.dart';

void main() {
  group('AppConstants.resolveApiBaseUrlFrom', () {
    test('query override wins over every baked value', () {
      expect(
        AppConstants.resolveApiBaseUrlFrom(
          baseUri: Uri.parse('https://bezaleelpaul.github.io/voxera/'),
          queryApi: 'https://staging.example.com/',
          definedApiUrl: 'https://prod.example.com',
        ),
        'https://staging.example.com',
      );
    });

    test('a non-empty build define is used as-is', () {
      expect(
        AppConstants.resolveApiBaseUrlFrom(
          baseUri: Uri.parse('https://bezaleelpaul.github.io/voxera/'),
          definedApiUrl: 'https://voxera-backend-s58s.onrender.com/',
        ),
        'https://voxera-backend-s58s.onrender.com',
      );
    });

    test('an explicitly empty define keeps the API same-origin', () {
      expect(
        AppConstants.resolveApiBaseUrlFrom(
          baseUri: Uri.parse('https://voxera-backend-s58s.onrender.com/'),
          definedApiUrl: '',
        ),
        'https://voxera-backend-s58s.onrender.com',
      );
    });

    test('GitHub Pages without a define points at the public backend', () {
      expect(
        AppConstants.resolveApiBaseUrlFrom(
          baseUri: Uri.parse('https://bezaleelpaul.github.io/voxera/'),
        ),
        AppConstants.productionApiUrl,
      );
    });

    test('a backend-hosted web build without a define uses its own origin', () {
      expect(
        AppConstants.resolveApiBaseUrlFrom(
          baseUri: Uri.parse('https://voxera.example.com/app/'),
        ),
        'https://voxera.example.com',
      );
    });

    test('local development without a define keeps the loopback backend', () {
      expect(
        AppConstants.resolveApiBaseUrlFrom(
          baseUri: Uri.parse('http://localhost:5000/'),
        ),
        AppConstants.apiBaseUrl,
      );
    });
  });

  group('AppConstants.resolveWsBaseUrlFrom', () {
    test('derives wss from an HTTPS API', () {
      expect(
        AppConstants.resolveWsBaseUrlFrom(
          apiBaseUrl: 'https://voxera-backend-s58s.onrender.com',
        ),
        'wss://voxera-backend-s58s.onrender.com',
      );
    });

    test('derives ws from an HTTP API', () {
      expect(
        AppConstants.resolveWsBaseUrlFrom(apiBaseUrl: 'http://127.0.0.1:8000'),
        'ws://127.0.0.1:8000',
      );
    });

    test('query and build overrides still win', () {
      expect(
        AppConstants.resolveWsBaseUrlFrom(
          apiBaseUrl: 'https://voxera-backend-s58s.onrender.com',
          queryWs: 'wss://staging.example.com/',
          definedWsUrl: 'wss://prod.example.com',
        ),
        'wss://staging.example.com',
      );
      expect(
        AppConstants.resolveWsBaseUrlFrom(
          apiBaseUrl: 'https://voxera-backend-s58s.onrender.com',
          definedWsUrl: 'wss://prod.example.com',
        ),
        'wss://prod.example.com',
      );
    });
  });
}
