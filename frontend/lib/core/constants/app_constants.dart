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

  static const String apiBaseUrl = String.fromEnvironment(
    'VOXERA_API_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );
  static const String wsBaseUrl = String.fromEnvironment(
    'VOXERA_WS_URL',
    defaultValue: 'ws://127.0.0.1:8000',
  );

  /// Resolves the live backend base URL.
  ///
  /// A deployed web build can be re-pointed at any backend without a rebuild
  /// by adding `?api=https://host` to the page URL. When `VOXERA_API_URL` was
  /// baked in empty (single-project Vercel deploy), the current origin is used
  /// so the frontend and FastAPI backend share one domain.
  static String resolveApiBaseUrl() {
    try {
      final override = Uri.base.queryParameters['api'];
      if (override != null && override.trim().isNotEmpty) {
        return override.trim();
      }
    } catch (_) {
      // Uri.base is not meaningful on all platforms; fall through.
    }
    if (apiBaseUrl.isEmpty) {
      try {
        if (Uri.base.hasScheme && Uri.base.host.isNotEmpty) {
          return Uri.base.origin;
        }
      } catch (_) {}
    }
    return apiBaseUrl;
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
