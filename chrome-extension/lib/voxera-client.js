/**
 * VOXERA Shared API Client & Storage Helpers
 * Works in MV3 Service Worker (importScripts) and Extension Pages (<script>).
 */
(function (globalScope) {
  "use strict";

  const DEFAULT_SETTINGS = {
    apiBaseUrl: "http://127.0.0.1:8000",
    sourceLang: "auto",
    targetLang: "kn",
    targetDialect: "",
    showFloatingButton: true,
  };

  const FALLBACK_LANGUAGES = [
    { code: "en", name: "English", native_name: "English" },
    { code: "hi", name: "Hindi", native_name: "हिन्दी" },
    { code: "kn", name: "Kannada", native_name: "ಕನ್ನಡ" },
    { code: "ta", name: "Tamil", native_name: "தமிழ்" },
    { code: "te", name: "Telugu", native_name: "తెలుగు" },
    { code: "ml", name: "Malayalam", native_name: "മലയാളം" },
    { code: "mr", name: "Marathi", native_name: "मराठी" },
    { code: "bn", name: "Bengali", native_name: "বাংলা" },
    { code: "gu", name: "Gujarati", native_name: "ગુજરાતી" },
    { code: "pa", name: "Punjabi", native_name: "ਪੰਜਾਬੀ" },
    { code: "or", name: "Odia", native_name: "ଓଡ଼ିଆ" },
    { code: "as", name: "Assamese", native_name: "অসমীয়া" },
    { code: "ur", name: "Urdu", native_name: "اردو" },
    { code: "ne", name: "Nepali", native_name: "नेपाली" },
    { code: "sa", name: "Sanskrit", native_name: "संस्कृतम्" },
    { code: "kok", name: "Konkani", native_name: "कोंकणी" },
    { code: "mai", name: "Maithili", native_name: "मैथिली" },
    { code: "doi", name: "Dogri", native_name: "डोगरी" },
    { code: "ks", name: "Kashmiri", native_name: "कॉशुर" },
    { code: "sd", name: "Sindhi", native_name: "سنڌي" },
    { code: "mni", name: "Manipuri", native_name: "মৈতৈলোন্" },
    { code: "brx", name: "Bodo", native_name: "बड़ो" },
    { code: "sat", name: "Santali", native_name: "ᱥᱟᱱᱛᱟᱲᱤ" },
  ];

  const DIALECT_PRESETS = {
    kn: [
      "",
      "North Karnataka (Hubli / Dharwad / Belagavi)",
      "Kundapura Kannada",
      "Mysuru / Bengaluru Standard",
    ],
    hi: ["", "Bhojpuri", "Awadhi", "Haryanvi", "Bundeli"],
    ta: ["", "Madurai Tamil", "Kongu Tamil", "Chennai Tamil"],
    te: ["", "Telangana Telugu", "Coastal Andhra"],
    mr: ["", "Varhadi", "Malvani"],
  };

  function normalizeBaseUrl(url) {
    return (url || DEFAULT_SETTINGS.apiBaseUrl).trim().replace(/\/+$/, "");
  }

  function storageArea(preferSync = true) {
    if (typeof chrome !== "undefined" && chrome.storage) {
      return preferSync && chrome.storage.sync ? chrome.storage.sync : chrome.storage.local;
    }
    return null;
  }

  async function getSettings() {
    const area = storageArea(true);
    if (!area) return { ...DEFAULT_SETTINGS };
    return new Promise((resolve) => {
      area.get(DEFAULT_SETTINGS, (items) => {
        resolve({ ...DEFAULT_SETTINGS, ...(items || {}) });
      });
    });
  }

  async function saveSettings(partial) {
    const area = storageArea(true);
    if (!area) return { ...DEFAULT_SETTINGS, ...partial };
    const current = await getSettings();
    const updated = { ...current, ...partial };
    if (updated.apiBaseUrl) {
      updated.apiBaseUrl = normalizeBaseUrl(updated.apiBaseUrl);
    }
    return new Promise((resolve) => {
      area.set(updated, () => resolve(updated));
    });
  }

  async function getHistory() {
    const area = storageArea(false);
    if (!area) return [];
    return new Promise((resolve) => {
      area.get({ voxeraHistory: [] }, (items) => {
        resolve(Array.isArray(items.voxeraHistory) ? items.voxeraHistory : []);
      });
    });
  }

  async function addHistoryItem(entry) {
    const area = storageArea(false);
    if (!area) return [];
    const list = await getHistory();
    const next = [
      { ...entry, timestamp: new Date().toISOString() },
      ...list.filter(
        (x) =>
          !(
            x.original_text === entry.original_text &&
            x.target_language === entry.target_language
          )
      ),
    ].slice(0, 30);
    return new Promise((resolve) => {
      area.set({ voxeraHistory: next }, () => resolve(next));
    });
  }

  async function clearHistory() {
    const area = storageArea(false);
    if (!area) return;
    return new Promise((resolve) => {
      area.set({ voxeraHistory: [] }, resolve);
    });
  }

  async function fetchJson(url, options = {}, timeoutMs = 8000) {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), timeoutMs);
    try {
      const res = await fetch(url, {
        ...options,
        signal: controller.signal,
        headers: {
          "Content-Type": "application/json",
          ...(options.headers || {}),
        },
      });
      if (!res.ok) {
        const text = await res.text().catch(() => "");
        throw new Error(`HTTP ${res.status}: ${text || res.statusText}`);
      }
      return await res.json();
    } finally {
      clearTimeout(timer);
    }
  }

  async function checkHealth(baseUrl) {
    const root = normalizeBaseUrl(baseUrl);
    return fetchJson(`${root}/health`, { method: "GET" }, 4000);
  }

  async function fetchLanguages(baseUrl) {
    const root = normalizeBaseUrl(baseUrl);
    try {
      const data = await fetchJson(`${root}/api/v1/dialects/languages`, { method: "GET" }, 4000);
      if (Array.isArray(data) && data.length > 0) return data;
      if (data && typeof data === "object") {
        return Object.entries(data).map(([code, val]) => ({
          code,
          name: typeof val === "string" ? val : val.name || code,
          native_name: typeof val === "object" ? val.native_name || val.name || code : val,
        }));
      }
    } catch (_) {
      // Fall back to built-in 22 Scheduled Languages list
    }
    return FALLBACK_LANGUAGES;
  }

  async function translateText(baseUrl, payload) {
    const root = normalizeBaseUrl(baseUrl);
    const body = {
      text: payload.text,
      source_language: payload.source_language || "auto",
      target_language: payload.target_language || "kn",
      target_dialect: payload.target_dialect || null,
    };
    return fetchJson(
      `${root}/api/v1/translate`,
      {
        method: "POST",
        body: JSON.stringify(body),
      },
      15000
    );
  }

  async function submitFeedback(baseUrl, payload) {
    const root = normalizeBaseUrl(baseUrl);
    return fetchJson(
      `${root}/api/v1/translate/feedback`,
      {
        method: "POST",
        body: JSON.stringify(payload),
      },
      5000
    );
  }

  async function fetchPhrasebook(baseUrl, langCode) {
    const root = normalizeBaseUrl(baseUrl);
    const cacheKey = `voxeraPhrasebook_${langCode}`;
    const area = storageArea(false);
    try {
      const data = await fetchJson(
        `${root}/api/v1/translate/phrasebook/${encodeURIComponent(langCode)}`,
        { method: "GET" },
        5000
      );
      if (area) {
        area.set({ [cacheKey]: data });
      }
      return data;
    } catch (err) {
      if (area) {
        const cached = await new Promise((resolve) => {
          area.get(cacheKey, (items) => resolve(items[cacheKey] || null));
        });
        if (cached) return { ...cached, _cached: true };
      }
      throw err;
    }
  }

  async function fetchISLPhrases(baseUrl, query) {
    const root = normalizeBaseUrl(baseUrl);
    const qs = query ? `?q=${encodeURIComponent(query)}` : "";
    return fetchJson(`${root}/api/v1/sign-language/phrases${qs}`, { method: "GET" }, 5000);
  }

  function getSpeakUrl(baseUrl, text, lang) {
    const root = normalizeBaseUrl(baseUrl);
    return `${root}/api/v1/tts/speak?text=${encodeURIComponent(text)}&lang=${encodeURIComponent(lang || "en")}`;
  }

  globalScope.VoxeraClient = {
    DEFAULT_SETTINGS,
    FALLBACK_LANGUAGES,
    DIALECT_PRESETS,
    normalizeBaseUrl,
    getSettings,
    saveSettings,
    getHistory,
    addHistoryItem,
    clearHistory,
    checkHealth,
    fetchLanguages,
    translateText,
    submitFeedback,
    fetchPhrasebook,
    fetchISLPhrases,
    getSpeakUrl,
  };
})(typeof self !== "undefined" ? self : window);
