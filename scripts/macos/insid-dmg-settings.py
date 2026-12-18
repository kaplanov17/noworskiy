# dmgbuild settings for the INSID installer window: INSID.app beside a shortcut to the
# Applications folder, over a background that says to drag one onto the other.
# Pass -D app=<path to INSID.app> -D background=<background.tiff>
import os.path

app = defines["app"]
app_name = os.path.basename(app)

format = "UDZO"
files = [app]
# Russian name, the background asks to drag INSID into «Программы»
symlinks = {"Программы": "/Applications"}
icon = os.path.join(app, "Contents", "Resources", "insid.icns")

background = defines["background"]
window_rect = ((200, 120), (660, 400))
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
default_view = "icon-view"
icon_size = 112
text_size = 13
icon_locations = {
    app_name: (180, 190),
    "Программы": (480, 190),
}
