// INSID: keyboard + mouse to PS5 controller translation.

#include <insidinput.h>
#include <settings.h>

#include <QKeyEvent>
#include <QDebug>

#include <cmath>
#include <algorithm>

namespace
{

enum Action
{
	ActButton,
	ActL2,
	ActR2,
	ActLeftUp,
	ActLeftDown,
	ActLeftLeft,
	ActLeftRight
};

struct Binding
{
	int key;
	Action action;
	uint32_t button;
};

constexpr int MOUSE_LEFT = 0x7f100001;
constexpr int MOUSE_RIGHT = 0x7f100002;
constexpr int MOUSE_MIDDLE = 0x7f100003;
constexpr int MOUSE_BACK = 0x7f100004;
constexpr int MOUSE_FORWARD = 0x7f100005;

// On foot. GTA 6 "Default" control scheme on the console, checked by the user in game.
const Binding foot_layout[] = {
	{Qt::Key_W,          ActLeftUp,    0},
	{Qt::Key_S,          ActLeftDown,  0},
	{Qt::Key_A,          ActLeftLeft,  0},
	{Qt::Key_D,          ActLeftRight, 0},
	{MOUSE_LEFT,         ActR2,        0},                                 // shoot
	{MOUSE_RIGHT,        ActL2,        0},                                 // aim
	{MOUSE_MIDDLE,       ActButton,    CHIAKI_CONTROLLER_BUTTON_R3},
	{Qt::Key_Shift,      ActButton,    CHIAKI_CONTROLLER_BUTTON_L3},       // run (press again: sprint)
	{Qt::Key_Space,      ActButton,    CHIAKI_CONTROLLER_BUTTON_CROSS},    // jump / climb
	{Qt::Key_E,          ActButton,    CHIAKI_CONTROLLER_BUTTON_BOX},      // melee
	{Qt::Key_R,          ActButton,    CHIAKI_CONTROLLER_BUTTON_BOX},      // reload
	{Qt::Key_F,          ActButton,    CHIAKI_CONTROLLER_BUTTON_PYRAMID},  // △: enter / exit vehicle, take, open…
	{Qt::Key_Q,          ActButton,    CHIAKI_CONTROLLER_BUTTON_R1},       // cover
	{Qt::Key_Tab,        ActButton,    CHIAKI_CONTROLLER_BUTTON_L1},       // weapon wheel (hold), everywhere
#ifndef Q_OS_MACOS
	// on Windows Caps Lock opens it too; on the Mac Caps Lock is a switch (no release when the finger
	// lifts, so the wheel stayed open until the next press), there it does nothing
	{Qt::Key_CapsLock,   ActButton,    CHIAKI_CONTROLLER_BUTTON_L1},
#endif
	{Qt::Key_C,          ActButton,    CHIAKI_CONTROLLER_BUTTON_MOON},     // crouch / stealth
	{Qt::Key_X,          ActButton,    CHIAKI_CONTROLLER_BUTTON_R3},       // look back
	{Qt::Key_M,          ActButton,    CHIAKI_CONTROLLER_BUTTON_TOUCHPAD}, // touchpad: map / menu
	// V is handled in HandleKey: one press holds the touchpad for 2 s = put the vehicle back on the road
	{Qt::Key_Escape,     ActButton,    CHIAKI_CONTROLLER_BUTTON_OPTIONS},  // pause
	{Qt::Key_P,          ActButton,    CHIAKI_CONTROLLER_BUTTON_OPTIONS},
	{Qt::Key_T,          ActButton,    CHIAKI_CONTROLLER_BUTTON_DPAD_UP},  // phone (on foot and in a vehicle)
	{Qt::Key_Up,         ActButton,    CHIAKI_CONTROLLER_BUTTON_DPAD_UP},  // menus and the phone's lists
	{Qt::Key_Down,       ActButton,    CHIAKI_CONTROLLER_BUTTON_DPAD_DOWN},
	{Qt::Key_Left,       ActButton,    CHIAKI_CONTROLLER_BUTTON_DPAD_LEFT},
	{Qt::Key_Right,      ActButton,    CHIAKI_CONTROLLER_BUTTON_DPAD_RIGHT},
	{Qt::Key_Return,     ActButton,    CHIAKI_CONTROLLER_BUTTON_CROSS},    // menus: OK
	{Qt::Key_Enter,      ActButton,    CHIAKI_CONTROLLER_BUTTON_CROSS},
	{Qt::Key_Backspace,  ActButton,    CHIAKI_CONTROLLER_BUTTON_MOON},     // menus: back
	{MOUSE_BACK,         ActButton,    CHIAKI_CONTROLLER_BUTTON_DPAD_LEFT},
	{MOUSE_FORWARD,      ActButton,    CHIAKI_CONTROLLER_BUTTON_DPAD_RIGHT},
};

// Driving layer (switched by the game's trigger effects, see SetDriving, or by hand with the 1 key).
// Keys not listed here keep their on-foot meaning.
const Binding driving_layout[] = {
	{Qt::Key_W,          ActR2,        0},                                 // gas
	{Qt::Key_S,          ActL2,        0},                                 // brake / reverse
	{Qt::Key_A,          ActLeftLeft,  0},
	{Qt::Key_D,          ActLeftRight, 0},
	{Qt::Key_Space,      ActButton,    CHIAKI_CONTROLLER_BUTTON_CROSS},    // handbrake
	{MOUSE_LEFT,         ActButton,    CHIAKI_CONTROLLER_BUTTON_R1},       // shoot
	{MOUSE_RIGHT,        ActButton,    CHIAKI_CONTROLLER_BUTTON_L1},       // take out the weapon
	{Qt::Key_F,          ActButton,    CHIAKI_CONTROLLER_BUTTON_PYRAMID},  // exit vehicle
	// E is not here: it stays □ as on foot (heal, 26.12); horn / nitro (L3) is Shift, which falls back to on foot's L3
	// the arrows stay the d-pad as on foot: the phone, hold ← radio / vehicle menu, hold → partner menu
	// motorbike lean is the left stick up / down: 2 forward, 3 back
	{Qt::Key_2,          ActLeftUp,    0},
	{Qt::Key_3,          ActLeftDown,  0},
};

const Binding *FindBinding(const Binding *layout, size_t count, int key)
{
	for(size_t i = 0; i < count; i++)
		if(layout[i].key == key)
			return &layout[i];
	return nullptr;
}

// Russian (ЙЦУКЕН) letters -> the latin key in the same place.
int CyrillicToLatin(int key)
{
	struct Pair { char16_t cyr; int latin; };
	static const Pair pairs[] = {
		{0x0419, Qt::Key_Q}, {0x0426, Qt::Key_W}, {0x0423, Qt::Key_E}, {0x041A, Qt::Key_R},
		{0x0415, Qt::Key_T}, {0x041D, Qt::Key_Y}, {0x0413, Qt::Key_U}, {0x0428, Qt::Key_I},
		{0x0429, Qt::Key_O}, {0x0417, Qt::Key_P}, {0x0425, Qt::Key_BracketLeft}, {0x042A, Qt::Key_BracketRight},
		{0x0424, Qt::Key_A}, {0x042B, Qt::Key_S}, {0x0412, Qt::Key_D}, {0x0410, Qt::Key_F},
		{0x041F, Qt::Key_G}, {0x0420, Qt::Key_H}, {0x041E, Qt::Key_J}, {0x041B, Qt::Key_K},
		{0x0414, Qt::Key_L}, {0x0416, Qt::Key_Semicolon}, {0x042D, Qt::Key_Apostrophe},
		{0x042F, Qt::Key_Z}, {0x0427, Qt::Key_X}, {0x0421, Qt::Key_C}, {0x041C, Qt::Key_V},
		{0x0418, Qt::Key_B}, {0x0422, Qt::Key_N}, {0x042C, Qt::Key_M}, {0x0411, Qt::Key_Comma},
		{0x042E, Qt::Key_Period}, {0x0401, Qt::Key_QuoteLeft},
	};
	if(key < 0x0400 || key > 0x045F)
		return key;
	const char16_t upper = QChar(static_cast<char16_t>(key)).toUpper().unicode();
	for(const auto &p : pairs)
		if(p.cyr == upper)
			return p.latin;
	return key;
}

}

