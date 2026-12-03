import UI from "/app/ui.js";

const storageKey = "pcFreeClipboardSync";
const settingId = "pcFreeClipboardSyncSetting";
let enabled = false;
let attachedRfb;
let checkbox;
let preferenceError;
let displayWakeLock;
let displayWakeLockRequest;
let wakeLockUnavailableLogged = false;

try {
    enabled = localStorage.getItem(storageKey) === "true";
} catch (error) {
    preferenceError = error;
    console.error("Could not read the noVNC clipboard preference:", error);
}

function updateSetting(message) {
    if (!checkbox) return;

    checkbox.checked = enabled;
    checkbox.title = message;
}

async function syncDisplayWakeLock() {
    const shouldStayAwake = document.visibilityState === "visible" && UI.connected;
    if (shouldStayAwake) {
        if (!navigator.wakeLock?.request) {
            if (!wakeLockUnavailableLogged) {
                console.warn("This browser does not support screen wake lock.");
                wakeLockUnavailableLogged = true;
            }
            return;
        }
        if (displayWakeLock || displayWakeLockRequest) return;

        displayWakeLockRequest = navigator.wakeLock.request("screen")
            .then(async (wakeLock) => {
                if (document.visibilityState !== "visible" || !UI.connected) {
                    await wakeLock.release();
                    return;
                }

                displayWakeLock = wakeLock;
                wakeLock.addEventListener("release", () => {
                    if (displayWakeLock === wakeLock) displayWakeLock = undefined;
                }, { once: true });
            })
            .catch((error) => {
                console.error("Could not keep the noVNC display awake:", error);
            })
            .finally(() => {
                displayWakeLockRequest = undefined;
            });
        await displayWakeLockRequest;
        return;
    }

    if (!displayWakeLock) return;

    const wakeLock = displayWakeLock;
    displayWakeLock = undefined;
    try {
        await wakeLock.release();
    } catch (error) {
        console.error("Could not release the noVNC screen wake lock:", error);
    }
}

function reportError(error) {
    console.error("noVNC clipboard sync failed:", error);
    updateSetting(`Clipboard sync error: ${error.message || error}`);
}

function saveEnabled(value) {
    try {
        localStorage.setItem(storageKey, String(value));
    } catch (error) {
        throw new Error(`Could not save the clipboard preference: ${error.message || error}`);
    }

    enabled = value;
    preferenceError = undefined;
    updateSetting(value
        ? "Clipboard sync is on. Ctrl+C and Ctrl+V will sync text."
        : "Clipboard sync is off.");
}

async function enableSync() {
    if (!navigator.clipboard?.readText || !navigator.clipboard?.writeText) {
        throw new Error("This browser does not allow clipboard access on this page.");
    }

    await navigator.clipboard.readText();
    saveEnabled(true);
}

function addClipboardSetting() {
    const settings = document.getElementById("noVNC_settings");
    const list = settings?.querySelector(":scope > ul");
    if (!list || document.getElementById(settingId)) return;

    const item = document.createElement("li");
    const label = document.createElement("label");
    const toggle = document.createElement("input");
    toggle.id = settingId;
    toggle.type = "checkbox";
    toggle.className = "toggle";
    toggle.addEventListener("change", async () => {
        if (!toggle.checked) {
            try {
                saveEnabled(false);
            } catch (error) {
                reportError(error);
            }
            return;
        }

        try {
            await enableSync();
        } catch (error) {
            toggle.checked = enabled;
            reportError(error);
        }
    });

    label.append(toggle, document.createTextNode(" Clipboard sharing"));
    item.append(label);
    list.append(item);
    checkbox = toggle;
    updateSetting(preferenceError
        ? "Could not read the saved clipboard preference."
        : "Enable to sync text between your browser and Windows clipboard.");
}

window.addEventListener("storage", (event) => {
    if (event.key !== storageKey) return;

    enabled = event.newValue === "true";
    updateSetting(enabled
        ? "Clipboard sync is on. Ctrl+C and Ctrl+V will sync text."
        : "Clipboard sync is off.");
});

document.addEventListener("pointerdown", (event) => {
    const settings = document.getElementById("noVNC_settings");
    const settingsButton = document.getElementById("noVNC_settings_button");
    if (!settings?.classList.contains("noVNC_open") ||
        settings.contains(event.target) ||
        settingsButton?.contains(event.target)) {
        return;
    }

    UI.closeSettingsPanel();
}, true);

document.addEventListener("keydown", (event) => {
    if (!enabled || !(event.ctrlKey || event.metaKey) || event.key.toLowerCase() !== "v") {
        return;
    }

    const target = event.target;
    if (target instanceof HTMLElement &&
        (target.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(target.tagName))) {
        return;
    }

    if (!UI.rfb) return;

    event.preventDefault();
    event.stopImmediatePropagation();
    navigator.clipboard.readText()
        .then((text) => UI.rfb?.sendText(text))
        .catch(reportError);
}, true);

document.addEventListener("visibilitychange", () => {
    void syncDisplayWakeLock();
});

setInterval(() => {
    addClipboardSetting();

    if (!UI.rfb || UI.rfb === attachedRfb) return;

    attachedRfb = UI.rfb;
    attachedRfb.addEventListener("connect", () => {
        void syncDisplayWakeLock();
    });
    attachedRfb.addEventListener("disconnect", () => {
        void syncDisplayWakeLock();
    });
    attachedRfb.addEventListener("clipboard", (event) => {
        if (!enabled) return;

        navigator.clipboard.writeText(event.detail.text).catch(reportError);
    });
    void syncDisplayWakeLock();
}, 250);
