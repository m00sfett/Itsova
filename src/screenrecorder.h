#pragma once

#include "recordingfinalizer.h"
#include "recordingplan.h"

#include <QElapsedTimer>
#include <QList>
#include <QObject>
#include <QPointer>
#include <QSize>
#include <QString>

#include <memory>
#include <vector>

class PipeWireRecord;
class QTimer;

namespace itsova
{

class RecordingAudioCapture;
class RecordingFinalizer;
class ScreencastManager;
class ScreencastStream;

// Records one target to a file (#30). KWin hands out a PipeWire stream of a region or a window
// (zkde_screencast_unstable_v1, granted to itsova through its desktop file) and KPipeWire encodes
// it. Nothing here runs before the first recording, so still captures and the Print path never
// wait for PipeWire.
class ScreenRecorder : public QObject
{
    Q_OBJECT

public:
    enum class State {
        Idle,
        Starting, // waiting for KWin's stream and the encoder
        Recording,
        Paused,
        Finishing, // stopped; the encoder writes the last frames
    };
    Q_ENUM(State)

    struct Options
    {
        RecordingFormat format = RecordingFormat::Mp4;
        int frameRate = 30;
        bool includeCursor = true;
        QString path; // the final file; the encoder writes to a hidden file beside it until the end (#153)
        RecordingQuality quality = RecordingQuality::Standard; // ignored for GIF
        QString pendingRegistry; // see pendingRecordingsFilePath(); empty: no crash registry
        QString metadata; // #103: written into the file when it is finalized
        RecordingAudioSelection audio;
        QString microphoneDevice; // exact PulseAudio source name or empty for the system default
    };

    explicit ScreenRecorder(QObject *parent = nullptr);
    ~ScreenRecorder() override;

    // Returns false (and emits failed) when a recording is already running or KWin offers no
    // screen streams to itsova.
    bool start(const RecordingTarget &target, const Options &options);
    // origin names who asked (tray, shortcut, D-Bus, quit, …) for the journal (#92).
    void stop(const QString &origin);
    // KPipeWire before 6.4 cannot pause; the tray, widget and shortcut leave pausing out then.
    [[nodiscard]] static bool canPause();
    [[nodiscard]] static bool canRecordAudio();
    void setPaused(bool paused);
    void togglePause();

    [[nodiscard]] State state() const { return state_; }
    [[nodiscard]] bool isBusy() const { return state_ != State::Idle; }
    [[nodiscard]] qint64 elapsedMs() const;
    [[nodiscard]] const RecordingTarget &target() const { return target_; }
    [[nodiscard]] QString path() const { return options_.path; } // the final name, also while recording

Q_SIGNALS:
    void stateChanged(itsova::ScreenRecorder::State state);
    // The file is complete and playable.
    void finished(const QString &path, const itsova::RecordingTarget &target, qint64 durationMs);
    void failed(const QString &error);
    // The recording ended without a stop from the user (KWin closed the stream, the encoder
    // stopped by itself). Emitted right before finished() (#90).
    void interrupted(const QString &reason);

private:
    void onStreamReady(quint64 objectSerial, quint32 nodeId);
    void onStreamFailed(const QString &error);
    void onStreamClosed();
    void onEncoderStateChanged();
    void fail(const QString &error);
    void setState(State state);
    void cleanUp();
    void finalizeFile();
    void pollWindowSize();
    // Deletes the hidden file and its registry entry (errors, nothing recorded).
    void discardTemporary();
    // Renames the hidden file to the final name, resolving a taken name now. Empty on failure.
    [[nodiscard]] QString publishTemporary(QString *error);

    State state_ = State::Idle;
    RecordingTarget target_;
    Options options_;
    QString encoderPath_; // the hidden file the encoder and finalizer work on
    std::unique_ptr<ScreencastManager> manager_;
    std::unique_ptr<ScreencastStream> stream_;
    std::unique_ptr<PipeWireRecord> encoder_;
    std::vector<std::unique_ptr<RecordingAudioCapture>> audioCaptures_;
    std::unique_ptr<RecordingFinalizer> finalizer_;
    QTimer *resizePollTimer_ = nullptr;
    QList<WindowResizeSample> windowResizes_;
    QSize lastWindowSize_;
    QElapsedTimer monotonic_;
    RecordingClock clock_;
    qint64 finalDurationMs_ = 0;
    bool stopRequested_ = false;
    QString endReason_; // set when the recording ends without a user stop
    bool finalizing_ = false;
};

} // namespace itsova