InsidInput::InsidInput(Settings *settings, QObject *parent)
	: QObject(parent),
	settings(settings)
{
	sensitivity = settings->GetInsidMouseSensitivity();
	settings->GetInsidMouseGain(&gain_x, &gain_y);
	anti_deadzone = settings->GetInsidMouseAntiDeadzone();
	curve = settings->GetInsidMouseCurve();
	invert_y = settings->GetInsidInvertY();
	chiaki_controller_state_set_idle(&state);

	clock.start();
	gas_hold = new QTimer(this);
	gas_hold->setSingleShot(true);
	gas_hold->setInterval(2000);
	connect(gas_hold, &QTimer::timeout, this, [this]() {
		if(driving)
			return;
		// not right after getting out with F: the game still sends the car's feel for a moment
		if(chase_clock.isValid() && chase_clock.elapsed() - last_exit < 3000)
			return;
		qInfo() << "INSID input: driving mode on (the gas feel stayed on R2: at the wheel)";
		SetDriving(true);
	});

	w_probe = new QTimer(this);
	w_probe->setSingleShot(true);
	w_probe->setInterval(1000);
	connect(w_probe, &QTimer::timeout, this, [this]() {
		if(driving || map_open || cutscene_drop < 0 || probed_drop == cutscene_drop
				|| !held.contains(Qt::Key_W))
			return;
		probed_drop = cutscene_drop;
		qInfo() << "INSID input: W held after a cutscene with no word from the game: touching the brake once";
		tap_l2 = true;
		Rebuild();
		emit BrakeTouched();
		QTimer::singleShot(300, this, [this]() {
			tap_l2 = false;
			Rebuild();
		});
		hint_check->start();
	});

	hint_check = new QTimer(this);
	hint_check->setSingleShot(true);
	hint_check->setInterval(2000);
	connect(hint_check, &QTimer::timeout, this, [this]() {
		// the game said nothing to the brake: the player is not at the wheel, or the touch was missed
		if(!driving && cutscene_drop >= 0 && cutscene_drop == probed_drop)
			SetCarHint(true);
	});
	hint_hide = new QTimer(this);
	hint_hide->setSingleShot(true);
	hint_hide->setInterval(10000);
	connect(hint_hide, &QTimer::timeout, this, [this]() { SetCarHint(false); });

	l2_off = new QTimer(this);
	l2_off->setSingleShot(true);
	l2_off->setInterval(3000);
	connect(l2_off, &QTimer::timeout, this, [this]() {
		// in a chase the game switches every trigger effect off: not a sign there.
		// The pause menu no longer holds this back: INSID can think the menu is still open when it was left
		// with the mouse or by starting the mission again, and the car keys then stayed on foot (24.12).
		// Back in the car after a menu, the game's gas signal or the brake touch on W brings the car keys back.
		if(!driving || InChase())
			return;
		driving = false;
		if(!chase_clock.isValid())
			chase_clock.start();
		cutscene_drop = chase_clock.elapsed();
		qInfo() << "INSID input: driving mode off (the game switched the brake off: cutscene or out of the vehicle)";
		emit DrivingModeChanged(driving);
		Rebuild();
	});
	tick_timer = new QTimer(this);
	tick_timer->setTimerType(Qt::PreciseTimer);
	tick_timer->setInterval(4);
	connect(tick_timer, &QTimer::timeout, this, &InsidInput::Tick);

	qInfo() << "INSID input: sensitivity" << sensitivity << "gain" << gain_x << gain_y << "anti-deadzone" << anti_deadzone << "curve" << curve;
}

