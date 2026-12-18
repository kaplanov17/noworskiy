// INSID: macOS-only helpers (implemented in src/insidmac.mm).
//
// Mouse: while a game is on the screen the cursor is frozen in place
// (CGAssociateMouseAndMouseCursorPosition) and the movement is read from the
// raw NSEvent deltas, so the camera turns smoothly and the cursor never leaves
// the window. Same idea as Raw Input + ClipCursor on Windows.
//
// Activity: keeps macOS from throttling the app (App Nap) while a game runs,
// for example when the player switches to another app with Cmd+Tab.

#ifndef INSID_MAC_H
#define INSID_MAC_H

#ifdef __APPLE__

typedef void (*InsidMacMouseCallback)(double dx, double dy, void *user);

// Freezes the cursor at (x, y) in global screen points and starts reporting movement.
// Returns a handle for InsidMacMouseStop, or nullptr if it could not start.
void *InsidMacMouseStart(InsidMacMouseCallback cb, void *user, double x, double y);
// Moves the frozen cursor (for example after the window went full screen).
void InsidMacMousePark(void *handle, double x, double y);
// Stops reporting and gives the cursor back.
void InsidMacMouseStop(void *handle);

// Returns a handle for InsidMacActivityEnd.
void *InsidMacActivityBegin(const char *reason);
void InsidMacActivityEnd(void *handle);

#endif // __APPLE__

#endif // INSID_MAC_H
