#pragma once

#include "recordingaudio.h"

#include <QDateTime>
#include <QList>
#include <QPair>
#include <QRect>
#include <QString>

#include <optional>
#include <QStringList>

namespace itsova
{

// Screen recording (#30): what to record and how, without any compositor or encoder code, so the
// rules stay testable. KWin streams a logical region of the workspace (monitors, areas, the
// selection) or one window; the recorder turns that into a file.
enum class RecordingFormat { Mp4, Gif, WebM };

[[nodiscard]] QString recordingAudioSourceLabel(RecordingAudioSource source);
[[nodiscard]] QString recordingAudioSelectionLabel(const RecordingAudioSelection &selection);
// Stored audio choice (#166): "system" or "application" for playback, plus "microphone".
[[nodiscard]] QStringList recordingAudioKeys(const RecordingAudioSelection &selection);
[[nodiscard]] RecordingAudioSelection recordingAudioFromKeys(const QStringList &keys); // unknown keys are ignored
[[nodiscard]] QString recordingFormatKey(RecordingFormat format); // "mp4", "gif", "webm"
[[nodiscard]] RecordingFormat recordingFormatFromKey(const QString &key); // unknown keys: Mp4
[[nodiscard]] QString recordingExtension(RecordingFormat format);
[[nodiscard]] QList<RecordingFormat> allRecordingFormats();

// Video quality tiers (#153). Standard keeps the encoder defaults; GIF has no tier.
enum class RecordingQuality { Low, Standard, High };
[[nodiscard]] QString recordingQualityKey(RecordingQuality quality); // "low", "standard", "high"
[[nodiscard]] std::optional<RecordingQuality> recordingQualityFromKey(const QString &key);
[[nodiscard]] QString recordingQualityLabel(RecordingQuality quality);
[[nodiscard]] QList<RecordingQuality> allRecordingQualities();
[[nodiscard]] bool recordingFormatHasQuality(RecordingFormat format); // false for GIF
// KPipeWire's 0-100 quality for the tier; empty: leave the encoder default.
[[nodiscard]] std::optional<quint8> recordingEncoderQuality(RecordingQuality quality);
// CRF of the finalizer's re-encode (letterbox) for MP4 (H.264) and WebM (VP9).
[[nodiscard]] int recordingLetterboxCrf(RecordingFormat format, RecordingQuality quality);

// GIF files grow fast with the frame rate, so GIF recordings keep at most this many frames per second.
constexpr int maxGifFrameRate = 15;
// Frame rates offered in the settings.
[[nodiscard]] QList<int> recordingFrameRates();
// The frame rate a recording actually uses: the setting, clamped to what the format and the
// offered range allow.
[[nodiscard]] int effectiveFrameRate(RecordingFormat format, int requested);

struct RecordingTarget
{
    enum class Kind { Region, Window };
    Kind kind = Kind::Region;
    QString targetId; // "screen:DP-1", "all", "area:<uuid>", "selection", "window:<uuid>"
    QString displayName; // shown in the tray and the notification
    QString token; // file name token, e.g. "DP-1", "window-konsole"
    QRect region; // Region: global logical rectangle; Window: the window's geometry at the start
    qreal scale = 1.0; // Region: device pixels per logical pixel of the stream
    QString windowHandle; // Window: KWin window UUID
    qint64 windowPid = 0; // Window: KWin window process ID

    [[nodiscard]] bool isValid() const;
    [[nodiscard]] bool supportsApplicationAudio() const { return kind == Kind::Window && windowPid > 0; }
    [[nodiscard]] RecordingAudioSelection availableAudio(RecordingAudioSelection selection) const;
};

// Scale of a region stream: the highest scale of the monitors it touches, so nothing is recorded
// below its native resolution. 1.0 when it touches none.
[[nodiscard]] qreal regionScale(const QRect &region, const QList<QRect> &screenRects, const QList<qreal> &screenScales);

// A region clipped to the union of the monitors' bounding box. Areas of disconnected monitors
// come back empty.
[[nodiscard]] QRect clipRegionToScreens(const QRect &region, const QList<QRect> &screenRects);

// Even pixel sizes: H.264 and VP9 need them, so the region shrinks by at most one logical pixel
// per side when region × scale would be odd.
[[nodiscard]] QRect evenSizedRegion(const QRect &region, qreal scale);

// Files itsova writes as recordings (.mp4, .webm, .gif): opened with the default player instead of
// the editor, never pinned.
[[nodiscard]] bool isRecordingFile(const QString &path);

// How to stop a recording (#98): the tray and widget tooltips and the start hint (#125) say it.
// shortcut is the global record shortcut, if one is set.
[[nodiscard]] QString recordingStopHint(const QString &shortcut);

// Where a recording hint goes (#125) so that it is not recorded. A window stream holds only the
// window: the hint goes on the window's monitor. A region: on a monitor the region does not touch,
// else in the largest free strip of a touched monitor beside the region. If the region leaves no
// room (a whole monitor, all monitors), the hint goes in the middle of the most covered monitor
// and the recording starts only once the hint has gone (waitBeforeRecording).
struct RecordingHintPlacement
{
    int screen = -1; // index into the monitor list, -1 without monitors
    QRect rect; // global logical rectangle of the hint
    bool waitBeforeRecording = false;
};
[[nodiscard]] RecordingHintPlacement planRecordingHint(bool windowTarget, const QRect &recorded,
                                                       const QList<QRect> &screens, const QSize &hint,
                                                       int margin = 24);

// "0:07", "12:34", "1:02:03".
[[nodiscard]] QString formatElapsed(qint64 milliseconds);

// The file name for a recording: the capture template with the recording's extension.
[[nodiscard]] QString recordingFileName(const QString &filenameTemplate, const QString &token,
                                        const QDateTime &timestamp, RecordingFormat format);

// directory/fileName, or directory/name-2.ext, -3, … when the name is taken.
[[nodiscard]] QString uniqueRecordingPath(const QString &directory, const QString &fileName);

// The hidden file a running recording is written to (#153), as a QTemporaryFile template:
// directory/.itsova-rec-<yyyyMMdd>_<HHmmss>-XXXXXX.<ext>.
[[nodiscard]] QString recordingTemporaryTemplate(const QString &directory, const QDateTime &timestamp,
                                                 RecordingFormat format);

// Recordings whose hidden file was left behind by a crash (#153). The registry is a small JSON
// file; each entry names the hidden file and the name it was meant to get.
struct PendingRecording
{
    QString temporaryPath;
    QString finalPath;
};
[[nodiscard]] QString pendingRecordingsFilePath(); // in the user's state folder
bool addPendingRecording(const QString &registry, const PendingRecording &recording);
bool removePendingRecording(const QString &registry, const QString &temporaryPath);
[[nodiscard]] QList<PendingRecording> readPendingRecordings(const QString &registry);

// Pause-aware stopwatch for the elapsed recording time.
class RecordingClock
{
public:
    void start(qint64 nowMs);
    void pause(qint64 nowMs);
    void resume(qint64 nowMs);
    [[nodiscard]] qint64 elapsed(qint64 nowMs) const;
    [[nodiscard]] bool paused() const { return paused_; }
    // Finished pauses as (start, end) in milliseconds after start().
    [[nodiscard]] QList<QPair<qint64, qint64>> pauses() const { return pauses_; }

private:
    qint64 startedAt_ = 0;
    qint64 pausedAt_ = 0;
    qint64 pausedTotal_ = 0;
    bool running_ = false;
    bool paused_ = false;
    QList<QPair<qint64, qint64>> pauses_;
};

} // namespace itsova