int InsidInput::PhysicalKey(QKeyEvent *event)
{
#ifdef Q_OS_WIN
	// Windows virtual key codes do not depend on the keyboard language for letters and digits.
	const quint32 vk = event->nativeVirtualKey();
	if((vk >= '0' && vk <= '9') || (vk >= 'A' && vk <= 'Z'))
		return static_cast<int>(vk); // Qt::Key_0.. and Qt::Key_A.. use the same codes
	switch(vk)
	{
		case 0xC0: return Qt::Key_QuoteLeft;    // ` / Ё
		case 0x14: return Qt::Key_CapsLock;
		case 0xBA: return Qt::Key_Semicolon;
		case 0xDE: return Qt::Key_Apostrophe;
		case 0xDB: return Qt::Key_BracketLeft;
		case 0xDD: return Qt::Key_BracketRight;
		case 0xBC: return Qt::Key_Comma;
		case 0xBE: return Qt::Key_Period;
		default: break;
	}
#elif defined(Q_OS_MACOS)
	// Mac key codes (kVK_ANSI_*) say where the key is, whatever the keyboard language.
	// Only printable keys are looked up: Shift, Esc, arrows and the like already come as themselves.
	if(event->key() < Qt::Key_Escape)
	{
		static const int mac_keys[] = {
			Qt::Key_A, Qt::Key_S, Qt::Key_D, Qt::Key_F, Qt::Key_H, Qt::Key_G, Qt::Key_Z, Qt::Key_X,       // 0x00
			Qt::Key_C, Qt::Key_V, 0, Qt::Key_B, Qt::Key_Q, Qt::Key_W, Qt::Key_E, Qt::Key_R,                // 0x08
			Qt::Key_Y, Qt::Key_T, Qt::Key_1, Qt::Key_2, Qt::Key_3, Qt::Key_4, Qt::Key_6, Qt::Key_5,        // 0x10
			Qt::Key_Equal, Qt::Key_9, Qt::Key_7, Qt::Key_Minus, Qt::Key_8, Qt::Key_0, Qt::Key_BracketRight, Qt::Key_O, // 0x18
			Qt::Key_U, Qt::Key_BracketLeft, Qt::Key_I, Qt::Key_P, 0, Qt::Key_L, Qt::Key_J, Qt::Key_Apostrophe, // 0x20
			Qt::Key_K, Qt::Key_Semicolon, Qt::Key_Backslash, Qt::Key_Comma, Qt::Key_Slash, Qt::Key_N, Qt::Key_M, Qt::Key_Period, // 0x28
			0, 0, Qt::Key_QuoteLeft,                                                                       // 0x30
		};
		const quint32 vk = event->nativeVirtualKey();
		if(vk < sizeof(mac_keys) / sizeof(mac_keys[0]) && mac_keys[vk])
			return mac_keys[vk];
	}
#endif
	return CyrillicToLatin(event->key());
}

