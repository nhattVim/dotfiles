pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "."

Singleton {
    id: root

    readonly property string musicDir: Quickshell.env("HOME") + "/Music"
    readonly property string ipcSocket: "/tmp/ei-bgmusic.sock"

    readonly property var categories: [
        { id: "vn", label: "Top VN", icon: "󰈸", type: "itunes", country: "vn" },
        { id: "us", label: "US-UK", icon: "󰖟", type: "itunes", country: "us" },
        { id: "kr", label: "K-Pop", icon: "󰎈", type: "itunes", country: "kr" },
        { id: "jp", label: "J-Pop", icon: "󰎆", type: "itunes", country: "jp" },
        { id: "lofi", label: "Chill / Lofi", icon: "󰅶", type: "curated", country: "" },
        { id: "local", label: "Local", icon: "󰉋", type: "local", country: "" },
        { id: "youtube", label: "YouTube", icon: "󰗃", type: "youtube", country: "" }
    ]

    readonly property var curatedLofiTracks: [
        {
            id: "lofi-girl",
            rank: 1,
            title: "lofi hip hop radio - beats to relax/study to",
            artist: "Lofi Girl",
            artwork: "",
            target: "ytdl://ytsearch1:Lofi Girl lofi hip hop radio beats to relax study to"
        },
        {
            id: "synthwave-radio",
            rank: 2,
            title: "synthwave radio - beats to chill/game to",
            artist: "Lofi Girl",
            artwork: "",
            target: "ytdl://ytsearch1:Lofi Girl synthwave radio beats to chill game to"
        },
        {
            id: "coding-focus",
            rank: 3,
            title: "Deep Focus Coding - Ambient Electronic Mix",
            artist: "Programming Music",
            artwork: "",
            target: "ytdl://ytsearch1:music for programming deep focus electronic mix"
        },
        {
            id: "coffee-jazz",
            rank: 4,
            title: "Cozy Rainy Coffee Shop Jazz & Bossa Nova",
            artist: "Cafe BGM",
            artwork: "",
            target: "ytdl://ytsearch1:cozy rainy coffee shop jazz bossa nova bgm"
        },
        {
            id: "ghibli-piano",
            rank: 5,
            title: "Studio Ghibli Relaxing Piano Collection",
            artist: "Ghibli Piano",
            artwork: "",
            target: "ytdl://ytsearch1:studio ghibli relaxing piano collection Nostalgic"
        },
        {
            id: "anime-lofi",
            rank: 6,
            title: "Anime Lofi Hip Hop Mix - Late Night Vibes",
            artist: "Kijugo / Anime Chill",
            artwork: "",
            target: "ytdl://ytsearch1:anime lofi hip hop mix kijugo"
        },
        {
            id: "city-pop",
            rank: 7,
            title: "80s Japanese City Pop Mix - Night Drive",
            artist: "City Pop Radio",
            artwork: "",
            target: "ytdl://ytsearch1:80s japanese city pop playlist night drive"
        },
        {
            id: "vn-indie-chill",
            rank: 8,
            title: "Nhạc Indie Việt Acoustic Chill Nhẹ Nhàng",
            artist: "V-Indie Chill",
            artwork: "",
            target: "ytdl://ytsearch1:playlist nhạc indie việt chill nhẹ nhàng"
        }
    ]

    property string activeCategory: "vn"
    property string lastOnlineQuery: ""

    property var categoryCache: ({})
    property var tracks: []
    property var playQueue: []
    property int currentQueueIndex: -1

    property bool loadingList: false
    property string listError: ""

    property var currentTrack: null
    property bool isPlaying: false
    property bool isPaused: false
    property bool isBuffering: false
    property bool autoNext: true
    property real volume: 0.35
    property bool muted: false

    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/ei"
    readonly property string cachePath: cacheDir + "/music-state.json"
    property bool storeReady: false
    property bool userAdjustedBeforeLoad: false

    property var queuedTrackToStart: null
    property bool intentionalStop: false
    property string fetchingCategoryId: ""
    property var ipcQueue: []

    readonly property bool hasActiveTrack: currentTrack !== null && (mpvProcess.running || isBuffering)

    function ensureLoaded() {
        loadCategory(activeCategory, false);
    }

    function selectCategory(catId) {
        activeCategory = catId;
        loadCategory(catId, false);
    }

    function cycleCategory(delta) {
        let idx = categories.findIndex(c => c.id === activeCategory);
        if (idx < 0) idx = 0;
        idx = (idx + delta + categories.length) % categories.length;
        selectCategory(categories[idx].id);
    }

    function refreshCurrent() {
        if (activeCategory === "youtube") {
            if (lastOnlineQuery !== "") {
                searchOnline(lastOnlineQuery);
            }
            return;
        }
        loadCategory(activeCategory, true);
    }

    function loadCategory(catId, forceReload) {
        const cat = categories.find(c => c.id === catId) || categories[0];
        listError = "";

        if (cat.type === "youtube") {
            if (!forceReload && categoryCache["youtube"] && categoryCache["youtube"].length > 0) {
                tracks = categoryCache["youtube"];
                loadingList = false;
                return;
            }
            if (forceReload && lastOnlineQuery !== "") {
                searchOnline(lastOnlineQuery);
                return;
            }
            tracks = [];
            loadingList = ytSearchProcess.running;
            return;
        }

        if (cat.type === "curated") {
            tracks = curatedLofiTracks;
            loadingList = false;
            return;
        }

        if (!forceReload && categoryCache[catId] && categoryCache[catId].length > 0) {
            tracks = categoryCache[catId];
            loadingList = false;
            return;
        }

        if (cat.type === "local") {
            loadingList = true;
            tracks = [];
            if (!localScanProcess.running) {
                localScanProcess.running = true;
            }
            return;
        }

        if (cat.type === "itunes") {
            if (chartFetchProcess.running) {
                chartFetchProcess.running = false;
            }
            loadingList = true;
            tracks = [];
            fetchingCategoryId = cat.id;
            const url = "https://itunes.apple.com/" + cat.country + "/rss/topsongs/limit=25/json";
            chartFetchProcess.command = ["curl", "-fsSL", "--max-time", "8", url];
            chartFetchProcess.running = true;
        }
    }

    function filterTracks(query) {
        if (activeCategory === "youtube") return tracks;
        const needle = String(query || "").trim().toLowerCase();
        if (needle === "") return tracks;
        return tracks.filter(item =>
            String(item.title || "").toLowerCase().indexOf(needle) !== -1 ||
            String(item.artist || "").toLowerCase().indexOf(needle) !== -1
        );
    }

    function searchOnline(query) {
        const q = String(query || "").trim();
        if (q === "") return;

        if (ytSearchProcess.running) {
            ytSearchProcess.running = false;
        }

        activeCategory = "youtube";
        lastOnlineQuery = q;
        loadingList = true;
        listError = "";
        tracks = [];

        ytSearchProcess.command = [
            "yt-dlp",
            "--flat-playlist",
            "--no-warnings",
            "-J",
            "ytsearch18:" + q
        ];
        ytSearchProcess.running = true;
    }

    function playTrackFromList(track, sourceList) {
        if (!track) return;

        const queue = (sourceList && sourceList.length > 0) ? sourceList.slice() : tracks.slice();
        playQueue = queue;
        currentQueueIndex = queue.findIndex(item => item.id === track.id);
        startTrackInternal(track);
    }

    function startTrackInternal(track) {
        if (!track) return;

        currentTrack = track;
        isBuffering = true;
        isPaused = false;
        isPlaying = false;

        if (mpvProcess.running) {
            intentionalStop = true;
            queuedTrackToStart = track;
            mpvProcess.running = false;
            return;
        }

        launchMpvForTrack(track);
    }

    function launchMpvForTrack(track) {
        intentionalStop = false;
        queuedTrackToStart = null;
        ipcQueue = [];
        const mediaTitle = (track.title || "Track") + (track.artist ? (" - " + track.artist) : "");

        const audioDev = AudioService.splitAudioActive
            ? ("pipewire/" + AudioService.hwSinkName)
            : "pipewire";

        mpvProcess.command = [
            "mpv",
            "--no-video",
            "--no-terminal",
            "--msg-level=all=no,cplayer=info",
            "--ytdl-format=bestaudio/best",
            "--audio-device=" + audioDev,
            "--pipewire-volume-mode=channel",
            "--volume=" + Math.round(root.volume * 100),
            "--mute=" + (root.muted ? "yes" : "no"),
            "--force-media-title=" + mediaTitle,
            "--input-ipc-server=" + root.ipcSocket,
            track.target
        ];
        mpvProcess.running = true;
    }

    Connections {
        target: AudioService
        function onHwSinkNameChanged() {
            if (mpvProcess.running && AudioService.splitAudioActive) {
                root.sendMpvCommand(["set_property", "audio-device", "pipewire/" + AudioService.hwSinkName]);
            }
        }
    }

    function flushMpvIpcQueue() {
        if (!mpvProcess.running || ipcCommandProcess.running || ipcQueue.length === 0) return;

        const batch = ipcQueue.map(cmd => JSON.stringify({ command: cmd })).join("\n");
        ipcQueue = [];
        ipcCommandProcess.command = [
            "python3",
            "-c",
            "import socket, sys\ntry:\n s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)\n s.settimeout(0.5)\n s.connect(sys.argv[1])\n s.sendall((sys.argv[2] + '\\n').encode())\n s.shutdown(socket.SHUT_WR)\n while s.recv(4096):\n  pass\n s.close()\nexcept OSError:\n pass",
            root.ipcSocket,
            batch
        ];
        ipcCommandProcess.running = true;
    }

    function sendMpvCommand(cmdArray) {
        if (!mpvProcess.running) return;
        ipcQueue = ipcQueue.concat([cmdArray]);
        flushMpvIpcQueue();
    }

    function syncMpvAudio() {
        if (!mpvProcess.running) return;
        const filtered = ipcQueue.filter(cmd =>
            !(cmd && cmd.length >= 2 && cmd[0] === "set_property" && (cmd[1] === "volume" || cmd[1] === "mute"))
        );
        filtered.push(["set_property", "volume", Math.round(root.volume * 100)]);
        filtered.push(["set_property", "mute", root.muted]);
        ipcQueue = filtered;
        flushMpvIpcQueue();
    }

    function loadAudioState() {
        if (!root.storeReady || stateStore.path === "") return;
        if (root.userAdjustedBeforeLoad) {
            writeAudioState();
            return;
        }
        try {
            const raw = stateStore.text();
            if (!raw || raw.trim().length === 0) return;
            const parsed = JSON.parse(raw);
            if (!parsed || typeof parsed !== "object") return;

            if (typeof parsed.volume === "number" && !isNaN(parsed.volume)) {
                root.volume = Math.round(Math.max(0.0, Math.min(1.0, parsed.volume)) * 100) / 100;
            }
            if (typeof parsed.muted === "boolean") {
                root.muted = parsed.muted;
            }
            if (typeof parsed.autoNext === "boolean") {
                root.autoNext = parsed.autoNext;
            }
            if (mpvProcess.running) {
                syncMpvAudio();
            }
        } catch (err) {
            console.log("[MusicMenuService] Failed to parse saved audio state:", err);
        }
    }

    function writeAudioState() {
        if (!root.storeReady || stateStore.path === "") return;
        stateStore.setText(JSON.stringify({
            volume: root.volume,
            muted: root.muted,
            autoNext: root.autoNext
        }, null, 2));
    }

    function scheduleSaveState() {
        if (!root.storeReady) {
            root.userAdjustedBeforeLoad = true;
            return;
        }
        saveStateTimer.restart();
    }

    onAutoNextChanged: if (root.storeReady) scheduleSaveState()

    Component.onDestruction: {
        if (saveStateTimer.running) {
            saveStateTimer.stop();
            writeAudioState();
        }
    }

    function setVolume(val) {
        const next = Math.round(Math.max(0.0, Math.min(1.0, Number(val) || 0.0)) * 100) / 100;
        volume = next;
        if (next > 0 && muted) {
            muted = false;
        }
        syncMpvAudio();
        scheduleSaveState();
    }

    function changeVolume(delta) {
        setVolume(volume + delta);
    }

    function setMuted(val) {
        const next = Boolean(val);
        if (muted === next) return;
        muted = next;
        syncMpvAudio();
        scheduleSaveState();
    }

    function toggleMute() {
        setMuted(!muted);
    }

    function togglePause() {
        if (!mpvProcess.running) {
            if (currentTrack) {
                startTrackInternal(currentTrack);
            } else if (tracks.length > 0) {
                playTrackFromList(tracks[0], tracks);
            }
            return;
        }
        isPaused = !isPaused;
        isPlaying = !isPaused;
        sendMpvCommand(["cycle", "pause"]);
    }

    function stopPlayback() {
        queuedTrackToStart = null;
        intentionalStop = true;
        isBuffering = false;
        isPlaying = false;
        isPaused = false;
        currentTrack = null;
        if (mpvProcess.running) {
            mpvProcess.running = false;
        }
    }

    function playNext() {
        const list = playQueue.length > 0 ? playQueue : tracks;
        if (list.length === 0) return;

        let nextIdx = currentQueueIndex + 1;
        if (nextIdx < 0 || nextIdx >= list.length) nextIdx = 0;
        currentQueueIndex = nextIdx;
        startTrackInternal(list[nextIdx]);
    }

    function playPrevious() {
        const list = playQueue.length > 0 ? playQueue : tracks;
        if (list.length === 0) return;

        let prevIdx = currentQueueIndex - 1;
        if (prevIdx < 0) prevIdx = list.length - 1;
        currentQueueIndex = prevIdx;
        startTrackInternal(list[prevIdx]);
    }

    function parseItunesFeed(rawJson, catId) {
        try {
            const parsed = JSON.parse(rawJson);
            const entries = parsed?.feed?.entry || [];
            const items = [];

            for (let i = 0; i < entries.length; i++) {
                const entry = entries[i];
                const title = entry?.["im:name"]?.label || "Unknown Song";
                const artist = entry?.["im:artist"]?.label || "Unknown Artist";
                const images = entry?.["im:image"] || [];
                let art = images.length > 0 ? (images[images.length - 1]?.label || "") : "";
                if (art !== "") {
                    art = art.replace(/\/\d+x\d+bb\./, "/300x300bb.");
                }
                const songId = entry?.id?.attributes?.["im:id"] || (catId + "-" + i);

                items.push({
                    id: catId + "-" + songId,
                    rank: i + 1,
                    title: title,
                    artist: artist,
                    artwork: art,
                    target: "ytdl://ytsearch1:" + title + " " + artist + " official audio"
                });
            }

            if (items.length > 0) {
                let nextCache = Object.assign({}, root.categoryCache);
                nextCache[catId] = items;
                root.categoryCache = nextCache;
            }

            if (root.activeCategory === catId) {
                root.tracks = items;
                root.listError = items.length === 0 ? "No chart tracks returned" : "";
            }
        } catch (err) {
            if (root.activeCategory === catId) {
                root.listError = "Failed to load top chart";
            }
        }
    }

    function parseYtSearch(rawJson) {
        try {
            const parsed = JSON.parse(rawJson);
            const entries = parsed?.entries || [];
            const items = [];

            for (let i = 0; i < entries.length; i++) {
                const entry = entries[i];
                if (!entry || !entry.id) continue;
                const vid = String(entry.id);
                const title = entry.title || "Untitled";
                const uploader = entry.uploader || entry.channel || "YouTube";

                items.push({
                    id: "yt-" + vid,
                    rank: items.length + 1,
                    title: title,
                    artist: uploader,
                    artwork: "https://i.ytimg.com/vi/" + vid + "/hqdefault.jpg",
                    target: "https://www.youtube.com/watch?v=" + vid
                });
            }

            let nextCache = Object.assign({}, root.categoryCache);
            nextCache["youtube"] = items;
            root.categoryCache = nextCache;

            if (root.activeCategory === "youtube") {
                root.tracks = items;
                root.listError = items.length === 0 ? "No songs matched your search" : "";
            }
        } catch (err) {
            if (root.activeCategory === "youtube") {
                root.listError = "YouTube search failed";
            }
        }
    }

    function parseLocalFiles(rawText) {
        const lines = String(rawText || "")
            .split("\n")
            .map(line => line.trim())
            .filter(line => line.length > 0)
            .sort();

        const items = [];
        for (let i = 0; i < lines.length; i++) {
            const fullPath = lines[i];
            const slash = fullPath.lastIndexOf("/");
            const base = slash >= 0 ? fullPath.slice(slash + 1) : fullPath;
            const dot = base.lastIndexOf(".");
            const cleanTitle = dot > 0 ? base.slice(0, dot) : base;

            items.push({
                id: "local-" + i + "-" + base,
                rank: i + 1,
                title: cleanTitle,
                artist: "Local ~/Music",
                artwork: "",
                target: fullPath
            });
        }

        let nextCache = Object.assign({}, root.categoryCache);
        nextCache["local"] = items;
        root.categoryCache = nextCache;

        if (root.activeCategory === "local") {
            root.tracks = items;
            root.listError = items.length === 0 ? "No audio files in ~/Music" : "";
        }
    }

    Process {
        id: chartFetchProcess
        running: false

        stdout: StdioCollector {
            id: chartStdout
            waitForEnd: true
        }

        onExited: exitCode => {
            root.loadingList = false;
            if (exitCode === 0) {
                root.parseItunesFeed(chartStdout.text, root.fetchingCategoryId);
            } else if (root.activeCategory === root.fetchingCategoryId) {
                root.listError = "Could not connect to chart feed";
            }
        }
    }

    Process {
        id: ytSearchProcess
        running: false

        stdout: StdioCollector {
            id: ytStdout
            waitForEnd: true
        }

        onExited: exitCode => {
            root.loadingList = false;
            if (exitCode === 0) {
                root.parseYtSearch(ytStdout.text);
            } else {
                root.listError = "Online search failed";
            }
        }
    }

    Process {
        id: localScanProcess
        running: false
        command: [
            "find",
            root.musicDir,
            "-maxdepth", "3",
            "-type", "f",
            "(",
            "-iname", "*.mp3",
            "-o", "-iname", "*.flac",
            "-o", "-iname", "*.m4a",
            "-o", "-iname", "*.ogg",
            "-o", "-iname", "*.opus",
            "-o", "-iname", "*.wav",
            ")",
            "-print"
        ]

        stdout: StdioCollector {
            id: localStdout
            waitForEnd: true
        }

        onExited: {
            root.loadingList = false;
            root.parseLocalFiles(localStdout.text);
        }
    }

    Process {
        id: mpvProcess
        running: false

        stdout: SplitParser {
            splitMarker: "\n"
            onRead: line => {
                if (line.indexOf("AO:") !== -1 || line.indexOf("Audio:") !== -1) {
                    const justStarted = root.isBuffering;
                    root.isBuffering = false;
                    if (!root.isPaused) {
                        root.isPlaying = true;
                    }
                    if (justStarted) {
                        root.syncMpvAudio();
                    }
                }
            }
        }

        onStarted: {
            bufferingFallbackTimer.restart();
        }

        onExited: exitCode => {
            bufferingFallbackTimer.stop();

            if (root.queuedTrackToStart !== null) {
                const nextTrack = root.queuedTrackToStart;
                root.launchMpvForTrack(nextTrack);
                return;
            }

            const wasIntentional = root.intentionalStop;
            root.intentionalStop = false;
            root.isBuffering = false;
            root.isPlaying = false;
            root.isPaused = false;

            if (!wasIntentional && exitCode === 0 && root.autoNext && root.currentTrack !== null) {
                Qt.callLater(root.playNext);
            }
        }
    }

    Timer {
        id: bufferingFallbackTimer
        interval: 3500
        repeat: false
        onTriggered: {
            if (mpvProcess.running && root.isBuffering) {
                root.isBuffering = false;
                if (!root.isPaused) root.isPlaying = true;
            }
        }
    }

    Process {
        id: ipcCommandProcess
        running: false
        onExited: root.flushMpvIpcQueue()
    }

    FileView {
        id: stateStore
        path: ""
        onLoaded: {
            root.storeReady = true;
            root.loadAudioState();
        }
    }

    Process {
        id: ensureStateFile
        command: [
            "sh",
            "-c",
            "mkdir -p \"$1\" && [ -f \"$2\" ] || printf '{\"volume\":0.35,\"muted\":false,\"autoNext\":true}' > \"$2\"",
            "sh",
            root.cacheDir,
            root.cachePath
        ]
        running: false
        onExited: {
            stateStore.path = root.cachePath;
            stateStore.reload();
        }
    }

    Component.onCompleted: ensureStateFile.running = true

    Timer {
        id: saveStateTimer
        interval: 80
        repeat: false
        onTriggered: root.writeAudioState()
    }
}
