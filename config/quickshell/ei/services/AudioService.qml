pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property bool ready: Pipewire.defaultAudioSink?.ready ?? false
    readonly property real volume: ready ? Pipewire.defaultAudioSink.audio.volume : 0
    readonly property bool muted: ready ? Pipewire.defaultAudioSink.audio.muted : false
    readonly property bool micReady: Pipewire.defaultAudioSource?.ready ?? false
    readonly property real micVolume: micReady ? Pipewire.defaultAudioSource.audio.volume : 0
    readonly property bool micMuted: micReady ? Pipewire.defaultAudioSource.audio.muted : false

    readonly property var hwSink: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : [];
        let best = null;
        let bestPrio = -1;
        for (let i = 0; i < list.length; i++) {
            const node = list[i];
            if (!node || !node.isSink || node.isStream) continue;
            if (node.name === "ei_main_sink") continue;
            const props = node.properties || {};
            const prio = parseInt(props["priority.session"] || "0", 10) || 0;
            if (prio > bestPrio) {
                bestPrio = prio;
                best = node;
            }
        }
        return best;
    }
    readonly property string hwSinkName: hwSink ? hwSink.name : "alsa_output.pci-0000_00_1f.3.analog-stereo"
    readonly property bool splitAudioActive: Pipewire.ready && (Pipewire.defaultAudioSink?.name === "ei_main_sink")

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].concat(root.hwSink ? [root.hwSink] : [])
    }

    function ensureHwSinkPassThrough() {
        if (!root.splitAudioActive || !root.hwSink || !root.hwSink.ready || !root.hwSink.audio) return;
        if (Math.abs(root.hwSink.audio.volume - 1.0) > 0.01) {
            root.hwSink.audio.volume = 1.0;
        }
        if (root.hwSink.audio.muted) {
            root.hwSink.audio.muted = false;
        }
    }

    onSplitAudioActiveChanged: ensureHwSinkPassThrough()
    onHwSinkChanged: {
        ensureHwSinkPassThrough();
        if (root.splitAudioActive && root.hwSinkName !== "") {
            moveMainLoopbackProcess.command = [
                "python3",
                "-c",
                "import subprocess, sys\ntarget = sys.argv[1]\nout = subprocess.check_output(['pactl', 'list', 'sink-inputs'], text=True)\ncur_id = None\nfor line in out.splitlines():\n s = line.strip()\n if s.startswith('Sink Input #'): cur_id = s.split('#', 1)[1]\n elif cur_id and ('ei_main_sink.output' in s or 'Main Audio' in s):\n  subprocess.run(['pactl', 'move-sink-input', cur_id, target], check=False)\n  break",
                root.hwSinkName
            ];
            moveMainLoopbackProcess.running = true;
        }
    }

    Connections {
        target: root.hwSink
        function onReadyChanged() { root.ensureHwSinkPassThrough(); }
    }

    Connections {
        target: root.hwSink ? root.hwSink.audio : null
        function onVolumesChanged() { root.ensureHwSinkPassThrough(); }
        function onMutedChanged() { root.ensureHwSinkPassThrough(); }
    }

    Process {
        id: moveMainLoopbackProcess
        running: false
    }

    function setVolume(val) {
        if (ready && Pipewire.defaultAudioSink.audio) {
            Pipewire.defaultAudioSink.audio.volume = Math.max(0.0, Math.min(1.0, val));
        }
    }

    function changeVolume(delta) {
        if (ready && Pipewire.defaultAudioSink.audio) {
            let current = Pipewire.defaultAudioSink.audio.volume;
            setVolume(current + delta);
        }
    }

    function setMuted(val) {
        if (ready && Pipewire.defaultAudioSink.audio) {
            Pipewire.defaultAudioSink.audio.muted = Boolean(val);
        }
    }

    function toggleMute() {
        setMuted(!muted);
    }

    function setMicVolume(val) {
        if (micReady && Pipewire.defaultAudioSource.audio) {
            Pipewire.defaultAudioSource.audio.volume = Math.max(0.0, Math.min(1.0, val));
        }
    }

    function changeMicVolume(delta) {
        if (micReady && Pipewire.defaultAudioSource.audio) {
            let current = Pipewire.defaultAudioSource.audio.volume;
            setMicVolume(current + delta);
        }
    }

    function toggleMicMute() {
        if (micReady && Pipewire.defaultAudioSource.audio) {
            Pipewire.defaultAudioSource.audio.muted = !Pipewire.defaultAudioSource.audio.muted;
        }
    }
}