bool InsidInput::HandleKey(QKeyEvent *event)
{
	if(locked)
		return true;
	const bool press = event->type() == QEvent::KeyPress;
	const int key = PhysicalKey(event);

	if(key == Qt::Key_F9 || key == Qt::Key_F10)
	{
		if(press && !event->isAutoRepeat())
			ChangeSensitivity(key == Qt::Key_F10 ? 1.1 : 1.0 / 1.1);
		return true;
	}

	if(event->isAutoRepeat())
		return true;

	// Z: the super ability is a short click of both sticks, as on a controller. Holding L3 down
	// while moving reads as sprinting and switches the ability off, so Z never holds them.
	if(key == Qt::Key_Z)
	{
		if(press)
			TapButton(CHIAKI_CONTROLLER_BUTTON_L3 | CHIAKI_CONTROLLER_BUTTON_R3);
		return true;
	}

	// F is △ for the game; if the vehicle keys are on while the player walks (the badge says so),
	// F also puts the keys back to on foot. Getting in is caught by the game's pedal signal.
	// F and G are both △. Getting in switches the keys by itself (the game's pedal signal);
	// in a vehicle △ gets out, so F or G there puts the keys back to on foot.
	if(!chase_clock.isValid())
		chase_clock.start();
	// the pause menu and the map: Esc / P / M open and close them, Backspace and Enter leave them
	if(press && key == Qt::Key_M)
	{
		menu_open = !menu_open;
		map_open = menu_open;
	}
	else if(press && (key == Qt::Key_Escape || key == Qt::Key_P))
	{
		menu_open = !menu_open;
		map_open = false;
	}
	else if(press && key == Qt::Key_Backspace)
		menu_open = map_open = false;
	else if(press && (key == Qt::Key_Return || key == Qt::Key_Enter) && !map_open)
		menu_open = false;

	if(key == Qt::Key_F && press)
		cutscene_drop = -1;	// the player decides now
	if(key == Qt::Key_F && press && menu_open)
		; // a menu button, the keys stay as they are
	else if(key == Qt::Key_F && press && driving)
	{
		driving = false;
		last_exit = chase_clock.elapsed();
		qInfo() << "INSID input: driving mode off (F/G)";
		emit DrivingModeChanged(driving);
	}
	else if(key == Qt::Key_F && press && !driving && InChase()
		&& chase_clock.elapsed() - last_exit > 2000)
	{
		// (not within 2 s of getting out: a second F while climbing out is not a new car)
		// police chase: no pedal signal from the game, so getting in with F / G switches the keys
		driving = true;
		chase_entry = chase_clock.elapsed();
		qInfo() << "INSID input: driving mode on (F/G in a police chase)";
		emit DrivingModeChanged(driving);
	}

	// V: the long touchpad press that puts a vehicle back on the road. One tap is enough,
	// the touchpad is held for the player.
	if(key == Qt::Key_V)
	{
		if(press && !touchpad_long)
		{
			touchpad_long = true;
			HoldButton(CHIAKI_CONTROLLER_BUTTON_TOUCHPAD, true);
			QTimer::singleShot(2000, this, [this]() {
				touchpad_long = false;
				HoldButton(CHIAKI_CONTROLLER_BUTTON_TOUCHPAD, false);
			});
		}
		return true;
	}

	if(press)
		held.insert(key);
	else
		held.remove(key);
	if(key == Qt::Key_W)
	{
		if(press && !driving && cutscene_drop >= 0 && probed_drop != cutscene_drop)
		{
			if(!w_probe->isActive())
				w_probe->start();
		}
		else if(!press)
			w_probe->stop();
	}
	Rebuild();
	return true;
}

