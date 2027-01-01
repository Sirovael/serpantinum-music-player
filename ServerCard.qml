import QtQuick
import QtQuick.Layouts
import qs.sdk
import qs.reusables
import "Icons.js" as Icons

// In the Jellyfin settings: sets up a server for people who have none, and looks after that one.
// Somebody with a server of their own doesn't see it.
Card {
    id: root

    readonly property var main: plugin.main
    readonly property var server: main.server
    readonly property bool ready: server.state === "ready"
    readonly property bool working: server.state === "working"
    readonly property bool other: !ready && !working && String(look.all.jellyfinUrl) !== ""
    property bool open: false       // the password is shown
    property string asked: ""       // a switch that was clicked and has no answer yet
    property bool going: false      // the button was pressed

    readonly property bool wanted: server.state !== "" && !other     // not `visible`: that one also follows the parent

    visible: wanted
    width: parent ? parent.width : 0
    height: wanted ? content.implicitHeight + plugin.s(24) : 0
    Component.onCompleted: main.serve("status")
    onServerChanged: {
        asked = "";
        going = false;
    }

    function say(key, other) { return plugin.t(key, other); }

    component Line: RowLayout {
        id: line
        property string title: ""
        property string more: ""
        property string what: ""
        property bool on: false
        width: parent.width
        spacing: root.plugin.s(12)
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            PluginText { Layout.fillWidth: true; text: line.title; wrapMode: Text.Wrap; font.pixelSize: root.look.f(13); font.weight: Font.Bold }
            PluginText { Layout.fillWidth: true; text: line.more; wrapMode: Text.Wrap; color: root.look.sub; font.pixelSize: root.look.f(11.5) }
        }
        LoaderIcon {
            Layout.preferredWidth: root.plugin.s(24)
            Layout.preferredHeight: root.plugin.s(24)
            visible: root.asked === line.what
            running: visible
            accentColor: root.look.accent
        }
        Toggle {
            horizontalPadding: 0
            enabled: root.asked === ""
            checked: line.on
            accentColor: root.look.accent
            handleColor: root.look.ink
            baseColor: root.look.surface1
            onToggled: value => {
                root.asked = line.what;
                root.main.serve(line.what, value);
                checked = Qt.binding(() => line.on);        // the click ended the binding
            }
        }
    }

    Column {
        id: content
        x: root.plugin.s(14)
        y: root.plugin.s(12)
        width: parent.width - 2 * x
        spacing: root.plugin.s(12)

        RowLayout {
            width: parent.width
            spacing: root.plugin.s(12)
            ColumnLayout {
                Layout.fillWidth: true
                spacing: root.plugin.s(2)
                PluginText {
                    Layout.fillWidth: true
                    text: root.ready ? root.say("server_yours", "Your Jellyfin") : root.say("server_none", "No Jellyfin yet?")
                    font.pixelSize: root.look.f(15)
                    font.weight: Font.Black
                }
                PluginText {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    color: root.look.sub
                    font.pixelSize: root.look.f(11.5)
                    text: root.ready ? root.say("server_yours_more", "Set up by this player, with the songs of your Music folder. Songs that are in both show up once.")
                        : root.say("server_none_more", "Jellyfin is a free server for your own music, so your phone can play it too. This downloads the official version (about 90 MB, 240 MB on the disk), runs it in the background after every login (about 280 MB of memory) and shares your Music folder with it. Only this computer can reach it until you change that.")
                }
            }
            HoldDelete {
                plugin: root.plugin
                visible: root.ready
                present: root.ready && root.asked === ""
                onTriggered: {
                    root.asked = "remove";
                    root.main.serve("remove");
                }
            }
        }

        PluginText {
            width: parent.width
            visible: root.server.problem !== ""
            text: visible ? root.main.problemText(root.server.problem) : ""
            wrapMode: Text.Wrap
            color: root.look.red
            font.pixelSize: root.look.f(12)
            font.weight: Font.Bold
        }

        WideButton {
            owner: root.plugin
            accent: true
            visible: !root.working && !root.going && (!root.ready || root.server.old)
            icon: Icons.download
            text: root.ready ? root.say("server_update", "Update Jellyfin") : root.say("server_set_up", "Set up Jellyfin for me")
            onClicked: {
                root.going = true;
                root.main.serve("install");
            }
        }

        RowLayout {
            width: parent.width
            visible: root.working || root.going
            spacing: root.plugin.s(10)
            LoaderIcon {
                Layout.preferredWidth: root.plugin.s(28)
                Layout.preferredHeight: root.plugin.s(28)
                running: parent.visible
                accentColor: root.look.accent
            }
            PluginText {
                Layout.fillWidth: true
                text: root.server.step === "unpack" ? root.say("server_unpack", "Unpacking")
                    : root.server.step === "start" ? root.say("server_start", "Starting it and adding your music")
                    : root.say("server_download", "Downloading Jellyfin") + (root.server.progress > 0 ? " · " + root.server.progress + "%" : "")
                font.pixelSize: root.look.f(13)
                font.weight: Font.Bold
            }
            Chip {
                plugin: root.plugin
                icon: Icons.close
                text: root.say("server_cancel", "Cancel")
                onClicked: root.main.serve("cancel")
            }
        }

        Line {
            visible: root.ready
            title: root.say("server_on", "Run it")
            more: root.say("server_on_more", "Now and after every login")
            what: "on"
            on: root.server.running
        }
        Line {
            visible: root.ready && root.server.running
            title: root.say("server_lan", "Let your phone in")
            more: root.say("server_lan_more", "Every device in your home network can then reach it, and needs the password to get in. Leave it off in networks you don't trust.")
            what: "lan"
            on: root.server.lan
        }

        Column {
            width: parent.width
            visible: root.ready && root.server.running
            spacing: root.plugin.s(8)
            PluginText {
                width: parent.width
                visible: root.server.lan
                text: root.server.address === "" ? root.say("server_no_address", "This computer is in no network right now.")
                    : root.say("server_phone", "Install the Jellyfin app on your phone and enter {address}. If it can't connect, the firewall of this computer may block it.").replace("{address}", root.server.address)
                wrapMode: Text.Wrap
                font.pixelSize: root.look.f(12)
            }
            PluginText {
                width: parent.width
                visible: root.open
                text: root.say("server_login", "User: {user}   Password: {password}").replace("{user}", root.server.user).replace("{password}", root.server.password)
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                color: root.look.accentText
                font.pixelSize: root.look.f(13)
                font.weight: Font.Black
            }
            Flow {
                width: parent.width
                spacing: root.plugin.s(7)
                Chip {
                    plugin: root.plugin
                    on: root.open
                    text: root.open ? root.say("server_hide", "Hide the login") : root.say("server_show", "Show the login")
                    onClicked: root.open = !root.open
                }
                Chip {
                    plugin: root.plugin
                    text: root.say("server_browser", "Open it in the browser")
                    onClicked: Qt.openUrlExternally(root.server.url)
                }
            }
        }
    }
}
