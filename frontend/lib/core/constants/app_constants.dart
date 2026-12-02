import 'package:flutter/foundation.dart';

class IndianLanguage {
  final String code;
  final String nameEnglish;
  final String nameNative;
  final String region;
  final List<String> dialects;

  const IndianLanguage({
    required this.code,
    required this.nameEnglish,
    required this.nameNative,
    required this.region,
    required this.dialects,
  });
}

class AppConstants {
  static const String appName = 'VOXERA';
  static const String tagline = 'Every voice. Every language. Every way of communicating.';

  /// Public Render deployment used by the static GitHub Pages build when the
  /// repository is built without an explicit `VOXERA_API_URL`.
  static const String productionApiUrl =
      'https://voxera-backend-s58s.onrender.com';

  static const String apiBaseUrl = String.fromEnvironment(
    'VOXERA_API_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );
  static const String wsBaseUrl = String.fromEnvironment(
    'VOXERA_WS_URL',
    defaultValue: 'ws://127.0.0.1:8000',
  );

  // `bool.hasEnvironment` tells us whether the value was baked in at all, so
  // an intentional empty define (same-origin Docker/Render build) can be told
  // apart from a build that simply never supplied the define.
  static const bool _apiUrlDefined = bool.hasEnvironment('VOXERA_API_URL');
  static const bool _wsUrlDefined = bool.hasEnvironment('VOXERA_WS_URL');

  /// Resolves the live backend base URL.
  ///
  /// Resolution order:
  /// 1. `?api=https://host` query override, so any deployed build can be
  ///    re-pointed without a rebuild.
  /// 2. `VOXERA_API_URL`, when baked in at build time.
  /// 3. Hosting detection: GitHub Pages uses the public Render deployment,
  ///    other web hosts use their own origin (Docker/Render serve the Flutter
  ///    client and FastAPI from the same domain), and local development uses
  ///    the loopback default.
  ///
  /// An explicitly empty `VOXERA_API_URL` means "same origin" and is used by
  /// the Docker/Render image.
  static String resolveApiBaseUrl() {
    return resolveApiBaseUrlFrom(
      baseUri: _currentBaseUri(),
      queryApi: _queryParameter('api'),
      definedApiUrl: _apiUrlDefined ? apiBaseUrl : null,
    );
  }

  /// Pure, testable form of [resolveApiBaseUrl].
  @visibleForTesting
  static String resolveApiBaseUrlFrom({
    Uri? baseUri,
    String? queryApi,
    String? definedApiUrl,
  }) {
    final override = queryApi?.trim();
    if (override != null && override.isNotEmpty) {
      return _stripTrailingSlash(override);
    }

    final defined = definedApiUrl?.trim();
    if (defined != null) {
      if (defined.isNotEmpty) return _stripTrailingSlash(defined);
      // Explicitly empty define: keep the API on the page's own origin.
      return _webOrigin(baseUri) ?? '';
    }

    // No compile-time define. Detect the host so a plain `flutter build web`
    // still reaches the right backend on GitHub Pages and other web hosts.
    if (baseUri != null) {
      final host = baseUri.host.toLowerCase();
      if (host == 'github.io' || host.endsWith('.github.io')) {
        return productionApiUrl;
      }
      final origin = _webOrigin(baseUri);
      if (origin != null && !_isLoopbackHost(host)) {
        return origin;
      }
    }
    return apiBaseUrl;
  }

  /// Resolves the WebSocket base URL from the same place as the REST API.
  ///
  /// Deriving `ws`/`wss` from [resolveApiBaseUrl] keeps live rooms working when
  /// the API is overridden with `?api=` or when the app is served cross-origin
  /// from GitHub Pages. `?ws=wss://host` and `VOXERA_WS_URL` still override.
  static String resolveWsBaseUrl() {
    return resolveWsBaseUrlFrom(
      apiBaseUrl: resolveApiBaseUrl(),
      queryWs: _queryParameter('ws'),
      definedWsUrl: _wsUrlDefined ? wsBaseUrl : null,
    );
  }

  /// Pure, testable form of [resolveWsBaseUrl].
  @visibleForTesting
  static String resolveWsBaseUrlFrom({
    required String apiBaseUrl,
    String? queryWs,
    String? definedWsUrl,
  }) {
    final override = queryWs?.trim();
    if (override != null && override.isNotEmpty) {
      return _stripTrailingSlash(override);
    }
    final defined = definedWsUrl?.trim();
    if (defined != null && defined.isNotEmpty) {
      return _stripTrailingSlash(defined);
    }

    final api = _stripTrailingSlash(apiBaseUrl.trim());
    final uri = Uri.tryParse(api);
    if (uri != null &&
        uri.hasScheme &&
        uri.host.isNotEmpty &&
        uri.scheme != 'file') {
      final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
      final wsUri = uri.replace(
        scheme: scheme,
        path: '',
        query: null,
        fragment: null,
      );
      return _stripTrailingSlash(wsUri.toString());
    }
    return wsBaseUrl;
  }

  static Uri? _currentBaseUri() {
    try {
      final base = Uri.base;
      if (base.hasScheme && base.host.isNotEmpty) return base;
    } catch (_) {
      // Uri.base is not meaningful on every platform.
    }
    return null;
  }

  static String? _queryParameter(String name) {
    try {
      return Uri.base.queryParameters[name]?.trim();
    } catch (_) {
      return null;
    }
  }

  static String? _webOrigin(Uri? baseUri) {
    if (baseUri == null) return null;
    if (!baseUri.hasScheme || baseUri.host.isEmpty) return null;
    if (baseUri.scheme != 'http' && baseUri.scheme != 'https') return null;
    return _stripTrailingSlash(baseUri.origin);
  }

  static bool _isLoopbackHost(String host) {
    return host == 'localhost' ||
        host == '127.0.0.1' ||
        host == '0.0.0.0' ||
        host == '::1' ||
        host == '[::1]';
  }

  static String _stripTrailingSlash(String value) {
    var result = value.trim();
    while (result.length > 1 && result.endsWith('/')) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }

  static List<IndianLanguage> get indianLanguages {
    return allIndianLanguages.entries.map((e) {
      final data = e.value;
      return IndianLanguage(
        code: e.key,
        nameEnglish: data['name'] as String,
        nameNative: data['native'] as String,
        region: data['region'] as String,
        dialects: List<String>.from(data['dialects'] as List),
      );
    }).toList();
  }

  static Map<String, String> get supportedLanguages {
    return {
      for (final e in allIndianLanguages.entries)
        e.key: '${e.value['name']} (${e.value['native']})'
    };
  }

  // All 22 Official Scheduled Languages of India
  static const Map<String, Map<String, dynamic>> allIndianLanguages = {
    'kn': {
      'name': 'Kannada',
      'native': 'ಕನ್ನಡ',
      'region': 'Karnataka',
      'dialects': [
        'Standard Bangalore / Mysore',
        'North Karnataka (Hubli / Dharwad / Belagavi)',
        'Coastal / Kundapura Kannada',
        'Havyaka Kannada',
        'Mangalore / Karavali'
      ],
    },
    'hi': {
      'name': 'Hindi',
      'native': 'हिन्दी',
      'region': 'Northern / Central India',
      'dialects': [
        'Standard Khari Boli',
        'Bhojpuri',
        'Awadhi',
        'Haryanvi',
        'Braj Bhasha',
        'Marwari / Rajasthani',
        'Chhattisgarhi'
      ],
    },
    'ta': {
      'name': 'Tamil',
      'native': 'தமிழ்',
      'region': 'Tamil Nadu & Puducherry',
      'dialects': [
        'Central / Thanjavur Standard',
        'Madurai Tamil',
        'Kongu Tamil (Coimbatore / Erode)',
        'Madras Bashai (Chennai)',
        'Tirunelveli / Nellai'
      ],
    },
    'te': {
      'name': 'Telugu',
      'native': 'తెలుగు',
      'region': 'Andhra Pradesh & Telangana',
      'dialects': [
        'Telangana / Hyderabadi',
        'Coastal Andhra (Krishna / Guntur)',
        'Rayalaseema',
        'Uttarandhra'
      ],
    },
    'ml': {
      'name': 'Malayalam',
      'native': 'മലയാളം',
      'region': 'Kerala & Lakshadweep',
      'dialects': [
        'Central / Kochi Standard',
        'Malabar / Kozhikode',
        'Travancore (Thiruvananthapuram)',
        'Valluvanad'
      ],
    },
    'mr': {
      'name': 'Marathi',
      'native': 'मराठी',
      'region': 'Maharashtra & Goa',
      'dialects': [
        'Puneri Standard',
        'Varhadi (Vidarbha)',
        'Malvani / Konkani-Marathi',
        'Ahirani (Khandesh)'
      ],
    },
    'bn': {
      'name': 'Bengali',
      'native': 'বাংলা',
      'region': 'West Bengal & Tripura',
      'dialects': [
        'Rarh / Kolkata Standard',
        'Varendra',
        'Manbhum',
        'Rajbanshi'
      ],
    },
    'gu': {
      'name': 'Gujarati',
      'native': 'ગુજરાતી',
      'region': 'Gujarat',
      'dialects': [
        'Amdavadi / Standard',
        'Kathiyawadi (Saurashtra)',
        'Surati',
        'Charotari'
      ],
    },
    'pa': {
      'name': 'Punjabi',
      'native': 'ਪੰਜਾਬੀ',
      'region': 'Punjab',
      'dialects': [
        'Majhi (Standard Amritsar)',
        'Doabi',
        'Malwai',
        'Powadhi'
      ],
    },
    'or': {
      'name': 'Odia',
      'native': 'ଓଡ଼ିଆ',
      'region': 'Odisha',
      'dialects': [
        'Mughalbandi / Coastal Cuttack',
        'Sambalpuri / Western',
        'Desiya (Koraput)',
        'Baleswari'
      ],
    },
    'as': {
      'name': 'Assamese',
      'native': 'অসমীয়া',
      'region': 'Assam',
      'dialects': [
        'Eastern Assamese (Standard)',
        'Kamrupi',
        'Goalpariya'
      ],
    },
    'ur': {
      'name': 'Urdu',
      'native': 'اردو',
      'region': 'Pan-India',
      'dialects': [
        'Standard Hindustani',
        'Dakhini (Deccan / Hyderabadi)'
      ],
    },
    'sa': {
      'name': 'Sanskrit',
      'native': 'संस्कृतम्',
      'region': 'Pan-India Classical',
      'dialects': ['Classical Paninian'],
    },
    'kok': {
      'name': 'Konkani',
      'native': 'कोंकणी',
      'region': 'Goa & Coastal Karnataka',
      'dialects': ['Goan Konkani', 'Mangalorean Konkani', 'Karwari'],
    },
    'mai': {
      'name': 'Maithili',
      'native': 'मैथिली',
      'region': 'Bihar & Mithila',
      'dialects': ['Standard Madhubani', 'Angika'],
    },
    'doi': {
      'name': 'Dogri',
      'native': 'डोगरी',
      'region': 'Jammu & Kashmir',
      'dialects': ['Standard Jammu Dogri'],
    },
    'ks': {
      'name': 'Kashmiri',
      'native': 'कॉशुर',
      'region': 'Kashmir Valley',
      'dialects': ['Maraz', 'Kamraz'],
    },
    'sd': {
      'name': 'Sindhi',
      'native': 'سنڌي',
      'region': 'Kutch & Western India',
      'dialects': ['Kutchi-Sindhi', 'Vicholi'],
    },
    'sat': {
      'name': 'Santhali',
      'native': 'ᱥᱟᱱᱛᱟᱲᱤ',
      'region': 'Jharkhand & Odisha',
      'dialects': ['Ol Chiki Standard'],
    },
    'brx': {
      'name': 'Bodo',
      'native': 'बड़ो',
      'region': 'Bodoland / Assam',
      'dialects': ['Western Bodo', 'Eastern Bodo'],
    },
    'mni': {
      'name': 'Manipuri',
      'native': 'ꯃꯤꯇꯩꯂꯣꯟ',
      'region': 'Manipur',
      'dialects': ['Imphal Valley Standard'],
    },
    'ne': {
      'name': 'Nepali',
      'native': 'नेपाली',
      'region': 'Sikkim & Darjeeling',
      'dialects': ['Sikkimese-Nepali', 'Darjeeling-Nepali'],
    },
    'en': {
      'name': 'English (India)',
      'native': 'English',
      'region': 'Pan-India',
      'dialects': ['Indian English Standard', 'Professional / Medical'],
    },
  };

  static const Map<String, String> inputModalities = {
    'speech': 'Voice / Speech (ಧ್ವನಿ / आवाज)',
    'text': 'Text / Keyboard (ಪಠ್ಯ / लिखावट)',
    'aac': 'AAC Symbol Board (ಚಿಹ್ನೆ ಫಲಕ)',
    'switch': 'Switch Scanning (ಸ್ವಿಚ್ ಸ್ಕ್ಯಾನಿಂಗ್)',
    'sign_language': 'Sign Language (ಸಂಜ್ಞಾ ಭಾಷೆ)',
  };

  static const Map<String, String> outputModalities = {
    'speech_and_text': 'Spoken Audio & Text',
    'text_only': 'Text Only',
    'aac_visual': 'Accessible AAC Visual Tiles',
    'sign_video': 'Sign Language Video Demonstration',
  };
}
