import QtQuick
import QtQuick.Layouts
import qs.sdk
import qs.reusables
import "Options.js" as Options
import "Icons.js" as Icons

// Every option of the player. The Settings window, the plugin list and the player itself all show this.
Column {
    id: root

    property var plugin: null
    readonly property var main: plugin.main
    readonly property var look: main.look
    property bool preview: true
    property string section: "looks"
    readonly property var chosen: Options.sections.find(s => s.id === section)

    function say(key) { return plugin.t(key, ""); }

    spacing: plugin.s(12)

    // The preview moves like the player, so it counts as something that watches the music
    property bool _watching: false
    readonly property bool _wanted: preview && visible
    on_WantedChanged: _watch()
    Component.onCompleted: _watch()
    Component.onDestruction: if (_watching) main.watchers--
    function _watch() {
        if (_wanted === _watching) return;
        _watching = _wanted;
        main.watchers += _wanted ? 1 : -1;
        if (_wanted) main.start();
    }

    component Swatch: Item {
        id: swatch
        property color tone: root.look.accent
        property bool on: false
        property var form: [8, 0.07]
        property string glyph: ""
        signal clicked()
        width: root.plugin.s(34)
        height: width
        scale: tap.pressed ? 0.88 : tap.containsMouse ? 1.12 : 1
        Behavior on scale { NumberAnimation { duration: root.look.ms(300); easing.type: Easing.OutBack; easing.overshoot: root.look.over(2.2) } }

        Cookie {
            anchors.fill: parent
            visible: swatch.on
            color: Qt.alpha(root.look.accentText, 0.9)
            form: swatch.form
            rotation: swatch.form[1] < 0 ? 0 : 20       // the straight square stays straight
        }
        Cookie {
            anchors.centerIn: parent
            width: parent.width * (swatch.on ? 0.76 : 0.9)
            height: width
            color: swatch.tone
            form: swatch.form
            rotation: swatch.form[1] < 0 ? 0 : swatch.on ? 200 : 20
            Behavior on rotation { NumberAnimation { duration: root.look.ms(700); easing.type: Easing.OutBack } }
        }
        PluginIcon {
            anchors.centerIn: parent
            text: swatch.glyph
            color: root.look.light(swatch.tone) > 0.5 ? "#15151b" : "#ffffff"
            font.pixelSize: root.look.f(14)
        }
        MouseArea {
            id: tap
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: swatch.clicked()
        }
    }

    // What the settings do, live

    Loader {
        width: parent.width
        active: root.preview
        visible: active
        sourceComponent: Card {
            height: root.plugin.s(190)
            plugin: root.plugin
            baseColor: root.look.panel

            Backdrop {
                anchors.fill: parent
                radius: parent.radius
                plugin: root.plugin
                live: root._wanted
            }
            SoundLine {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: parent.height * 0.5
                plugin: root.plugin
                live: root._wanted
            }
            Splats {
                anchors.fill: parent
                radius: parent.radius
                plugin: root.plugin
                live: root._wanted
            }
            RowLayout {
                anchors.fill: parent
                anchors.margins: root.plugin.s(10)
                anchors.rightMargin: root.plugin.s(24)
                spacing: root.plugin.s(16)

                BigCover {
                    Layout.preferredWidth: root.plugin.s(174)
                    Layout.preferredHeight: root.plugin.s(174)
                    plugin: root.plugin
                    live: root._wanted
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: root.plugin.s(3)
                    PluginText {
                        Layout.fillWidth: true
                        Layout.rightMargin: root.plugin.s(60)
                        text: root.main.current ? root.main.current.title : root.plugin.t("name", "Music player")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.pixelSize: root.look.f(20)
                        font.weight: Font.Black
                    }
                    PluginText {
                        Layout.fillWidth: true
                        text: root.main.current ? root.main.current.artist : root.plugin.t("preview_more", "Play a song to see everything move")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: root.look.sub
                        font.pixelSize: root.look.f(13)
                    }
                    SeekBar {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.plugin.s(26)
                        plugin: root.plugin
                        live: root._wanted
                    }
                    Row {
                        spacing: root.plugin.s(8)
                        RoundButton { plugin: root.plugin; icon: Icons.previous; nudge: -1; onClicked: root.main.previous() }
                        PlayButton {
                            width: root.plugin.s(42)
                            height: width
                            anchors.verticalCenter: parent.verticalCenter
                            plugin: root.plugin
                            playing: root.main.playing
                            kick: root.main.kick
                            onClicked: root.main.toggle()
                        }
                        RoundButton { plugin: root.plugin; icon: Icons.next; nudge: 1; onClicked: root.main.next() }
                    }
                }
            }
        }
    }

    Flow {
        width: parent.width
        spacing: root.plugin.s(7)
        Repeater {
            model: Options.sections
            Chip {
                required property var modelData
                plugin: root.plugin
                on: root.section === modelData.id
                icon: Icons.code(modelData.icon)
                text: root.say("sec_" + modelData.id)
                onClicked: root.section = modelData.id
            }
        }
    }

    // Complete looks

    Column {
        width: parent.width
        visible: root.section === "looks"
        spacing: root.plugin.s(10)

        Grid {
            id: looks
            width: parent.width
            columns: Math.max(2, Math.floor(width / root.plugin.s(134)))
            spacing: root.plugin.s(8)
            Repeater {
                model: Options.looks
                Card {
                    id: lookCard
                    required property var modelData
                    required property int index
                    readonly property bool on: root.look.look === modelData.id
                    readonly property color tone: {
                        const wanted = String(modelData.values.accent || "theme");
                        if (wanted.charAt(0) === "#") return wanted;
                        return wanted === "cover" ? root.look.second : root.look.theme[wanted] || root.look.theme.mauve;
                    }
                    width: (looks.width - (looks.columns - 1) * looks.spacing) / looks.columns
                    height: root.plugin.s(92)
                    plugin: root.plugin
                    baseColor: on ? root.look.chosen : lookArea.containsMouse ? root.look.surface1 : root.look.surface0
                    scale: lookArea.pressed ? 0.95 : 1
                    Behavior on scale { NumberAnimation { duration: root.look.ms(280); easing.type: Easing.OutBack } }

                    Cookie {
                        id: badge
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: root.plugin.s(9)
                        width: root.plugin.s(48)
                        height: width
                        color: lookCard.tone
                        form: lookCard.modelData.form
                        rotation: lookArea.containsMouse || lookCard.on ? 90 : 0
                        scale: lookArea.containsMouse ? 1.12 : 1
                        Behavior on rotation { NumberAnimation { duration: root.look.ms(900); easing.type: Easing.OutBack } }
                        Behavior on scale { NumberAnimation { duration: root.look.ms(300); easing.type: Easing.OutBack } }
                    }
                    PluginIcon {
                        anchors.centerIn: badge
                        text: lookCard.on ? Icons.check : Icons.note
                        color: root.look.light(lookCard.tone) > 0.5 ? "#15151b" : "#ffffff"
                        font.pixelSize: root.look.f(20)
                    }
                    PluginText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: root.plugin.s(8)
                        text: root.say("look_" + lookCard.modelData.id)
                        font.pixelSize: root.look.f(12.5)
                        font.weight: Font.Black
                    }
                    MouseArea {
                        id: lookArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.look.wear(lookCard.modelData.id)
                    }
                }
            }
        }
        RowLayout {
            width: parent.width
            spacing: root.plugin.s(10)
            WideButton {
                id: dice
                owner: root.plugin
                accent: true
                icon: Icons.dice
                text: root.say("surprise")
                onClicked: root.look.surprise()
            }
            PluginText {
                Layout.fillWidth: true
                text: root.say("looks_more")
                wrapMode: Text.Wrap
                color: root.look.sub
                font.pixelSize: root.look.f(11.5)
            }
        }
    }

    Loader {
        width: parent.width
        active: root.section === "jellyfin"
        visible: active && item !== null && item.wanted
        sourceComponent: ServerCard { plugin: root.plugin }
    }

    // One section

    Repeater {
        model: root.chosen ? root.chosen.options : []

        Card {
            id: row
            required property var modelData
            required property int index
            readonly property var option: modelData
            readonly property var value: root.look.all[option.key]
            readonly property bool below: option.type === "pick" || option.type === "colour" || option.type === "shape" || option.type === "text" || option.type === "user"
            readonly property bool wanted: option.key === "jellyfinUser" ? root.main.jellyfinUsers.length > 1
                : option.key === "jellyfinUrl" || option.key === "jellyfinKey" ? !root.main.ownServer
                : Options.shown(option, root.look.all)
            readonly property string hint: root.say("opt_" + option.key + "_more")
            function set(next) { root.look.set(option.key, next); }

            property real reveal: wanted ? 1 : 0
            Behavior on reveal { NumberAnimation { duration: root.look.ms(320); easing.type: Easing.OutCubic } }

            width: root.width
            height: (column.implicitHeight + root.plugin.s(20)) * reveal
            visible: reveal > 0.01
            opacity: reveal
            clip: reveal < 1
            plugin: root.plugin

            Column {
                id: column
                x: root.plugin.s(14)
                y: root.plugin.s(10)
                width: parent.width - 2 * x
                spacing: root.plugin.s(8)

                RowLayout {
                    width: parent.width
                    spacing: root.plugin.s(12)

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        PluginText {
                            Layout.fillWidth: true
                            text: root.say("opt_" + row.option.key)
                            wrapMode: Text.Wrap
                            font.pixelSize: root.look.f(13.5)
                            font.weight: Font.Bold
                        }
                        PluginText {
                            Layout.fillWidth: true
                            visible: row.hint !== ""
                            text: row.hint
                            wrapMode: Text.Wrap
                            color: root.look.sub
                            font.pixelSize: root.look.f(11.5)
                        }
                    }

                    Loader {
                        Layout.preferredWidth: row.option.type === "slider" ? Math.min(root.plugin.s(260), column.width * 0.46) : implicitWidth
                        active: row.option.type === "slider" || row.option.type === "switch"
                        visible: active
                        sourceComponent: row.option.type === "slider" ? slider : toggle
                    }
                }

                Loader {
                    width: parent.width
                    active: row.below
                    visible: active
                    sourceComponent: row.option.type === "colour" ? colours : row.option.type === "shape" ? shapes : row.option.type === "text" ? line : row.option.type === "user" ? users : picks
                }
            }

            Component {
                id: toggle
                Toggle {
                    horizontalPadding: 0
                    checked: row.value === true
                    accentColor: root.look.accent
                    handleColor: root.look.ink
                    baseColor: root.look.surface1
                    onToggled: value => {
                        row.set(value);
                        checked = Qt.binding(() => row.value === true);     // the click ended the binding
                    }
                }
            }

            Component {
                id: slider
                RowLayout {
                    spacing: root.plugin.s(10)
                    PluginText {
                        Layout.preferredWidth: root.plugin.s(52)
                        horizontalAlignment: Text.AlignRight
                        text: row.value + (row.option.unit === "%" ? "%" : row.option.unit ? " " + row.option.unit : "")
                        color: root.look.accentText
                        font.pixelSize: root.look.f(12.5)
                        font.weight: Font.Black
                    }
                    Draggable {
                        Layout.fillWidth: true
                        Layout.preferredHeight: root.plugin.s(18)
                        from: row.option.min
                        to: row.option.max
                        stepSize: row.option.step
                        value: Number(row.value)
                        accentColor: root.look.accent
                        handleColor: root.look.text
                        backgroundColor: Qt.alpha(root.look.surface2, Math.max(0.4, root.look.see))
                        valueFormatter: value => String(Math.round(value / row.option.step) * row.option.step)
                        onMoved: value => row.set(Math.round(value / row.option.step) * row.option.step)
                    }
                }
            }

            Component {
                id: picks
                Flow {
                    spacing: root.plugin.s(7)
                    Repeater {
                        model: row.option.choices
                        Chip {
                            required property string modelData
                            plugin: root.plugin
                            on: row.value === modelData
                            text: root.say("opt_" + row.option.key + "_" + modelData)
                            onClicked: row.set(modelData)
                        }
                    }
                }
            }

            Component {
                id: users
                Flow {
                    spacing: root.plugin.s(7)
                    Repeater {
                        model: root.main.jellyfinUsers
                        Chip {
                            required property string modelData
                            plugin: root.plugin
                            on: String(row.value).toLowerCase() === modelData.toLowerCase()
                            text: modelData
                            onClicked: row.set(modelData)
                        }
                    }
                }
            }

            Component {
                id: shapes
                Flow {
                    spacing: root.plugin.s(9)
                    Chip {
                        plugin: root.plugin
                        size: root.plugin.s(34)
                        on: row.value === "auto"
                        text: root.say("opt_coverShape_auto")
                        onClicked: row.set("auto")
                    }
                    Repeater {
                        model: Object.keys(Options.shapes)
                        Swatch {
                            required property string modelData
                            tone: on ? root.look.accent : Qt.alpha(root.look.text, 0.4)
                            on: row.value === modelData
                            form: Options.shapes[modelData]
                            onClicked: row.set(modelData)
                        }
                    }
                }
            }

            Component {
                id: colours
                Column {
                    spacing: root.plugin.s(10)
                    Flow {
                        width: parent.width
                        spacing: root.plugin.s(9)
                        Repeater {
                            model: ["theme", "cover"]
                            Chip {
                                required property string modelData
                                plugin: root.plugin
                                size: root.plugin.s(34)
                                on: row.value === modelData
                                icon: modelData === "theme" ? Icons.palette : Icons.image
                                text: root.say("opt_accent_" + modelData)
                                onClicked: row.set(modelData)
                            }
                        }
                        Repeater {
                            model: root.look.theme.accentNames
                            Swatch {
                                required property string modelData
                                required property int index
                                tone: root.look.theme[modelData]
                                on: row.value === modelData
                                form: root.look.form(index)
                                onClicked: row.set(modelData)
                            }
                        }
                        Swatch {
                            tone: String(row.value).charAt(0) === "#" ? row.value : root.look.surface2
                            on: String(row.value).charAt(0) === "#"
                            glyph: Icons.eyedropper
                            onClicked: own.item ? row.set("theme") : row.set(String(root.look.accent).slice(0, 7))
                        }
                    }
                    Loader {
                        id: own
                        width: parent.width
                        active: String(row.value).charAt(0) === "#"
                        visible: active
                        sourceComponent: ColorPicker {
                            id: colour
                            areaHeight: root.plugin.s(130)
                            scaleFunc: value => root.plugin.s(value)
                            Component.onCompleted: applyText(String(row.value))
                            onHsvEdited: row.set(String(colour.color).slice(0, 7))
                        }
                    }
                }
            }

            Component {
                id: line
                PluginInput {
                    id: field
                    // "Set up Jellyfin for me" and "Put this section back" change it from outside. An old text would be saved over that.
                    readonly property string saved: String(row.value)
                    onSavedChanged: if (text.trim() !== saved) text = saved
                    implicitHeight: root.plugin.s(36)
                    baseColor: root.look.surface1
                    accentColor: root.look.accent
                    bgOpacity: root.look.see
                    fontPixelSize: root.look.f(12.5)
                    leadingIcon: Icons.folder
                    placeholderText: root.say("opt_" + row.option.key + "_empty")
                    showClearButton: true
                    Component.onCompleted: text = String(row.value)
                    onAccepted: value => row.set(value.trim())
                    onCleared: row.set("")
                    onHasFocusChanged: if (!hasFocus && text.trim() !== row.value) row.set(text.trim())
                }
            }
        }
    }

    WideButton {
        owner: root.plugin
        visible: root.section !== "looks" && !(root.section === "jellyfin" && root.main.ownServer)
        icon: Icons.undo
        text: root.say("reset_section")
        onClicked: root.look.reset(root.section)
    }
}
