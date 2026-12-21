// INSID: macOS-only helpers, see include/insidmac.h.

#import <AppKit/AppKit.h>
#import <ApplicationServices/ApplicationServices.h>

#include "insidmac.h"

#if __has_feature(objc_arc)
#define INSID_RETAIN(x) (x)
#define INSID_RELEASE(x) do { (x) = nil; } while (0)
#else
#define INSID_RETAIN(x) [(x) retain]
#define INSID_RELEASE(x) do { [(x) release]; (x) = nil; } while (0)
#endif

namespace
{

struct InsidMacMouse
{
	id monitor = nil;
	InsidMacMouseCallback cb = nullptr;
	void *user = nullptr;
};

void ParkCursor(double x, double y)
{
	CGWarpMouseCursorPosition(CGPointMake(x, y));
	// a warp normally ignores the real mouse for a quarter of a second;
	// calling this right after it cancels that pause
	CGAssociateMouseAndMouseCursorPosition(false);
}

}

void *InsidMacMouseStart(InsidMacMouseCallback cb, void *user, double x, double y)
{
	if(!cb)
		return nullptr;
	InsidMacMouse *mouse = new InsidMacMouse;
	mouse->cb = cb;
	mouse->user = user;

	ParkCursor(x, y);
	// the window's blank cursor is not always applied while the cursor is frozen in place,
	// so hide it for the whole app until the mouse is let go (hide / unhide are counted pairs)
	[NSCursor hide];

	const NSEventMask mask = NSEventMaskMouseMoved
		| NSEventMaskLeftMouseDragged
		| NSEventMaskRightMouseDragged
		| NSEventMaskOtherMouseDragged;
	id monitor = [NSEvent addLocalMonitorForEventsMatchingMask:mask handler:^NSEvent *(NSEvent *event) {
		const double dx = [event deltaX];
		const double dy = [event deltaY];
		if(dx != 0.0 || dy != 0.0)
			mouse->cb(dx, dy, mouse->user);
		return event;
	}];
	if(!monitor)
	{
		[NSCursor unhide];
		CGAssociateMouseAndMouseCursorPosition(true);
		delete mouse;
		return nullptr;
	}
	mouse->monitor = INSID_RETAIN(monitor);
	return mouse;
}

void InsidMacMousePark(void *handle, double x, double y)
{
	if(!handle)
		return;
	ParkCursor(x, y);
}

void InsidMacMouseStop(void *handle)
{
	InsidMacMouse *mouse = static_cast<InsidMacMouse *>(handle);
	if(!mouse)
		return;
	if(mouse->monitor)
	{
		[NSEvent removeMonitor:mouse->monitor];
		INSID_RELEASE(mouse->monitor);
	}
	CGAssociateMouseAndMouseCursorPosition(true);
	[NSCursor unhide];
	delete mouse;
}

namespace
{

struct InsidMacActivity
{
	id token = nil;
};

}

void *InsidMacActivityBegin(const char *reason)
{
	// latency critical: no App Nap and no timer coalescing while the game streams;
	// the screen and the computer stay awake even during a long cutscene without input
	const NSActivityOptions options = NSActivityUserInitiated
		| NSActivityLatencyCritical
		| NSActivityIdleDisplaySleepDisabled;
	NSString *why = [NSString stringWithUTF8String:(reason ? reason : "INSID game")];
	id token = [[NSProcessInfo processInfo] beginActivityWithOptions:options reason:why];
	if(!token)
		return nullptr;
	InsidMacActivity *activity = new InsidMacActivity;
	activity->token = INSID_RETAIN(token);
	return activity;
}

void InsidMacActivityEnd(void *handle)
{
	InsidMacActivity *activity = static_cast<InsidMacActivity *>(handle);
	if(!activity)
		return;
	if(activity->token)
	{
		[[NSProcessInfo processInfo] endActivity:activity->token];
		INSID_RELEASE(activity->token);
	}
	delete activity;
}
