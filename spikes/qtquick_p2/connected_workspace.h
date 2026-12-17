#pragma once

#include <QString>

class QGuiApplication;
class QQuickWindow;
class RentalListModel;
QString connectedDesktopVersion();
int runConnectedWorkspace(QGuiApplication &app, bool smoke);
int verifyOfflineParity(QQuickWindow &window, RentalListModel &rentals);
