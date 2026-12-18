// INSID: raw (relative) mouse movement for the stream window.

#include <insidrawmouse.h>

#include <QCoreApplication>
#include <QWindow>
#include <QDebug>

#ifdef Q_OS_WIN
#ifndef NOMINMAX
#define NOMINMAX
#endif
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#endif

#ifdef Q_OS_MACOS
#include <insidmac.h>
#endif

InsidRawMouse::InsidRawMouse(QObject *parent)
	: QObject(parent)
{
#ifdef Q_OS_WIN
	QCoreApplication::instance()->installNativeEventFilter(this);
#endif
}

InsidRawMouse::~InsidRawMouse()
{
	Stop();
#ifdef Q_OS_WIN
	if(QCoreApplication::instance())
		QCoreApplication::instance()->removeNativeEventFilter(this);
#endif
}

bool InsidRawMouse::Start(QWindow *window)
{
#ifdef Q_OS_WIN
	if(active)
		return true;
	this->window = window;
	RAWINPUTDEVICE rid = {};
	rid.usUsagePage = 0x01; // generic desktop
	rid.usUsage = 0x02;     // mouse
	rid.dwFlags = 0;
	rid.hwndTarget = reinterpret_cast<HWND>(window->winId());
	if(!RegisterRawInputDevices(&rid, 1, sizeof(rid)))
	{
		qWarning() << "INSID input: raw mouse is not available, error" << GetLastError();
		return false;
	}
	active = true;
	ClipToCenter();
	return true;
#elif defined(Q_OS_MACOS)
	if(active)
		return true;
	this->window = window;
	const QPoint center = window->mapToGlobal(QPoint(window->width() / 2, window->height() / 2));
	mac_mouse = InsidMacMouseStart(&InsidRawMouse::MacDelta, this, center.x(), center.y());
	if(!mac_mouse)
	{
		qWarning() << "INSID input: the macOS mouse capture is not available";
		return false;
	}
	active = true;
	// keep the frozen cursor in the middle of the window when it moves, is resized or goes full screen,
	// so clicks always land on the game and never on another program
	connect(window, &QWindow::xChanged, this, &InsidRawMouse::ParkMacCursor);
	connect(window, &QWindow::yChanged, this, &InsidRawMouse::ParkMacCursor);
	connect(window, &QWindow::widthChanged, this, &InsidRawMouse::ParkMacCursor);
	connect(window, &QWindow::heightChanged, this, &InsidRawMouse::ParkMacCursor);
	return true;
#else
	Q_UNUSED(window);
	return false;
#endif
}

void InsidRawMouse::Stop()
{
#ifdef Q_OS_WIN
	if(!active)
		return;
	active = false;
	RAWINPUTDEVICE rid = {};
	rid.usUsagePage = 0x01;
	rid.usUsage = 0x02;
	rid.dwFlags = RIDEV_REMOVE;
	rid.hwndTarget = nullptr;
	RegisterRawInputDevices(&rid, 1, sizeof(rid));
	ClipCursor(nullptr);
#elif defined(Q_OS_MACOS)
	if(!active)
		return;
	active = false;
	if(window)
		disconnect(window, nullptr, this, nullptr);
	InsidMacMouseStop(mac_mouse);
	mac_mouse = nullptr;
#endif
}

void InsidRawMouse::ParkMacCursor()
{
#ifdef Q_OS_MACOS
	if(!active || !window || !mac_mouse)
		return;
	const QPoint center = window->mapToGlobal(QPoint(window->width() / 2, window->height() / 2));
	InsidMacMousePark(mac_mouse, center.x(), center.y());
#endif
}

void InsidRawMouse::MacDelta(double dx, double dy, void *user)
{
	InsidRawMouse *self = static_cast<InsidRawMouse *>(user);
	if(self && self->active)
		emit self->Delta(dx, dy);
}

void InsidRawMouse::ClipToCenter()
{
#ifdef Q_OS_WIN
	if(!window)
		return;
	// keep the (hidden) cursor locked in the middle of the window,
	// so clicks always land on the stream and never on another program
	HWND hwnd = reinterpret_cast<HWND>(window->winId());
	RECT client;
	if(!GetClientRect(hwnd, &client))
		return;
	POINT center = { (client.right - client.left) / 2, (client.bottom - client.top) / 2 };
	ClientToScreen(hwnd, &center);
	RECT clip = { center.x, center.y, center.x + 1, center.y + 1 };
	ClipCursor(&clip);
	clip_timer.start();
#endif
}

bool InsidRawMouse::nativeEventFilter(const QByteArray &event_type, void *message, qintptr *result)
{
	Q_UNUSED(result);
#ifdef Q_OS_WIN
	if(!active || event_type != "windows_generic_MSG")
		return false;
	MSG *msg = static_cast<MSG *>(message);
	if(msg->message != WM_INPUT)
		return false;
	RAWINPUT raw;
	UINT size = sizeof(raw);
	if(GetRawInputData(reinterpret_cast<HRAWINPUT>(msg->lParam), RID_INPUT, &raw, &size, sizeof(RAWINPUTHEADER)) == static_cast<UINT>(-1))
		return false;
	if(raw.header.dwType == RIM_TYPEMOUSE && !(raw.data.mouse.usFlags & MOUSE_MOVE_ABSOLUTE))
	{
		const LONG dx = raw.data.mouse.lLastX;
		const LONG dy = raw.data.mouse.lLastY;
		if(dx || dy)
			emit Delta(static_cast<double>(dx), static_cast<double>(dy));
	}
	if(!clip_timer.isValid() || clip_timer.elapsed() > 250)
		ClipToCenter();
	// let Windows finish its own handling of WM_INPUT
	return false;
#else
	Q_UNUSED(event_type);
	Q_UNUSED(message);
	return false;
#endif
}
