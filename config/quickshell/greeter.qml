//@ pragma Env QSG_RENDER_LOOP=basic
pragma ComponentBehavior: Bound
import Quickshell
import qs.modules.greeter

ShellRoot {
  settings.watchFiles: false

  Greeter {}
}