void InsidInput::HandleMouseButton(Qt::MouseButton button, bool pressed)
{
	if(locked)
		return;
	int key;
	switch(button)
	{
		case Qt::LeftButton: key = MOUSE_LEFT; break;
		case Qt::RightButton: key = MOUSE_RIGHT; break;
		case Qt::MiddleButton: key = MOUSE_MIDDLE; break;
		case Qt::BackButton: key = MOUSE_BACK; break;
		case Qt::ForwardButton: key = MOUSE_FORWARD; break;
		default: return;
	}
	if(pressed)
		held.insert(key);
	else
		held.remove(key);
	Rebuild();
}

void InsidInput::HandleMouseDelta(double dx, double dy)
{
	if(locked)
		return;
	samples.append(MouseSample{ clock.nsecsElapsed() / 1e6, dx, invert_y ? -dy : dy });
	if(!tick_timer->isActive())
		tick_timer->start();
}

void InsidInput::ReleaseAll()
{
	held.clear();
	samples.clear();
	camera_moving = false;
	stick_x = stick_y = 0;
	tap_buttons = 0;
	tick_timer->stop();
	chiaki_controller_state_set_idle(&state);
}

void InsidInput::TapButton(uint32_t button)
{
	// a short Esc comes here (not through HandleKey): it opens or closes the pause menu
	if(button == CHIAKI_CONTROLLER_BUTTON_OPTIONS)
	{
		menu_open = !menu_open;
		map_open = false;   // Esc on the map closes it
	}
	tap_buttons |= button;
	Rebuild();
	QTimer::singleShot(120, this, [this, button]() {
		tap_buttons &= ~button;
		Rebuild();
	});
}

