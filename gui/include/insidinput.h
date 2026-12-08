// INSID: keyboard + mouse to PS5 controller translation.
// Mouse movement becomes the right stick, keys are tracked one by one,
// and a second "driving" layer is toggled with Ctrl.

#ifndef INSID_INPUT_H
#define INSID_INPUT_H

#include <chiaki/controller.h>

#include <QObject>
#include <QSet>
#include <QTimer>
#include <QElapsedTimer>

class QKeyEvent;
class Settings;

class InsidInput : public QObject
{
	Q_OBJECT

	public:
		explicit InsidInput(Settings *settings, QObject *parent = nullptr);

		// Keyboard event from the stream window. Returns true when it was used.
		bool HandleKey(QKeyEvent *event);
		void HandleMouseButton(Qt::MouseButton button, bool pressed);
		// Relative mouse movement in pixels / raw mouse counts.
		void HandleMouseDelta(double dx, double dy);
		// Forget every held key and stop the camera. Does not emit StateChanged.
		void ReleaseAll();

		ChiakiControllerState State() const { return state; }
		bool DrivingMode() const { return driving; }

	signals:
		void StateChanged();
		void DrivingModeChanged(bool driving);

	private:
		Settings *settings;
		QSet<int> held;
		bool driving = false;
		bool ctrl_down = false;
		bool ctrl_used = false;

		double acc_dx = 0.0, acc_dy = 0.0;
		double vel_x = 0.0, vel_y = 0.0;
		int16_t stick_x = 0, stick_y = 0;
		QTimer *tick_timer;
		QElapsedTimer tick_clock;

		double sensitivity;
		double anti_deadzone;
		double curve;
		bool invert_y;

		ChiakiControllerState state;

		static int PhysicalKey(QKeyEvent *event);
		void Rebuild();
		void Tick();
		void ChangeSensitivity(double factor);
};

#endif // INSID_INPUT_H
