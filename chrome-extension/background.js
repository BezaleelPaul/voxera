/**
 * VOXERA Manifest V3 Background Service Worker
 * Handles context menus, API proxying for content scripts, and audio blob fetching.
 */
importScripts("lib/voxera-client.js");

const MENU_TRANSLATE_ID = "voxera-translate-selection";
const MENU_SPEAK_ID = "voxera-speak-selection";

function setupContextMenus() {
  chrome.contextMenus.removeAll(() => {
    chrome.contextMenus.create({
      id: MENU_TRANSLATE_ID,
      title: "Translate selection with VOXERA",
      contexts: ["selection"],
    });
    chrome.contextMenus.create({
      id: MENU_SPEAK_ID,
      title: "Speak selection with VOXERA",
      contexts: ["selection"],
    });
  });
}

chrome.runtime.onInstalled.addListener(() => {
  setupContextMenus();
});

chrome.runtime.onStartup.addListener(() => {
  setupContextMenus();
});

chrome.contextMenus.onClicked.addListener(async (info, tab) => {
  if (!tab || !tab.id || !info.selectionText) return;
  const text = info.selectionText.trim();
  if (!text) return;

  if (info.menuItemId === MENU_TRANSLATE_ID) {
    chrome.tabs.sendMessage(tab.id, {
      type: "VOXERA_SHOW_TRANSLATION_CARD",
      text,
    }).catch(() => {});
  } else if (info.menuItemId === MENU_SPEAK_ID) {
    chrome.tabs.sendMessage(tab.id, {
      type: "VOXERA_SPEAK_TEXT_IN_PAGE",
      text,
    }).catch(() => {});
  }
});

chrome.runtime.onMessage.addListener((message, _sender, sendResponse) => {
  if (!message || !message.type) return false;

  if (message.type === "VOXERA_TRANSLATE") {
    (async () => {
      try {
        const settings = await VoxeraClient.getSettings();
        const result = await VoxeraClient.translateText(settings.apiBaseUrl, {
          text: message.text,
          source_language: message.source_language || settings.sourceLang || "auto",
          target_language: message.target_language || settings.targetLang || "kn",
          target_dialect:
            message.target_dialect !== undefined
              ? message.target_dialect
              : settings.targetDialect || null,
        });
        await VoxeraClient.addHistoryItem(result);
        sendResponse({ ok: true, data: result });
      } catch (err) {
        sendResponse({ ok: false, error: err.message || "Translation failed" });
      }
    })();
    return true;
  }

  if (message.type === "VOXERA_FETCH_TTS_DATA_URL") {
    (async () => {
      try {
        const settings = await VoxeraClient.getSettings();
        const url = VoxeraClient.getSpeakUrl(
          settings.apiBaseUrl,
          message.text,
          message.lang || settings.targetLang || "en"
        );
        const res = await fetch(url);
        if (!res.ok) throw new Error(`TTS HTTP ${res.status}`);
        const buf = await res.arrayBuffer();
        const bytes = new Uint8Array(buf);
        let binary = "";
        const chunkSize = 0x8000;
        for (let i = 0; i < bytes.length; i += chunkSize) {
          binary += String.fromCharCode.apply(null, bytes.subarray(i, i + chunkSize));
        }
        const base64 = btoa(binary);
        sendResponse({ ok: true, dataUrl: `data:audio/wav;base64,${base64}` });
      } catch (err) {
        sendResponse({ ok: false, error: err.message || "TTS failed" });
      }
    })();
    return true;
  }

  if (message.type === "VOXERA_GET_SETTINGS") {
    VoxeraClient.getSettings().then((settings) => sendResponse({ ok: true, settings }));
    return true;
  }

  return false;
});