void InsidInput::HoldButton(uint32_t button, bool down)
{
	if(down)
		tap_buttons |= button;
	else
		tap_buttons &= ~button;
	Rebuild();
}

// The game says through the controller's triggers whether the player is driving: on the gas pedal
// it makes L2 and R2 feel like pedals. StreamSession reads that and calls this, so the keys switch
// by themselves — after cutscenes, in water, on the map, when the game seats or drops the player.
void InsidInput::SetDriving(bool on)
{
	if(driving == on)
		return;
	driving = on;
	cutscene_drop = -1;
	if(on)
		SetCarHint(false);
	qInfo() << "INSID input: driving mode" << (driving ? "on" : "off") << "(game)";
	emit DrivingModeChanged(driving);
	Rebuild();
}

void InsidInput::NoteCarBrake()
{
	if(driving)
		return;
	if(!chase_clock.isValid())
		chase_clock.start();
	if(chase_clock.elapsed() - last_exit < 3000)
		return;
	SetDriving(true);
}

void InsidInput::NoteAfterCutscene(bool gas_only)
{
	if(cutscene_drop < 0)
		return;
	cutscene_drop = -1;	// only the first signal after the cutscene counts
	// no time limit: a cutscene can last minutes (the one with Arnold at the radar station, 23.12: ~1.5 min;
	// 0.47 gave up after 90 s and the keys stayed on foot in the truck)
	if(gas_only && !driving)
	{
		qInfo() << "INSID input: back at the wheel after a cutscene";
		SetDriving(true);
	}
}

void InsidInput::SetCarHint(bool on)
{
	if(on)
		hint_hide->start();
	else
		hint_hide->stop();
	if(car_hint == on)
		return;
	car_hint = on;
	emit CarHintChanged(on);
}

void InsidInput::NoteFootAim()
{
	if(!driving || chase_entry < 0 || !chase_clock.isValid())
		return;
	const qint64 since = chase_clock.elapsed() - chase_entry;
	chase_entry = -1;
	if(since > 3000)
		return;
	qInfo() << "INSID input: on foot after all (aiming right after F in a chase)";
	SetDriving(false);
}

void InsidInput::NoteGasAlone(bool gas_only)
{
	if(!gas_only || driving)
	{
		gas_hold->stop();
		return;
	}
	if(!gas_hold->isActive())
		gas_hold->start();
}

void InsidInput::NoteLeftTrigger(bool off)
{
	// in a vehicle the game keeps the triggers on (L2 the brake, R2 the gas or the gun); a cutscene, a death or
	// the game putting the player out switches both off. 3 s all off with no menu or map open = on foot again.
	// (L2 alone goes off in a car too, e.g. while a passenger gets in: 0.44 dropped to on foot there.)
	if(!driving || !off)
	{
		l2_off->stop();
		return;
	}
	if(!l2_off->isActive())
		l2_off->start();
}

void InsidInput::NoteTriggerEffect(bool active)
{
	// menus and the map switch the triggers off; anything else means the game is back in play,
	// so a menu INSID still thought open (closed some other way) is forgotten here
	if(!active)
		return;
	menu_open = false;
	if(map_open)
	{
		map_open = false;
		Rebuild();
	}
}

void InsidInput::NoteLightBar(int r, int g, int b)
{
	if(!chase_clock.isValid())
		chase_clock.start();
	const qint64 now = chase_clock.elapsed();
	if(r > 200 && g < 60 && b < 60)
		chase_red = now;
	else if(b > 200 && r < 60 && g < 60)
		chase_blue = now;
}

bool InsidInput::InChase() const
{
	if(!chase_clock.isValid())
		return false;
	// the light bar flips about every 0.7 s in a chase: both colours seen in the last 3 seconds
	const qint64 now = chase_clock.elapsed();
	return now - chase_red < 3000 && now - chase_blue < 3000;
}

void InsidInput::SetLocked(bool lock)
{
	locked = lock;
	held.clear();
	samples.clear();
	camera_moving = false;
	stick_x = stick_y = 0;
	tick_timer->stop();
	Rebuild();
}

