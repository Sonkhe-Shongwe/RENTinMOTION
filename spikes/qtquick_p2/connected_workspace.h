#pragma once

#include <QString>

class QGuiApplication;
class QQuickWindow;
class RentalListModel;
QString connectedDesktopVersion();
int runConnectedWorkspace(QGuiApplication &app, bool smoke, bool ownerReview);
int verifyOfflineParity(QQuickWindow &window, RentalListModel &rentals);
