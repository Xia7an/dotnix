// Option+Tab: ワークスペース別のウィンドウグリッド (Hammerspoon 版 aerospace-window-grid の移植)。
//   h/l・左右: 同じワークスペース内の前後のウィンドウ    j/k・上下: 下/上のワークスペース
//   Option を離す: 選んだウィンドウにフォーカス (隠れていれば、そのワークスペースを元のモニタに表示)
//   Esc・外側のクリック: 何も変えずに閉じる
// マウスの戻るボタン (mouse:278) を押している間も開く。
//   カーソル: その位置のウィンドウを選ぶ    縦ホイール: 行のスクロール    横ホイール: カーソルの行の横スクロール
//   戻るボタンを離す: カーソルの位置のウィンドウ (無ければ選んでいるウィンドウ) にフォーカス
//   カードのクリック: そのウィンドウにフォーカス (キーボードで開いたときも同じ)
// 状態とレイアウトは model.mjs (tests/aerogrid-model-test.mjs でテスト)。
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "model.mjs" as Model

Scope {
    id: root

    property var session: null
    property int revision: 0 // session (ただの JS オブジェクト) を変えたら増やし、表示を更新する
    // Repeater のモデル。セッション中は変えない: 移動のたびに作り直すと全カードが作り直され、
    // プレビュー (ScreencopyView) を取り直す間ちらついたり真っ暗になったりする。
    property var cards: []
    property var rows: []
    property ShellScreen targetScreen: Quickshell.screens[0]
    // 選択の移動やスクロールを滑らかに動かす。開いた直後の配置 (0 からの移動) は動かさない。
    property bool animate: false

    GlobalShortcut {
        appid: "aerogrid"
        name: "grid"
        description: "Window grid (Option+Tab)"
        // 表示中の Tab の押し直しや自動リピートでは何もしない。
        onPressed: if (!root.session) root.open(false)
    }

    // マウスの戻るボタン。Hyprland の global は押したときと離したときの両方を送る。
    GlobalShortcut {
        appid: "aerogrid"
        name: "mouse-grid"
        description: "Window grid while the mouse back button is held"
        onPressed: if (!root.session) root.open(true)
        onReleased: if (root.session && root.mouseMode) root.finishAtPointer()
    }

    // マウスの戻るボタンで開いたか (離したときに確定する)。
    property bool mouseMode: false
    // カーソルで選択するか。キーボードで開いたときは、一覧がカーソルの下に現れただけで初期選択が
    // 変わらないよう、カーソルが動くかホイールを回すまで選ばない。
    property bool pointerActive: false
    property var pointerStart: null // 最初に受け取ったカーソル位置 (ウィンドウ座標)
    property real wheelX: 0 // ホイールの回転量の端数 (タッチパッドの細かい量を 120 で 1 段にまとめる)
    property real wheelY: 0

    // ポップアップ内の (x, y) にあるカードを選ぶ。
    function selectAt(x, y) {
        const hit = session ? Model.cardAt(session, x, y) : null;
        if (hit && Model.select(session, hit.rowIndex, hit.index))
            revision++;
        return hit !== null;
    }

    // カーソルが動いたとき。scenePos はウィンドウ座標 (開くときの拡大アニメーションの影響を受けない)。
    function pointerMoved(x, y, scenePos) {
        if (!session)
            return;
        if (!pointerActive) {
            if (!pointerStart) {
                pointerStart = scenePos;
                if (!mouseMode)
                    return;
            } else if (Math.hypot(scenePos.x - pointerStart.x, scenePos.y - pointerStart.y) < 4) {
                return;
            }
            pointerActive = true;
        }
        selectAt(x, y);
    }

    // ホイール: 縦は行、横はカーソルの行 (行の外なら選んでいる行) をスクロールする。
    function scrollByWheel(event) {
        const s = session;
        if (!s)
            return;
        wheelY += event.angleDelta.y;
        wheelX += event.angleDelta.x;
        let changed = false;
        // angleDelta は上・左へ回すと正。
        while (Math.abs(wheelY) >= 120) {
            const step = wheelY > 0 ? -1 : 1;
            wheelY += step * 120;
            changed = Model.scrollRows(s, step) || changed;
        }
        const rowIndex = Model.rowAt(s, event.y);
        while (Math.abs(wheelX) >= 120) {
            const step = wheelX > 0 ? -1 : 1;
            wheelX += step * 120;
            changed = Model.scrollRow(s, rowIndex >= 0 ? rowIndex : s.selectedRow, step) || changed;
        }
        if (!changed)
            return;
        // 中身がカーソルの下で動いたので、カーソルの位置のカードを選び直す。
        pointerActive = true;
        selectAt(event.x, event.y);
        revision++;
    }

    // 戻るボタンを離したとき: カーソルの位置のウィンドウ (無ければ選んでいるウィンドウ) にフォーカスする。
    function finishAtPointer() {
        if (pointer.containsMouse)
            selectAt(pointer.mouseX, pointer.mouseY);
        finish(true);
    }

    function open(viaMouse) {
        const monitor = Hyprland.focusedMonitor;
        const screen = Quickshell.screens.find(s => s.name === monitor?.name) ?? Quickshell.screens[0];
        const windows = Hyprland.toplevels.values
            .filter(t => t.workspace?.name && !t.workspace.name.startsWith("special"))
            .map(t => ({ id: parseInt(t.address, 16), workspace: t.workspace.name, toplevel: t }));
        const active = Hyprland.activeToplevel;
        const s = Model.buildSession(windows, active ? parseInt(active.address, 16) : undefined);
        if (s.rows.length === 0)
            return;
        Model.layout(s, { x: 0, y: 0, width: screen.width, height: screen.height });
        Hyprland.refreshToplevels(); // アプリ名 (class) を最新にする
        targetScreen = screen;
        mouseMode = viaMouse;
        pointerActive = false;
        pointerStart = null;
        wheelX = 0;
        wheelY = 0;
        cards = Model.allCards(s);
        rows = s.rows.map((row, rowIndex) => ({ rowIndex }));
        session = s;
        revision++;
        hideWindow.stop();
        windowShown = true;
        Qt.callLater(() => { if (root.session) root.animate = true; });
    }

    function move(direction) {
        Model.move(session, direction);
        revision++;
    }

    function finish(commit) {
        const s = session;
        if (!s)
            return;
        animate = false;
        session = null;
        revision++;
        cards = [];
        rows = [];
        const target = commit ? Model.selectedWindow(s) : null;
        // グリッド (キーボードを独占するレイヤー) が表示中だと Hyprland はフォーカスの移動を拒否するので、
        // レイヤーが閉じてから (closelayer イベント) 移す。イベントを取り逃したときは Timer で移す。
        pendingFocus = target ? target.toplevel.address : "";
        if (pendingFocus)
            focusFallback.restart();
        // カードは Repeater が後で (DeferredDelete) 破棄する。ウィンドウを同時に隠すと、破棄のときに
        // 隠したウィンドウの描画ノードを片付けようとして Quickshell が落ちる (プレビューの角を丸める
        // ClippingRectangle のレイヤーで起きる)。中身は上で消えているので、破棄を待ってから隠す。
        hideWindow.restart();
    }

    // PanelWindow を表示するか。session とは別に持ち、閉じるときは hideWindow で少し遅らせて隠す。
    property bool windowShown: false

    Timer {
        id: hideWindow
        interval: 100
        onTriggered: root.windowShown = false
    }

    property string pendingFocus: ""

    function focusPending() {
        const address = pendingFocus;
        pendingFocus = "";
        focusFallback.stop();
        if (!address)
            return;
        Hyprland.dispatch(`focuswindow address:0x${address}`);
        // focuswindow は (フルスクリーン時を除き) floating ウィンドウを前面に出さない。
        // すべて floating なので、同じワークスペース内では選んだウィンドウが後ろに隠れたままになる。
        Hyprland.dispatch(`alterzorder top,address:0x${address}`);
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "closelayer" && event.data === "aerogrid-grid")
                root.focusPending();
        }
    }

    Timer {
        id: focusFallback
        interval: 400 // hideWindow (100ms) で閉じてから
        onTriggered: root.focusPending()
    }

    PanelWindow {
        id: window
        visible: root.windowShown
        screen: root.targetScreen
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        WlrLayershell.namespace: "aerogrid-grid"

        onVisibleChanged: if (visible) {
            keys.forceActiveFocus();
            openAnimation.restart();
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.finish(false)
        }

        Item {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                const directions = {
                    [Qt.Key_H]: "left", [Qt.Key_Left]: "left",
                    [Qt.Key_J]: "down", [Qt.Key_Down]: "down",
                    [Qt.Key_K]: "up", [Qt.Key_Up]: "up",
                    [Qt.Key_L]: "right", [Qt.Key_Right]: "right",
                };
                if (event.key === Qt.Key_Escape)
                    root.finish(false);
                else if (directions[event.key] && root.session)
                    root.move(directions[event.key]);
                event.accepted = true;
            }
            // Option (Alt) を離したら確定する。
            Keys.onReleased: event => {
                if (event.key === Qt.Key_Alt || event.key === Qt.Key_AltGr)
                    root.finish(true);
                event.accepted = true;
            }
        }

        // 画面全体を少し暗くして、グリッドに目が行くようにする。
        Rectangle {
            id: backdrop
            visible: root.session !== null
            anchors.fill: parent
            color: Theme.backdrop
        }

        Item {
            id: stage
            // revision ごとに新しいオブジェクトにして、参照しているバインディングを確実に更新する。
            readonly property var s: { root.revision; return root.session ? Object.assign({}, root.session) : null; }
            visible: s !== null
            x: s?.x ?? 0
            y: s?.y ?? 0
            width: s?.width ?? 0
            height: s?.height ?? 0

            // 開くときに、ふわっと拡大しながら出す。
            ParallelAnimation {
                id: openAnimation
                NumberAnimation { target: stage; property: "scale"; from: 0.96; to: 1; duration: 200; easing.type: Easing.OutCubic }
                NumberAnimation { target: stage; property: "opacity"; from: 0; to: 1; duration: 140; easing.type: Easing.OutCubic }
                NumberAnimation { target: backdrop; property: "opacity"; from: 0; to: 1; duration: 200; easing.type: Easing.OutCubic }
            }

            RectangularShadow {
                anchors.fill: popup
                radius: popup.radius
                blur: 48
                offset.y: 14
                color: Qt.alpha(Theme.shadow, Theme.dark ? 0.5 : 0.22)
            }

            Rectangle {
                id: popup
                readonly property var s: stage.s
                anchors.fill: parent
                radius: Theme.popupRadius
                color: Theme.popup
                border.width: 1
                border.color: Theme.popupBorder

                // 一覧の中のクリックでは閉じない (カードのクリックはそのウィンドウにフォーカス)。
                // 座標はポップアップ内で、model.mjs の座標と同じ。
                MouseArea {
                    id: pointer
                    anchors.fill: parent
                    hoverEnabled: true
                    onPositionChanged: mouse => root.pointerMoved(mouse.x, mouse.y, pointer.mapToItem(null, mouse.x, mouse.y))
                    onWheel: event => root.scrollByWheel(event)
                    onClicked: mouse => {
                        if (root.selectAt(mouse.x, mouse.y))
                            root.finish(true);
                    }
                }

                // 見出し
                Text {
                    x: popup.s?.text.title.x ?? 0
                    y: popup.s?.text.title.y ?? 0
                    height: popup.s?.text.title.height ?? 0
                    verticalAlignment: Text.AlignVCenter
                    text: "ウィンドウ"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 18
                    font.weight: Font.Bold
                }

                // 選んでいる行の帯
                Rectangle {
                    readonly property var st: popup.s ? Model.rowState(popup.s, popup.s.selectedRow) : null
                    visible: st !== null
                    x: 10
                    width: popup.width - 20
                    y: (st?.y ?? 0) - (popup.s?.gap ?? 0) / 2
                    height: popup.s?.rowHeight ?? 0
                    radius: Theme.cardRadius + 4
                    color: Theme.selectedRow
                    Behavior on y { enabled: root.animate; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                }

                // 行見出し: ワークスペース名のバッジと、横スクロールの矢印 (隠れたウィンドウがある向き)。
                // 縦スクロールで出入りする行が枠の外にはみ出さないよう、行の範囲で切り取る。
                Item {
                    id: labelArea
                    y: (popup.s?.rowsTop ?? 0) - (popup.s?.gap ?? 0) / 2
                    width: (popup.s?.cardsLeft ?? 0) - (popup.s?.gap ?? 0) / 2
                    height: (popup.s?.visibleRows ?? 0) * (popup.s?.rowHeight ?? 0)
                    clip: true

                    Repeater {
                        model: root.rows
                        Item {
                            id: rowLabel
                            required property var modelData
                            // popup.s は revision ごとに変わるので、row.first などの変化もここで拾える。
                            readonly property var row: popup.s?.rows[modelData.rowIndex] ?? null
                            readonly property var st: popup.s ? Model.rowState(popup.s, modelData.rowIndex) : null
                            readonly property bool selected: modelData.rowIndex === popup.s?.selectedRow
                            readonly property bool scrollable: (row?.windows.length ?? 0) > (popup.s?.columns ?? 0)
                            opacity: (st?.visible ?? false) && row !== null ? 1 : 0
                            visible: opacity > 0
                            y: (st?.y ?? 0) - labelArea.y
                            Behavior on y { enabled: root.animate; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            Behavior on opacity { enabled: root.animate; NumberAnimation { duration: 140 } }

                            Rectangle {
                                x: popup.s?.rowText.name.x ?? 0
                                y: popup.s?.rowText.name.y ?? 0
                                height: popup.s?.rowText.name.height ?? 0
                                width: Math.min(popup.s?.rowText.name.width ?? 0, Math.max(height, nameText.implicitWidth + 20))
                                radius: height / 2
                                color: rowLabel.selected ? Theme.primary : Theme.keycap
                                Behavior on color { ColorAnimation { duration: 140 } }
                                Text {
                                    id: nameText
                                    anchors.centerIn: parent
                                    width: Math.min(implicitWidth, parent.width - 12)
                                    text: rowLabel.row?.name ?? ""
                                    color: rowLabel.selected ? Theme.textOnPrimary : Theme.dim
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 14
                                    font.weight: Font.DemiBold
                                    elide: Text.ElideRight
                                }
                            }
                            Row {
                                visible: rowLabel.scrollable
                                x: (popup.s?.rowText.range.x ?? 0) + 2
                                y: popup.s?.rowText.range.y ?? 0
                                height: popup.s?.rowText.range.height ?? 0
                                spacing: 8
                                Repeater {
                                    model: [
                                        { glyph: "‹", on: (rowLabel.row?.first ?? 0) > 0 },
                                        { glyph: "›", on: (rowLabel.st?.last ?? 0) < (rowLabel.row?.windows.length ?? 0) - 1 },
                                    ]
                                    Text {
                                        required property var modelData
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.glyph
                                        color: rowLabel.selected ? Theme.primary : Theme.dim
                                        opacity: modelData.on ? 1 : 0.25
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 18
                                        font.weight: Font.Bold
                                    }
                                }
                            }
                        }
                    }
                }

                // カードはセッション中ずっと同じもの (root.cards) を使い、位置・表示・選択だけ更新する。
                // スクロールでカードが滑って出入りするので、カードの範囲で切り取る。
                Item {
                    id: cardArea
                    x: (popup.s?.cardsLeft ?? 0) - (popup.s?.gap ?? 0) / 2
                    y: labelArea.y
                    width: (popup.s?.columns ?? 0) * ((popup.s?.cardWidth ?? 0) + (popup.s?.gap ?? 0))
                    height: labelArea.height
                    clip: true

                    Repeater {
                        model: root.cards
                        WindowCard {
                            required property var modelData
                            readonly property var st: popup.s ? Model.cardState(popup.s, modelData.rowIndex, modelData.index) : null
                            toplevel: modelData.window.toplevel
                            opacity: (st?.visible ?? false) ? 1 : 0
                            visible: opacity > 0
                            selected: st?.selected ?? false
                            x: (st?.x ?? 0) - cardArea.x
                            y: (st?.y ?? 0) - cardArea.y
                            width: popup.s?.cardWidth ?? 0
                            height: popup.s?.cardHeight ?? 0
                            Behavior on x { enabled: root.animate; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            Behavior on y { enabled: root.animate; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            Behavior on opacity { enabled: root.animate; NumberAnimation { duration: 140 } }
                        }
                    }
                }

                // フッター: 区切り線、キー操作の案内、縦スクロールの範囲
                Rectangle {
                    x: 24
                    width: popup.width - 48
                    y: (popup.s?.text.hint1.y ?? 0) - (popup.s?.gap ?? 0) / 2 - 1
                    height: 1
                    color: Theme.popupBorder
                }
                Row {
                    x: popup.s?.text.hint1.x ?? 0
                    y: popup.s?.text.hint1.y ?? 0
                    height: popup.s?.text.hint1.height ?? 0
                    spacing: 5
                    Key { label: "h" }
                    Key { label: "l" }
                    Caption { text: "ウィンドウ" }
                    Item { width: 12; height: 1 }
                    Key { label: "j" }
                    Key { label: "k" }
                    Caption { text: "ワークスペース" }
                }
                Row {
                    x: popup.s?.text.hint2.x ?? 0
                    y: popup.s?.text.hint2.y ?? 0
                    height: popup.s?.text.hint2.height ?? 0
                    spacing: 5
                    Key { label: root.mouseMode ? "戻る" : "⌥" }
                    Caption { text: "離して確定" }
                    Item { width: 12; height: 1 }
                    Key { label: "Esc" }
                    Caption { text: "取消" }
                }
                Caption {
                    readonly property int last: popup.s ? Model.lastVisibleRow(popup.s) : 0
                    visible: popup.s ? popup.s.rows.length > popup.s.visibleRows : false
                    x: popup.s?.text.range.x ?? 0
                    y: popup.s?.text.range.y ?? 0
                    width: popup.s?.text.range.width ?? 0
                    height: popup.s?.text.range.height ?? 0
                    horizontalAlignment: Text.AlignRight
                    text: popup.s ? `${popup.s.firstRow > 0 ? "↑ " : ""}${popup.s.firstRow + 1}–${last + 1} / ${popup.s.rows.length}`
                        + `${last < popup.s.rows.length - 1 ? " ↓" : ""}` : ""
                }
            }
        }
    }

    // キーキャップ風の小さな角丸
    component Key: Rectangle {
        property alias label: keyText.text
        y: ((parent?.height ?? height) - height) / 2
        implicitWidth: Math.max(20, keyText.implicitWidth + 12)
        implicitHeight: 20
        radius: 6
        color: Theme.keycap
        border.width: 1
        border.color: Theme.outlineVariant
        Text {
            id: keyText
            anchors.centerIn: parent
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }
    }

    component Caption: Text {
        y: ((parent?.height ?? height) - height) / 2
        color: Theme.dim
        font.family: Theme.fontFamily
        font.pixelSize: 12
    }
}
