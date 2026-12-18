// INSID: raw (relative) mouse movement for the stream window.
// On Windows this uses Raw Input, so movement is exact and not affected by
// pointer acceleration or the screen edges. On macOS the cursor is frozen in the
// middle of the window and the movement comes from the system's mouse deltas
// (see insidmac.h). On other systems Start() returns false and the window falls
// back to re-centering the cursor.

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
		void *mac_mouse = nullptr;   // macOS: handle from InsidMacMouseStart
		void ParkMacCursor();
		static void MacDelta(double dx, double dy, void *user);
};

#endif // INSID_RAWMOUSE_H
