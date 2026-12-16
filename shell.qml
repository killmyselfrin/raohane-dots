//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000
////@ pragma Env QT_SCALE_FACTOR=1

import "modules/valora/config"
import "panelFamilies"
import QtQuick
import Quickshell
import qs.modules.valora.services

// Valora is now the only startup family. Legacy panel families and services
// may remain in the repository while migration is in progress, but they must
// not be resolved by the QML engine during shell bootstrap.
ShellRoot {
    ValoraLoginWallpaperSync {
        active: ValoraConfig.ready
    }

    LazyLoader {
        active: ValoraConfig.ready
        component: ValoraFamily {}
    }
}
