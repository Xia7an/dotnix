// グリッドで使うウィンドウのカード: プレビューと、アプリのアイコン + タイトルの 1 行。
// model.mjs はアプリ名とタイトルの 2 行分 (38) を下に確保しているが、ここでは 1 行にしてプレビューを広げる。
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets

Item {
    id: card
    required property HyprlandToplevel toplevel
    property bool selected: false
    property real uiScale: 1

    readonly property string appClass: toplevel?.lastIpcObject?.class ?? ""
    readonly property var entry: appClass ? DesktopEntries.heuristicLookup(appClass) : null
    // デスクトップエントリが無ければクラス名を整える (com.mitchellh.ghostty → Ghostty、google-chrome → Google Chrome)。
    readonly property string appName: entry?.name ?? appClass.split(".").pop().split(/[-_]/)
        .filter(w => w).map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(" ")
    // アイコンテーマに無いものは "" (市松模様の「画像なし」を出さないよう、見つかったものだけ使う)。
    readonly property string iconSource: Quickshell.iconPath(entry?.icon ?? "", true)
        || Quickshell.iconPath(appClass, true) || Quickshell.iconPath(appClass.toLowerCase(), true)
        || Quickshell.iconPath("application-x-executable", true)

    // 選んだカードは少し浮かせる (拡大と、アクセント色の影)。
    scale: selected ? 1.025 : 1
    z: selected ? 1 : 0
    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

    RectangularShadow {
        anchors.fill: body
        radius: body.radius
        blur: 18 * card.uiScale
        spread: 0
        offset.y: 4 * card.uiScale
        color: Qt.alpha(Theme.primary, Theme.dark ? 0.35 : 0.45)
        opacity: card.selected ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 140 } }
    }

    Rectangle {
        id: body
        anchors.fill: parent
        radius: Theme.cardRadius * card.uiScale
        color: card.selected ? Theme.cardSelected : Theme.card
        border.width: (card.selected ? 2 : 1) * card.uiScale
        border.color: card.selected ? Theme.primary : Theme.cardBorder
        Behavior on color { ColorAnimation { duration: 140 } }
        Behavior on border.color { ColorAnimation { duration: 140 } }
    }

    Item {
        id: previewArea
        x: 8 * card.uiScale
        y: 7 * card.uiScale
        width: card.width - 16 * card.uiScale
        height: Math.max(1, card.height - 34 * card.uiScale)

        // 別のワークスペースのウィンドウも、最後に描画された内容を取得できる。
        // 初めて表示されたときに 1 回だけ取得し、スクロールで隠れても破棄しない
        // (captureSource を外すと、再表示のたびに取り直してちらつく)。
        property bool shown: false
        Component.onCompleted: if (card.visible) shown = true
        Connections {
            target: card
            function onVisibleChanged() { if (card.visible) previewArea.shown = true; }
        }

        // プレビューが取れないときは、アイコンを角丸のタイルに載せる。
        Rectangle {
            anchors.fill: parent
            visible: !preview.hasContent
            radius: Theme.previewRadius * card.uiScale
            color: Theme.placeholder
            IconImage {
                visible: card.iconSource !== ""
                anchors.centerIn: parent
                implicitSize: Math.min(56 * card.uiScale, parent.height * 0.6)
                source: card.iconSource
            }
            // アイコンも無ければ、アプリ名の頭文字
            Text {
                visible: card.iconSource === ""
                anchors.centerIn: parent
                text: card.appName.charAt(0)
                color: Theme.dim
                font.family: Theme.fontFamily
                font.pixelSize: Math.min(40 * card.uiScale, parent.height * 0.5)
                font.weight: Font.Bold
            }
        }

        // プレビューの角を丸める。
        ClippingRectangle {
            anchors.centerIn: parent
            width: preview.implicitWidth
            height: preview.implicitHeight
            radius: Theme.previewRadius * card.uiScale
            color: "transparent"
            ScreencopyView {
                id: preview
                anchors.fill: parent
                captureSource: previewArea.shown ? (card.toplevel?.wayland ?? null) : null
                live: false
                constraintSize: Qt.size(previewArea.width, previewArea.height)
            }
        }
    }

    // アプリのアイコンとタイトル (1 行)
    Row {
        x: 10 * card.uiScale
        y: card.height - 24 * card.uiScale
        width: card.width - 20 * card.uiScale
        height: 18 * card.uiScale
        spacing: 6 * card.uiScale
        IconImage {
            id: appIcon
            visible: card.iconSource !== ""
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: 14 * card.uiScale
            source: card.iconSource
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - (appIcon.visible ? 20 * card.uiScale : 0)
            text: (card.toplevel?.title ?? "").replace(/\s+/g, " ") || card.appName
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 13 * card.uiScale
            font.weight: card.selected ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
        }
    }
}