void InsidInput::Rebuild()
{
	ChiakiControllerState s;
	chiaki_controller_state_set_idle(&s);
	s.buttons |= tap_buttons;
	if(tap_l2)
		s.l2_state = 0xff;
	bool up = false, down = false, left = false, right = false;

	for(int key : held)
	{
		const Binding *b = nullptr;
		if(driving && !map_open)
			b = FindBinding(driving_layout, sizeof(driving_layout) / sizeof(driving_layout[0]), key);
		if(!b)
			b = FindBinding(foot_layout, sizeof(foot_layout) / sizeof(foot_layout[0]), key);
		if(!b)
			continue;
		switch(b->action)
		{
			case ActButton: s.buttons |= b->button; break;
			case ActL2: s.l2_state = 0xff; break;
			case ActR2: s.r2_state = 0xff; break;
			case ActLeftUp: up = true; break;
			case ActLeftDown: down = true; break;
			case ActLeftLeft: left = true; break;
			case ActLeftRight: right = true; break;
		}
	}

	const int x = (right ? 1 : 0) - (left ? 1 : 0);
	const int y = (down ? 1 : 0) - (up ? 1 : 0);
	const int16_t full = 0x7fff;
	const int16_t diagonal = 0x5a82; // 0x7fff / sqrt(2): diagonals as strong as straight lines
	const int16_t value = (x && y) ? diagonal : full;
	s.left_x = static_cast<int16_t>(x * value);
	s.left_y = static_cast<int16_t>(y * value);

	s.right_x = stick_x;
	s.right_y = stick_y;

	state = s;
	emit StateChanged();
}

void InsidInput::Tick()
{
	// Average speed over the last WINDOW milliseconds. A 125 Hz mouse reports every 8 ms and a
	// 1000 Hz one every 1 ms; averaging smooths the camera instead of jumping between full speed and
	// zero from one report to the next. 8 ms (was 16) halves the delay this adds, about 4 ms now.
	constexpr double WINDOW = 8.0;
	const double now = clock.nsecsElapsed() / 1e6;
	int drop = 0;
	while(drop < samples.size() && samples[drop].t < now - WINDOW)
		drop++;
	if(drop)
		samples.remove(0, drop);

	double sx = 0.0, sy = 0.0;
	for(const auto &m : samples)
	{
		sx += m.dx;
		sy += m.dy;
	}
	const double vx = sx / WINDOW * gain_x;   // pixels per millisecond, with the standard camera speed
	const double vy = sy / WINDOW * gain_y;
	const double speed = std::hypot(vx, vy);
	// at sensitivity 1, about 1500 pixels per second turns the camera at full speed
	const double norm = speed * sensitivity / 1.5;

	// small hand tremor should not move the aim: start a little above the stop level
	if(camera_moving ? norm < 0.012 : norm >= 0.02)
		camera_moving = !camera_moving;

	int16_t new_x = 0, new_y = 0;
	if(camera_moving && speed > 0.0)
	{
		const double magnitude = anti_deadzone + (1.0 - anti_deadzone) * std::min(1.0, std::pow(norm, curve));
		new_x = static_cast<int16_t>(std::clamp(vx / speed * magnitude * 32767.0, -32767.0, 32767.0));
		new_y = static_cast<int16_t>(std::clamp(vy / speed * magnitude * 32767.0, -32767.0, 32767.0));
	}
	if(samples.isEmpty() && !camera_moving)
		tick_timer->stop();

	if(new_x != stick_x || new_y != stick_y)
	{
		stick_x = new_x;
		stick_y = new_y;
		state.right_x = stick_x;
		state.right_y = stick_y;
		emit StateChanged();
	}
}

void InsidInput::ChangeSensitivity(double factor)
{
	sensitivity = std::clamp(sensitivity * factor, 0.1, 10.0);
	settings->SetInsidMouseSensitivity(sensitivity);
	qInfo() << "INSID input: mouse sensitivity" << sensitivity;
}
