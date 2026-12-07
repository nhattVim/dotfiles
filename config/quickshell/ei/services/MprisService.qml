pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

Singleton {
    id: root

    property string preferredDbusName: ""

    readonly property var players: Mpris.players.values || []
    readonly property int playerCount: players.length
    readonly property var activePlayer: resolveActivePlayer()
    readonly property bool hasPlayer: activePlayer !== null && activePlayer !== undefined
    readonly property bool isPlaying: activePlayer?.playbackState === MprisPlaybackState.Playing
    readonly property string trackTitle: hasPlayer ? (activePlayer.trackTitle || "Unknown Title") : "Nothing Playing"
    readonly property string trackArtist: hasPlayer ? (activePlayer.trackArtist || activePlayer.identity || "Media Player") : "Open Spotify, Firefox, or MPV"
    readonly property string trackAlbum: hasPlayer ? (activePlayer.trackAlbum || "") : ""
    readonly property string artworkUrl: hasPlayer ? (activePlayer.trackArtUrl || "") : ""
    readonly property string playerIdentity: {
        if (!hasPlayer) return "No Player";
        if (activePlayer.identity && activePlayer.identity !== "") return activePlayer.identity;
        const raw = String(activePlayer.dbusName || "").replace("org.mpris.MediaPlayer2.", "");
        return raw !== "" ? raw.split(".")[0] : "Player";
    }
    readonly property real position: activePlayer?.position ?? 0
    readonly property real length: Math.max(0, activePlayer?.length ?? 0)
    readonly property real progress: length > 0 ? Math.max(0, Math.min(1, position / length)) : 0

    function resolveActivePlayer() {
        const list = Mpris.players.values || [];
        if (list.length === 0) return null;

        if (preferredDbusName !== "") {
            const preferred = list.find(p => p.dbusName === preferredDbusName);
            if (preferred) return preferred;
        }

        const playingPlayer = list.find(p => p.playbackState === MprisPlaybackState.Playing);
        if (playingPlayer) return playingPlayer;

        const nonFirefoxPlayer = list.find(p => {
            const dbusName = (p.dbusName || "").toLowerCase();
            return !dbusName.includes("firefox");
        });
        if (nonFirefoxPlayer) return nonFirefoxPlayer;

        return list[0];
    }

    function nextPlayer() {
        const list = Mpris.players.values || [];
        if (list.length <= 1) return;

        const current = activePlayer;
        let idx = list.findIndex(p => p === current);
        idx = (idx + 1) % list.length;
        preferredDbusName = list[idx].dbusName || "";
    }

    function togglePlaying() {
        if (hasPlayer) activePlayer.togglePlaying();
    }

    function previous() {
        if (hasPlayer && activePlayer.canGoPrevious) activePlayer.previous();
    }

    function next() {
        if (hasPlayer && activePlayer.canGoNext) activePlayer.next();
    }

    function seekToRatio(ratio) {
        if (!hasPlayer || length <= 0) return;
        if (activePlayer.canSeek === false) return;
        const clamped = Math.max(0, Math.min(1, ratio));
        activePlayer.position = clamped * length;
    }

    function seekBy(deltaSeconds) {
        if (!hasPlayer || length <= 0) return;
        if (activePlayer.canSeek === false) return;
        const target = Math.max(0, Math.min(length, position + deltaSeconds));
        activePlayer.position = target;
    }

    function formatTime(value) {
        const totalSeconds = Math.max(0, Math.floor(value || 0));
        const hours = Math.floor(totalSeconds / 3600);
        const minutes = Math.floor((totalSeconds % 3600) / 60);
        const seconds = totalSeconds % 60;
        if (hours > 0) {
            return hours + ":" + String(minutes).padStart(2, "0") + ":" + String(seconds).padStart(2, "0");
        }
        return minutes + ":" + String(seconds).padStart(2, "0");
    }

    Timer {
        running: root.isPlaying
        interval: 1000
        repeat: true
        onTriggered: root.activePlayer?.positionChanged()
    }
}
