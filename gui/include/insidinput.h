// INSID: keyboard + mouse to PS5 controller translation.
// Mouse movement becomes the right stick, keys are tracked one by one,
// and a second "driving" layer is toggled with the 1 key.

#ifndef INSID_INPUT_H
#define INSID_INPUT_H

#include <chiaki/controller.h>

#include <QObject>
#include <QSet>
#include <QVector>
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
		// Press a button for a moment (used for a short Esc press: pause in the game).
		void TapButton(uint32_t button);
		// press (true) or release (false) a button right now, no timer (for the game start sequence)
		void HoldButton(uint32_t button, bool down);
		// While the game is being started for the player, their keys and mouse are ignored.
		void SetLocked(bool locked);
		void SetDriving(bool on);
		// the controller's light bar: red and blue in turn = a police chase
		void NoteLightBar(int r, int g, int b);
		// an on-foot aim effect (L2 ff 03 … 01, R2 type 25): if F switched to the car keys in a police chase
		// a moment ago, the player was not getting into a car (F in cover during a shoot-out, 24.12)
		void NoteFootAim();
		// a trigger effect from the game; "active" = anything but "off" on either trigger, i.e. the
		// game is being played, so no pause menu or map can be open
		void NoteTriggerEffect(bool active);
		// the left trigger's effect is "off" (true) or anything else; see l2_off
		void NoteLeftTrigger(bool off);
		// a car's brake feel on L2: switch to the car keys, but not in the first seconds after getting out
		// with F (the game still sends it while the player climbs out)
		void NoteCarBrake();
		// the first trigger effect after a cutscene that took the car keys away (however long it was): R2's gas feel alone
		// (L2 off, R2 80 00 …) is what the game sends when the cutscene leaves the player at the wheel
		void NoteAfterCutscene(bool gas_only);
		// every trigger effect: R2's gas feel alone (L2 off) that stays for 2 s while the keys are on foot =
		// the player is at the wheel. Seen on getting in without the pedal (a mission pickup, getting in
		// with a gun in hand) and after starting again from a checkpoint in a car.
		void NoteGasAlone(bool gas_only);

		bool Locked() const { return locked; }

		ChiakiControllerState State() const { return state; }
		bool DrivingMode() const { return driving; }

	signals:
		void StateChanged();
		void DrivingModeChanged(bool driving);
		// INSID touched the brake by itself (after a silent cutscene or failed mission)
		void BrakeTouched();
		// "the car won't go? press RMB": the brake touch got no answer from the game
		void CarHintChanged(bool on);

	private:
		Settings *settings;
		QSet<int> held;
		bool driving = false;
		// in a police chase the game turns the trigger effects off, so the pedal never comes:
		// then F / G on foot switch to the vehicle keys themselves
		QElapsedTimer chase_clock;
		qint64 chase_red = -100000, chase_blue = -100000;
		bool InChase() const;
		qint64 last_exit = -100000;
		qint64 chase_entry = -1;	// when F switched to the car keys in a police chase
		qint64 cutscene_drop = -1;	// when a cutscene switched the car keys off (-1: not waiting)
		// the game's pause menu or map is open (Esc, P or M opened it): F / G there are menu buttons,
		// not getting in or out, so they leave the keys alone
		bool menu_open = false;
		// the map (M) is open: in a vehicle the on-foot keys apply there (WASD move the cursor, mouse zooms)
		bool map_open = false;
		QTimer *l2_off = nullptr;
		QTimer *gas_hold = nullptr;
		// after a cutscene or a failed mission the game may say nothing at all, even with the player at the wheel
		// (starting again from a checkpoint): W held for 1 s then makes INSID touch the brake once (L2, 0.3 s).
		// In a car the game answers with the brake's feel and the car keys come on; on foot it is a short aim.
		QTimer *w_probe = nullptr;
		qint64 probed_drop = -2;	// the cutscene_drop that already had its brake touch
		bool tap_l2 = false;
		QTimer *hint_check = nullptr;	// 2 s after the brake touch: no answer -> the hint
		QTimer *hint_hide = nullptr;
		bool car_hint = false;
		void SetCarHint(bool on);
		bool touchpad_long = false;    // V is holding the touchpad right now

		// mouse movement of the last few milliseconds: the camera speed is their average,
		// so it does not flicker between "moving" and "still" between two mouse reports
		struct MouseSample { double t; double dx; double dy; };
		QVector<MouseSample> samples;
		bool camera_moving = false;
		int16_t stick_x = 0, stick_y = 0;
		QTimer *tick_timer;
		QElapsedTimer clock;
		uint32_t tap_buttons = 0;
		bool locked = false;

		double sensitivity;
		double gain_x = 1.0, gain_y = 1.0;	// standard camera speed, horizontal and vertical (Settings)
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
