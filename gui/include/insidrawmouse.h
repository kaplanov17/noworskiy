// INSID: raw (relative) mouse movement for the stream window.
// On Windows this uses Raw Input, so movement is exact and not affected by
// pointer acceleration or the screen edges. On other systems Start() returns
// false and the window falls back to re-centering the cursor.

#ifndef INSID_RAWMOUSE_H
#define INSID_RAWMOUSE_H

#include <QObject>
#include <QAbstractNativeEventFilter>
#include <QElapsedTimer>

class QWindow;

class InsidRawMouse : public QObject, public QAbstractNativeEventFilter
{
	Q_OBJECT

	public:
		explicit InsidRawMouse(QObject *parent = nullptr);
		~InsidRawMouse() override;

		bool Start(QWindow *window);
		void Stop();
		bool IsActive() const { return active; }

		bool nativeEventFilter(const QByteArray &event_type, void *message, qintptr *result) override;

	signals:
		void Delta(double dx, double dy);

	private:
		QWindow *window = nullptr;
		bool active = false;
		QElapsedTimer clip_timer;
		void ClipToCenter();
};

#endif // INSID_RAWMOUSE_H
