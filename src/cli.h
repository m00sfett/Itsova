#pragma once

#include "imageoutput.h"

#include <QJsonArray>
#include <QJsonObject>
#include <QList>
#include <QRect>
#include <QString>
#include <QStringList>

#include <optional>

class QIODevice;

namespace itsova
{

struct CliCaptureFile
{
    QString targetId;
    QString path;
    int width = 0;
    int height = 0;
    QString format;
    qint64 bytes = 0;
    QString text; // recognized text with --ocr
};

struct CliOcrText
{
    QString label;
    QString text;
};

struct CliCaptureRequest
{
    QString target;
    std::optional<ImageFormat> format;
    std::optional<int> quality;
    std::optional<int> pngCompression;
    std::optional<bool> lossless;
    std::optional<bool> cursor;
    int delaySeconds = 0;
    QString outPath;
    bool toStdout = false;
    bool clipboard = false;
    bool noSave = false;
    bool ocr = false;
    QString triggerKind;
};

struct CliCaptureResult
{
    bool ok = false;
    int exitCode = 1; // 0 = OK, 1 = error, 2 = bad arguments, 3 = target not found / unavailable
    QString targetId;
    QString displayName;
    QString timestamp;
    QList<CliCaptureFile> files;
    QString stdoutFile;
    bool tempStdoutFile = false;
    QString error;
    // --ocr: one text per captured image; ocrError is set when recognition failed or no backend
    // is installed (the capture itself still succeeded).
    bool ocrRequested = false;
    QList<CliOcrText> ocrTexts;
    QString ocrError;
};

struct CliResolveResult
{
    bool ok = false;
    QString targetId;
    QString kind;
    QString name;
    QString error;
};

struct CliSimpleResult
{
    bool ok = false;
    int exitCode = 1;
    QJsonObject data;
    QString error;
};

[[nodiscard]] QJsonObject captureRequestToJson(const CliCaptureRequest &request);
[[nodiscard]] CliCaptureRequest captureRequestFromJson(const QJsonObject &obj, bool *ok = nullptr);
[[nodiscard]] QJsonObject captureResultToJson(const CliCaptureResult &result);
[[nodiscard]] CliCaptureResult captureResultFromJson(const QJsonObject &obj);

class CliBackend
{
public:
    virtual ~CliBackend() = default;

