// 配色・フォント・角丸。配色は noctalia のパレットに合わせる:
// noctalia がパレットの変わるたびに (壁紙・ライト/ダークの切り替えなど) テンプレート
// config/noctalia/templates/aerogrid.json を ~/.cache/aerogrid-colors.json に書き出し、ここで監視して読み込む。
// ファイルが無いうちは、下の既定値 (noctalia の既定に近いダークの配色) を使う。
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: theme

    // noctalia の [shell].font_family と同じ (config/noctalia/config.toml)。
    readonly property string fontFamily: "Noto Sans CJK JP"

    readonly property real popupRadius: 22
    readonly property real cardRadius: 14
    readonly property real previewRadius: 9

    readonly property bool dark: palette.mode !== "light"

    // Material の配色 (noctalia のトークン名)
    readonly property color primary: palette.primary
    readonly property color textOnPrimary: palette.textOnPrimary
    readonly property color surface: palette.surface
    readonly property color textOnSurface: palette.textOnSurface
    readonly property color textOnSurfaceVariant: palette.textOnSurfaceVariant
    readonly property color surfaceContainerLow: palette.surfaceContainerLow
    readonly property color surfaceContainer: palette.surfaceContainer
    readonly property color surfaceContainerHigh: palette.surfaceContainerHigh
    readonly property color surfaceContainerHighest: palette.surfaceContainerHighest
    readonly property color outline: palette.outline
    readonly property color outlineVariant: palette.outlineVariant
    readonly property color shadow: palette.shadow
    readonly property color scrim: palette.scrim

    // グリッドでの使い分け
    readonly property color popup: Qt.alpha(surface, 0.92) // 下は Hyprland の layerrule でぼかす
    readonly property color popupBorder: Qt.alpha(outlineVariant, 0.7)
    readonly property color backdrop: Qt.alpha(scrim, dark ? 0.28 : 0.16)
    readonly property color card: surfaceContainer
    readonly property color cardSelected: Qt.tint(surfaceContainerHigh, Qt.alpha(primary, 0.16))
    readonly property color cardBorder: outlineVariant
    readonly property color selectedRow: Qt.alpha(primary, dark ? 0.07 : 0.09)
    readonly property color placeholder: surfaceContainerHighest
    readonly property color keycap: surfaceContainerHighest
    readonly property color text: textOnSurface
    readonly property color dim: textOnSurfaceVariant

    Timer {
        id: retry
        interval: 5000
        onTriggered: colorsFile.reload()
    }

    FileView {
        path: `${Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache"}/aerogrid-colors.json`
        blockLoading: true // 最初のグリッドから正しい配色で出す
        watchChanges: true
        onFileChanged: reload()
        // noctalia がまだ書き出していないときは、少し待って読み直す (無いファイルは監視できない)。
        id: colorsFile
        onLoadFailed: retry.restart()

        JsonAdapter {
            id: palette
            property string mode: "dark"
            property string primary: "#c6bfff"
            property string textOnPrimary: "#2e295f"
            property string surface: "#141318"
            property string textOnSurface: "#e5e1e9"
            property string textOnSurfaceVariant: "#c9c5d0"
            property string surfaceContainerLow: "#1c1b20"
            property string surfaceContainer: "#201f25"
            property string surfaceContainerHigh: "#2a292f"
            property string surfaceContainerHighest: "#35343a"
            property string outline: "#928f99"
            property string outlineVariant: "#47464f"
            property string shadow: "#000000"
            property string scrim: "#000000"
        }
    }
}
