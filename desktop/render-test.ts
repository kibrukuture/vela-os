/** Headless render test for the Vela desktop chrome. */
import { join } from "node:path";
import { runExamples } from "../ui/harness";

const root = import.meta.dir;
const out = process.env.OUT ?? "/out";

runExamples(
  [
    { file: join(root, "examples", "desktop.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "chrome.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "desktop_loop.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "dock_hover.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "windows.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "workspaces.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "resize.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "lock.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "apps.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "calculator.vela"), width: 320, height: 400 },
    { file: join(root, "examples", "editor.vela"), width: 420, height: 300 },
    { file: join(root, "examples", "dock_actions.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "menu_bar.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "dialog.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "browser_entry.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "status_bar.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "theme_switch.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "files_render.vela"), width: 640, height: 400 },
    { file: join(root, "examples", "settings_app.vela"), width: 480, height: 260 },
    { file: join(root, "examples", "dock_menu.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "package_center.vela"), width: 480, height: 320 },
    { file: join(root, "examples", "icons.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "terminal_window.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "control_center.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "themes.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "installer.vela"), width: 720, height: 480 },
    { file: join(root, "examples", "launcher.vela"), width: 720, height: 480 },
  ],
  out,
);