    virtual CliCaptureResult capture(const CliCaptureRequest &request) = 0;
    virtual CliSimpleResult listTargets(QJsonArray *outArray) = 0;
    virtual CliSimpleResult listMonitors(QJsonArray *outArray) = 0;
    virtual CliSimpleResult listWindows(QJsonArray *outArray) = 0;
    virtual CliResolveResult resolveTarget(const QString &query) = 0;
    virtual CliSimpleResult addAreaInteractive() = 0;
    virtual CliSimpleResult addAreaRect(const QString &name, const QString &connector, const QRect &rect) = 0;
    virtual CliSimpleResult editArea(const QString &targetId) = 0;
    virtual CliSimpleResult renameTarget(const QString &targetId, const QString &newName) = 0;
    virtual CliSimpleResult removeTarget(const QString &targetId) = 0;
    virtual CliSimpleResult startInterval(const QString &targetId, int seconds, int maxCaptures, int maxMinutes,
                                          bool onlyWhenChanged) = 0;
    virtual CliSimpleResult stopInterval(const QString &targetId) = 0;
    virtual CliSimpleResult stopAllIntervals() = 0;
    virtual CliSimpleResult intervalStatus(QJsonArray *outArray) = 0;
    virtual CliSimpleResult openOverlay(const QString &mode, int delaySeconds) = 0;
    // Capture history, newest first (JSON as returned by D-Bus History()).
    virtual CliSimpleResult history(QJsonArray *outArray)
    {
        Q_UNUSED(outArray);
        return {false, 1, {}, QStringLiteral("history is not supported by this backend")};
    }
    // Latency of the last Print captures, oldest first (JSON as returned by D-Bus LatencyReport()).
    virtual CliSimpleResult latencyReport(QJsonArray *outArray)
    {
        Q_UNUSED(outArray);
        return {false, 1, {}, QStringLiteral("latency is not supported by this backend")};
    }
    // Replay (#104): plays a video fullscreen; empty screenName uses metadata or pointer monitor.
    virtual CliSimpleResult startReplay(const QString &filePath, const QString &screenName)
    {
        Q_UNUSED(filePath);
        Q_UNUSED(screenName);
        return {false, 1, {}, QStringLiteral("replay is not supported by this backend")};
    }
    virtual CliSimpleResult stopReplay()
    {
        return {false, 1, {}, QStringLiteral("replay is not supported by this backend")};
    }
    // Screen recording (#153): quality is "low", "standard", "high" or empty for the stored default.
    virtual CliSimpleResult startRecording(const QString &targetId, int delaySeconds, const QString &quality)
    {
        Q_UNUSED(targetId);
        Q_UNUSED(delaySeconds);
        Q_UNUSED(quality);
        return {false, 1, {}, QStringLiteral("record is not supported by this backend")};
    }
    virtual CliSimpleResult stopRecording()
    {
        return {false, 1, {}, QStringLiteral("record is not supported by this backend")};
    }
    // #169: repeat (Ctrl+Print / Ctrl+Shift+Print), pause and state for scripts.
    virtual CliSimpleResult repeatLastScreenshot()
    {
        return {false, 1, {}, QStringLiteral("repeat is not supported by this backend")};
    }
    virtual CliSimpleResult repeatLastRecording()
    {
        return {false, 1, {}, QStringLiteral("record is not supported by this backend")};
    }
    virtual CliSimpleResult pauseRecording(bool paused)
    {
        Q_UNUSED(paused);
        return {false, 1, {}, QStringLiteral("record is not supported by this backend")};
    }
    virtual CliSimpleResult recordingState(QJsonObject *outState)
    {
        Q_UNUSED(outState);
        return {false, 1, {}, QStringLiteral("record is not supported by this backend")};
    }
};

class DBusCliBackend final : public CliBackend
{
public:
    CliCaptureResult capture(const CliCaptureRequest &request) override;
    CliSimpleResult listTargets(QJsonArray *outArray) override;
    CliSimpleResult listMonitors(QJsonArray *outArray) override;
    CliSimpleResult listWindows(QJsonArray *outArray) override;
    CliResolveResult resolveTarget(const QString &query) override;
    CliSimpleResult addAreaInteractive() override;
    CliSimpleResult addAreaRect(const QString &name, const QString &connector, const QRect &rect) override;
    CliSimpleResult editArea(const QString &targetId) override;
    CliSimpleResult renameTarget(const QString &targetId, const QString &newName) override;
    CliSimpleResult removeTarget(const QString &targetId) override;
    CliSimpleResult startInterval(const QString &targetId, int seconds, int maxCaptures, int maxMinutes,
                                  bool onlyWhenChanged) override;
    CliSimpleResult stopInterval(const QString &targetId) override;
    CliSimpleResult stopAllIntervals() override;
    CliSimpleResult intervalStatus(QJsonArray *outArray) override;
    CliSimpleResult openOverlay(const QString &mode, int delaySeconds) override;
    CliSimpleResult history(QJsonArray *outArray) override;
    CliSimpleResult latencyReport(QJsonArray *outArray) override;
    CliSimpleResult startReplay(const QString &filePath, const QString &screenName) override;
    CliSimpleResult stopReplay() override;
    CliSimpleResult startRecording(const QString &targetId, int delaySeconds, const QString &quality) override;
    CliSimpleResult stopRecording() override;
    CliSimpleResult repeatLastScreenshot() override;
    CliSimpleResult repeatLastRecording() override;
    CliSimpleResult pauseRecording(bool paused) override;
    CliSimpleResult recordingState(QJsonObject *outState) override;
};

[[nodiscard]] bool isCliSubcommand(const QString &arg);
[[nodiscard]] int runCli(const QStringList &arguments, CliBackend &backend, QIODevice &out, QIODevice &err);

} // namespace itsova
