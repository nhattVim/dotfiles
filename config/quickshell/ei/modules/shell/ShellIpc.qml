import QtQuick
import Quickshell
import Quickshell.Io
import "../../services"

Item {
    id: root

    IpcHandler {
        target: "ei"

        function launcher(): void {
            LauncherService.buildIndex();
            OverlayService.toggleOverlay("launcher");
        }

        function clipboard(): void {
            ClipboardService.refresh();
            OverlayService.toggleOverlay("clipboard");
        }

        function wallpaper(): void {
            WallpaperService.refresh();
            OverlayService.toggleOverlay("wallpaper");
        }

        function dashboard(): void {
            OverlayService.toggleDashboard();
        }

        function music(): void {
            OverlayService.toggleMusic();
        }

        function toggleBar(): void {
            OverlayService.toggleBar();
        }

        function powerMenu(): void {
            OverlayService.togglePowerMenu();
        }

        function close(): void {
            OverlayService.closeAll();
        }

        function nextWallpaper(): void {
            WallpaperService.nextWallpaper();
        }

        function previousWallpaper(): void {
            WallpaperService.previousWallpaper();
        }

        function randomWallpaper(): void {
            WallpaperService.randomWallpaper();
        }

        function setWallpaper(path: string): void {
            WallpaperService.setWallpaperByPath(path);
        }

        function setWallpaperIndex(index: int): void {
            WallpaperService.setWallpaperByIndex(index);
        }

        function volumeUp(): void {
            if (OverlayService.activeOverlay === "music") {
                MusicMenuService.changeVolume(0.05);
            } else {
                AudioService.changeVolume(0.05);
            }
        }

        function volumeDown(): void {
            if (OverlayService.activeOverlay === "music") {
                MusicMenuService.changeVolume(-0.05);
            } else {
                AudioService.changeVolume(-0.05);
            }
        }

        function volumeMute(): void {
            const nextMuted = AudioService.ready ? !AudioService.muted : !MusicMenuService.muted;
            AudioService.setMuted(nextMuted);
            MusicMenuService.setMuted(nextMuted);
        }

        function micMute(): void {
            AudioService.toggleMicMute();
        }

        function brightnessUp(): void {
            BrightnessService.changeBrightness(0.05, null);
        }

        function brightnessDown(): void {
            BrightnessService.changeBrightness(-0.05, null);
        }

        function screenshot(): void {
            ScreenshotService.captureRegion();
        }

        function screenshotScreen(): void {
            ScreenshotService.captureScreen();
        }

        function screenrecord(): void {
            ScreenRecorderService.toggle();
        }

        function lock(): void {
            LockscreenService.lock();
        }
    }
}
