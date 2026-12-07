pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property string wallpaperDir: Quickshell.env("HOME") + "/Pictures/Wallpapers"
    property var wallpaperPaths: []
    property int currentIndex: -1
    property string currentWallpaper: (currentIndex >= 0 && currentIndex < wallpaperPaths.length) ? wallpaperPaths[currentIndex] : ""
    property bool hyprpaperEnabled: true
    property string appliedWallpaper: ""
    property string pendingWallpaper: ""
    property string lastError: ""
    property int applyRetryCount: 0
    property bool applyAfterEnsure: false
    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/ei"
    readonly property string hyprpaperConfigPath: cacheDir + "/hyprpaper.conf"
    readonly property bool hyprpaperBusy: ensureHyprpaperProcess.running || applyHyprpaperProcess.running || applyDelay.running
    property bool autoRandomEnabled: true
    property int autoRandomIntervalMs: 15 * 60 * 1000

    readonly property string metaScriptPath: Qt.resolvedUrl("../scripts/wallpaper_meta.py").toString().replace("file://", "")
    readonly property string metaCachePath: cacheDir + "/wallpaper-meta.json"
    property var metadataMap: ({})
    property bool metadataLoading: false
    property var favouritePaths: []
    property var wallhavenResults: []
    property bool wallhavenLoading: false
    property string wallhavenError: ""
    property string downloadingId: ""
    property string pendingWallhavenPath: ""

    function refresh() {
        if (!scanWallpapers.running) {
            scanWallpapers.running = true;
        }
    }

    function applyScanResults(text) {
        const paths = text.split("\n")
            .map(line => line.trim())
            .filter(path => path.length > 0)
            .sort();

        root.wallpaperPaths = paths;
        if (paths.length > 0) {
            if (root.pendingWallhavenPath !== "") {
                const target = root.pendingWallhavenPath;
                root.pendingWallhavenPath = "";
                const targetIdx = paths.indexOf(target);
                if (targetIdx !== -1) {
                    currentIndex = targetIdx;
                    saveConfig();
                    requestHyprpaperApply(currentWallpaper);
                } else {
                    loadConfig();
                }
            } else {
                loadConfig();
            }
            refreshMetadata();
        } else {
            root.currentIndex = -1;
            console.log("[WallpaperService] No wallpapers found in", root.wallpaperDir);
        }
    }

    function shellQuote(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    function monitorWallpaperCommands(path) {
        const screens = Quickshell.screens || [];
        let commands = [];

        if (screens.length === 0) {
            commands.push("hyprctl hyprpaper wallpaper " + shellQuote(", " + path + ", cover"));
            return commands;
        }

        for (let i = 0; i < screens.length; i++) {
            commands.push("hyprctl hyprpaper wallpaper " + shellQuote(screens[i].name + ", " + path + ", cover"));
        }

        return commands;
    }

    function hyprpaperConfigText(path) {
        const screens = Quickshell.screens || [];
        let lines = [
            "ipc = true",
            "splash = false"
        ];

        if (screens.length === 0) {
            lines.push("wallpaper {");
            lines.push("    monitor = ");
            lines.push("    path = " + path);
            lines.push("    fit_mode = cover");
            lines.push("}");
        } else {
            for (let i = 0; i < screens.length; i++) {
                lines.push("wallpaper {");
                lines.push("    monitor = " + screens[i].name);
                lines.push("    path = " + path);
                lines.push("    fit_mode = cover");
                lines.push("}");
            }
        }

        return lines.join("\n") + "\n";
    }

    function syncHyprpaperConfig(path) {
        if (!path) return;
        hyprpaperConfigFile.setText(hyprpaperConfigText(path));
    }

    function ensureHyprpaperRunning(path) {
        if (!hyprpaperEnabled || !path) return;

        pendingWallpaper = path;
        lastError = "";
        applyRetryCount = 0;
        applyAfterEnsure = false;
        syncHyprpaperConfig(path);

        if (ensureHyprpaperProcess.running || applyHyprpaperProcess.running) return;
        ensureHyprpaperProcess.running = true;
    }

    function requestHyprpaperApply(path) {
        if (!hyprpaperEnabled || !path) return;

        pendingWallpaper = path;
        lastError = "";
        applyRetryCount = 0;
        applyAfterEnsure = true;
        syncHyprpaperConfig(path);

        if (ensureHyprpaperProcess.running || applyHyprpaperProcess.running) return;
        ensureHyprpaperProcess.running = true;
    }

    function runHyprpaperApply() {
        if (applyHyprpaperProcess.running) return;

        const path = pendingWallpaper || currentWallpaper;
        if (!path) return;

        const coreCommand = monitorWallpaperCommands(path).join(" && ");

        applyHyprpaperProcess.command = [
            "sh",
            "-c",
            coreCommand
        ];
        applyHyprpaperProcess.running = true;
    }

    // Scans wall dir for files
    Process {
        id: scanWallpapers
        running: false
        
        command: ["find", wallpaperDir, "-maxdepth", "2", "-name", ".*", "-prune", "-o", "-type", "f", "(", "-name", "*.jpg", "-o", "-name", "*.jpeg", "-o", "-name", "*.png", "-o", "-name", "*.webp", ")", "-print"]

        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: root.applyScanResults(text)
        }
    }

    // Persistent storage for active wallpaper
    FileView {
        id: configFile
        path: root.cacheDir + "/wallpaper.json"
    }

    FileView {
        id: hyprpaperConfigFile
        path: root.hyprpaperConfigPath
    }

    FileView {
        id: favouritesFile
        path: root.cacheDir + "/wallpaper-favourites.json"
    }

    FileView {
        id: metaCacheFile
        path: root.metaCachePath
    }
    
    Process {
        id: ensureCacheDir
        command: [
            "sh",
            "-c",
            "mkdir -p \"$1\" && [ -f \"$1/wallpaper-favourites.json\" ] || printf '[]' > \"$1/wallpaper-favourites.json\"",
            "sh",
            root.cacheDir
        ]
        onExited: {
            root.loadFavourites();
            root.loadCachedMetadata();
            root.refresh();
        }
    }

    function loadFavourites() {
        try {
            favouritesFile.reload();
            const txt = favouritesFile.text();
            if (txt) {
                const arr = JSON.parse(txt);
                if (Array.isArray(arr)) {
                    favouritePaths = arr;
                    return;
                }
            }
        } catch (e) {}
        favouritePaths = [];
    }

    function saveFavourites() {
        favouritesFile.setText(JSON.stringify(favouritePaths, null, 2));
    }

    function isFavourite(path) {
        return favouritePaths.indexOf(path) !== -1;
    }

    function toggleFavourite(path) {
        if (!path) return;
        const next = favouritePaths.slice();
        const idx = next.indexOf(path);
        if (idx !== -1) next.splice(idx, 1);
        else next.push(path);
        favouritePaths = next;
        saveFavourites();
    }

    function loadCachedMetadata() {
        try {
            metaCacheFile.reload();
            const txt = metaCacheFile.text();
            if (txt) {
                const parsed = JSON.parse(txt);
                if (parsed && typeof parsed === "object") {
                    metadataMap = parsed;
                }
            }
        } catch (e) {}
    }

    function refreshMetadata() {
        if (metadataProcess.running) return;
        metadataLoading = true;
        metadataProcess.command = ["python3", root.metaScriptPath, root.wallpaperDir, root.metaCachePath];
        metadataProcess.running = true;
    }

    function getMeta(path) {
        const entry = metadataMap[path];
        if (entry) return entry;
        return {
            mtime: 0,
            size: 0,
            sizeText: "--",
            ext: "IMG",
            width: 0,
            height: 0,
            resolution: "-- x --",
            hue: 0,
            palette: ["#BB9AF7", "#7AA2F7", "#E0AF68", "#22273A", "#161925"]
        };
    }

    function searchWallhaven(query, sorting, categories) {
        if (wallhavenFetchProcess.running) {
            wallhavenFetchProcess.running = false;
        }
        wallhavenLoading = true;
        wallhavenError = "";

        const q = encodeURIComponent(String(query || "").trim());
        const sort = encodeURIComponent(String(sorting || "toplist"));
        const cats = encodeURIComponent(String(categories || "111"));
        const url = "https://wallhaven.cc/api/v1/search?q=" + q + "&sorting=" + sort + "&categories=" + cats + "&purity=100";

        wallhavenFetchProcess.command = ["curl", "-fsSL", "--max-time", "10", url];
        wallhavenFetchProcess.running = true;
    }

    function downloadAndSetWallhaven(item) {
        if (!item || !item.url || wallhavenDownloadProcess.running) return;
        const ext = (item.ext || "jpg").toLowerCase();
        const targetPath = root.wallpaperDir + "/wallhaven-" + item.id + "." + ext;

        if (wallpaperPaths.indexOf(targetPath) !== -1) {
            setWallpaperByPath(targetPath);
            return;
        }

        downloadingId = item.id;
        pendingWallhavenPath = targetPath;
        wallhavenDownloadProcess.command = ["curl", "-fsSL", "--max-time", "30", "-o", targetPath, item.url];
        wallhavenDownloadProcess.running = true;
    }

    function loadConfig() {
        try {
            let txt = configFile.text();
            if (txt) {
                let data = JSON.parse(txt);
                if (data && data.currentWallpaper) {
                    let idx = wallpaperPaths.indexOf(data.currentWallpaper);
                    if (idx !== -1) {
                        currentIndex = idx;
                        ensureHyprpaperRunning(currentWallpaper);
                        return;
                    }
                }
            }
        } catch(e) {
            console.log("[WallpaperService] Config file not found or invalid. Loading defaults.");
        }
        
        // Fallback to first wallpaper in directory
        if (wallpaperPaths.length > 0) {
            currentIndex = 0;
            ensureHyprpaperRunning(currentWallpaper);
        }
    }

    function saveConfig() {
        if (!currentWallpaper) return;
        let data = {
            "currentWallpaper": currentWallpaper
        };
        configFile.setText(JSON.stringify(data, null, 2));
        if (autoRandomTimer.running) {
            autoRandomTimer.restart();
        }
    }

    function nextWallpaper() {
        if (wallpaperPaths.length === 0) return;
        currentIndex = (currentIndex + 1) % wallpaperPaths.length;
        saveConfig();
        requestHyprpaperApply(currentWallpaper);
    }

    function previousWallpaper() {
        if (wallpaperPaths.length === 0) return;
        currentIndex = (currentIndex - 1 + wallpaperPaths.length) % wallpaperPaths.length;
        saveConfig();
        requestHyprpaperApply(currentWallpaper);
    }

    function randomWallpaper() {
        if (wallpaperPaths.length === 0) return;
        if (wallpaperPaths.length === 1) {
            setWallpaperByIndex(0);
            return;
        }
        if (currentIndex < 0 || currentIndex >= wallpaperPaths.length) {
            setWallpaperByIndex(Math.floor(Math.random() * wallpaperPaths.length));
            return;
        }
        let nextIdx = Math.floor(Math.random() * (wallpaperPaths.length - 1));
        if (nextIdx >= currentIndex) {
            nextIdx += 1;
        }
        setWallpaperByIndex(nextIdx);
    }

    // Allow setting via global methods
    function setWallpaperByIndex(idx) {
        if (idx >= 0 && idx < wallpaperPaths.length) {
            if (idx === currentIndex) return;
            currentIndex = idx;
            saveConfig();
            requestHyprpaperApply(currentWallpaper);
        }
    }
    
    function setWallpaperByPath(path) {
        let idx = wallpaperPaths.indexOf(path);
        if (idx !== -1) {
            if (idx === currentIndex) return;
            currentIndex = idx;
            saveConfig();
            requestHyprpaperApply(currentWallpaper);
        }
    }

    Component.onCompleted: {
        ensureCacheDir.running = true;
    }

    Process {
        id: ensureHyprpaperProcess
        running: false
        command: [
            "sh",
            "-c",
            "command -v hyprpaper >/dev/null 2>&1 || exit 127; " +
            "sock_a=\"$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.hyprpaper.sock\"; " +
            "sock_b=\"/tmp/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.hyprpaper.sock\"; " +
            "if pgrep -x hyprpaper >/dev/null 2>&1 && [ ! -S \"$sock_a\" ] && [ ! -S \"$sock_b\" ]; then " +
            "pkill -x hyprpaper || true; " +
            "fi; " +
            "if ! pgrep -x hyprpaper >/dev/null 2>&1; then " +
            "setsid -f hyprpaper --config " + root.shellQuote(root.hyprpaperConfigPath) + " >/tmp/ei-hyprpaper.log 2>&1 < /dev/null; " +
            "fi"
        ]

        stderr: StdioCollector {
            id: ensureHyprpaperError
            waitForEnd: true
        }

        onExited: exitCode => {
            if (exitCode !== 0) {
                root.lastError = ensureHyprpaperError.text.trim() || "hyprpaper is not available";
                console.warn("[WallpaperService]", root.lastError);
                return;
            }

            if (root.applyAfterEnsure) {
                applyDelay.restart();
            }
        }
    }

    Timer {
        id: applyDelay
        interval: 600
        repeat: false
        onTriggered: root.runHyprpaperApply()
    }

    Timer {
        id: autoRandomTimer
        interval: root.autoRandomIntervalMs
        running: root.autoRandomEnabled && root.wallpaperPaths.length > 1
        repeat: true
        onTriggered: {
            if (!root.hyprpaperBusy) {
                root.randomWallpaper();
            }
        }
    }

    Process {
        id: applyHyprpaperProcess
        running: false

        stdout: StdioCollector {
            id: applyHyprpaperOutput
            waitForEnd: true
        }

        stderr: StdioCollector {
            id: applyHyprpaperError
            waitForEnd: true
        }

        onExited: exitCode => {
            if (exitCode === 0) {
                root.appliedWallpaper = root.pendingWallpaper;
                root.pendingWallpaper = "";
                root.lastError = "";
                root.applyRetryCount = 0;
                root.applyAfterEnsure = false;
                return;
            }

            root.lastError = applyHyprpaperError.text.trim() || applyHyprpaperOutput.text.trim() || "hyprpaper failed to apply wallpaper";
            if (root.applyRetryCount < 2 && root.lastError.indexOf("failed to connect") !== -1) {
                root.applyRetryCount++;
                ensureHyprpaperProcess.running = true;
                return;
            }

            console.warn("[WallpaperService]", root.lastError);
        }
    }

    Process {
        id: metadataProcess
        running: false

        stdout: StdioCollector {
            id: metaStdout
            waitForEnd: true
        }

        onExited: exitCode => {
            root.metadataLoading = false;
            if (exitCode === 0 && metaStdout.text) {
                try {
                    const parsed = JSON.parse(metaStdout.text);
                    if (parsed && typeof parsed === "object") {
                        root.metadataMap = parsed;
                    }
                } catch (e) {
                    console.warn("[WallpaperService] Failed to parse wallpaper metadata");
                }
            }
        }
    }

    Process {
        id: wallhavenFetchProcess
        running: false

        stdout: StdioCollector {
            id: whStdout
            waitForEnd: true
        }

        onExited: exitCode => {
            root.wallhavenLoading = false;
            if (exitCode !== 0 || !whStdout.text) {
                root.wallhavenError = "Could not load Wallhaven feed";
                return;
            }
            try {
                const parsed = JSON.parse(whStdout.text);
                const rows = parsed?.data || [];
                const items = [];
                for (let i = 0; i < rows.length; i++) {
                    const row = rows[i];
                    const rawColors = Array.isArray(row.colors) && row.colors.length >= 5
                        ? row.colors.slice(0, 5)
                        : ["#BB9AF7", "#7AA2F7", "#E0AF68", "#22273A", "#161925"];
                    const isPng = String(row.file_type || "").indexOf("png") !== -1;
                    const ext = isPng ? "PNG" : "JPG";
                    const bytes = Number(row.file_size || 0);
                    const sizeText = bytes >= 1024 * 1024
                        ? (bytes / (1024 * 1024)).toFixed(1) + " MB"
                        : Math.max(1, Math.round(bytes / 1024)) + " KB";

                    items.push({
                        id: String(row.id || i),
                        title: "wallhaven " + String(row.id || i),
                        ext: ext,
                        resolution: String(row.dimension_x || 0) + " x " + String(row.dimension_y || 0),
                        sizeText: sizeText,
                        thumb: row.thumbs?.large || row.thumbs?.small || "",
                        url: row.path || "",
                        palette: rawColors.map(c => String(c).toUpperCase()),
                        hue: 0,
                        favorites: Number(row.favorites || 0)
                    });
                }
                root.wallhavenResults = items;
                root.wallhavenError = items.length === 0 ? "No Wallhaven results" : "";
            } catch (e) {
                root.wallhavenError = "Failed to parse Wallhaven response";
            }
        }
    }

    Process {
        id: wallhavenDownloadProcess
        running: false

        onExited: exitCode => {
            root.downloadingId = "";
            if (exitCode === 0) {
                root.refresh();
            } else {
                root.pendingWallhavenPath = "";
                root.wallhavenError = "Download failed";
            }
        }
    }
}
