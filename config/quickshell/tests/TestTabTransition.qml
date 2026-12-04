pragma ComponentBehavior: Bound
import QtQuick
import qs.components

Item {
  id: suite

  property string tab: "a"
  property bool live: true

  TabTransition {
    id: ordered
    current: suite.tab
    order: ["a", "b", "c"]
    animate: suite.live
  }

  TabTransition {
    id: ranked
    rank: key => key.length
  }

  function reset() {
    suite.live = true;
    suite.tab = "a";
    ordered.snap();
  }

  function test_directionFollowsOrder(t) {
    reset();
    suite.tab = "c";
    t.eq([ordered.direction, ordered.shown], [1, "a"], "forward, old tab stays until the swap");
    ordered.snap();
    suite.tab = "b";
    t.eq(ordered.direction, -1, "backward from the shown tab");
    ordered.snap();
    t.eq([ordered.shown, ordered.fade, ordered.slide], ["b", 1, 0]);
    reset();
  }

  function test_customRank(t) {
    ranked.current = "xx";
    ranked.snap();
    ranked.current = "x";
    t.eq(ranked.direction, -1);
    ranked.current = "xxxx";
    t.eq(ranked.direction, 1);
    ranked.snap();
  }

  function test_animateOffSnaps(t) {
    reset();
    suite.live = false;
    suite.tab = "c";
    t.eq([ordered.shown, ordered.fade, ordered.slide], ["c", 1, 0]);
    reset();
  }

  function test_axis(t) {
    ranked.vertical = false;
    ranked.slide = 10;
    t.eq([ranked.slideX, ranked.slideY], [10, 0]);
    ranked.vertical = true;
    t.eq([ranked.slideX, ranked.slideY], [0, 10]);
    ranked.vertical = false;
    ranked.snap();
  }
}
