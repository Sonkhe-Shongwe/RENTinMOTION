#pragma once

#include <QString>

class QGuiApplication;
QString connectedDesktopVersion();
int runConnectedWorkspace(QGuiApplication &app, bool smoke);
