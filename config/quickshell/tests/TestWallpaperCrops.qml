pragma ComponentBehavior: Bound
import QtQuick
import qs.services

QtObject {
  readonly property var image: ({
      w: 4000,
      h: 2000
    })
  readonly property var crop: ({
      x: 0.1,
      y: 0.2,
      w: 0.6,
      h: 0.63
    })

  function test_narrowerScreenIsCentered(t) {
    const frame = WallpaperCrops.fitFrame(crop, image, Qt.size(1920, 1080));
    t.near(frame.w * image.w / (frame.h * image.h), 16 / 9, 0.0001, "frame has the screen's ratio");
    t.eq(frame.h, crop.h, "same height as the crop");
    t.eq(frame.y, crop.y);
    t.near(frame.x + frame.w / 2, crop.x + crop.w / 2, 0.0001, "centered in the crop");
  }

  function test_widerScreenGrowsInsideImage(t) {
    const frame = WallpaperCrops.fitFrame({
      x: 0,
      y: 0,
      w: 0.5,
      h: 0.8
    }, image, Qt.size(3440, 1440));
    t.near(frame.w, 1600 * 3440 / 1440 / 4000, 0.0001);
    t.eq(frame.x, 0, "clamped to the left edge");
  }

  function test_tooWideFallsBack(t) {
    t.eq(WallpaperCrops.fitFrame({
      x: 0,
      y: 0,
      w: 1,
      h: 1
    }, image, Qt.size(5120, 1440)), null);
  }

  function test_missingData(t) {
    t.eq(WallpaperCrops.fitFrame(null, image, Qt.size(1920, 1080)), null);
    t.eq(WallpaperCrops.fitFrame(crop, undefined, Qt.size(1920, 1080)), null);
    t.eq(WallpaperCrops.fitFrame(crop, {
      w: 0,
      h: 0
    }, Qt.size(1920, 1080)), null);
    t.eq(WallpaperCrops.fitFrame(crop, image, Qt.size(0, 0)), null);
  }

  function test_frameForCapsDecodeSize(t) {
    const cropsBefore = WallpaperCrops.crops;
    const resolutionsBefore = Wallpapers.resolutions;
    Wallpapers.resolutions = {
      "/w/a.jpg": image
    };
    WallpaperCrops.crops = {
      "/w/a.jpg": crop
    };
    t.eq(WallpaperCrops.frameFor("/w/none.jpg", Qt.size(1920, 1080)), null);
    const small = WallpaperCrops.frameFor("/w/a.jpg", Qt.size(1920, 1080));
    t.near(small.sourceSize.width * small.w, 1920, 1, "decoded so the frame is screen sized");
    const big = WallpaperCrops.frameFor("/w/a.jpg", Qt.size(7680, 4320));
    t.eq(big.sourceSize, Qt.size(4000, 2000), "never decoded above the original size");
    WallpaperCrops.crops = cropsBefore;
    Wallpapers.resolutions = resolutionsBefore;
  }

  function test_magickCropAndKey(t) {
    t.eq(WallpaperCrops.magickCrop(null), "");
    t.eq(WallpaperCrops.magickCrop(crop), "%[fx:round(w*0.600000)]x%[fx:round(h*0.630000)]+%[fx:round(w*0.100000)]+%[fx:round(h*0.200000)]");
    const before = WallpaperCrops.crops;
    WallpaperCrops.crops = {
      "/w/a.jpg": crop
    };
    t.eq(WallpaperCrops.key("/w/b.jpg"), "/w/b.jpg", "uncropped key is the path");
    t.eq(WallpaperCrops.key("/w/a.jpg"), "/w/a.jpg|" + WallpaperCrops.magickCrop(crop));
    WallpaperCrops.crops = before;
  }

  function test_cropChangesThumbnail(t) {
    const cropsBefore = WallpaperCrops.crops;
    const resolutionsBefore = Wallpapers.resolutions;
    Wallpapers.resolutions = {
      "/w/a.jpg": image
    };
    WallpaperCrops.crops = {};
    const plain = Wallpapers.thumbPath("/w/a.jpg");
    WallpaperCrops.crops = {
      "/w/a.jpg": crop
    };
    t.ok(Wallpapers.thumbPath("/w/a.jpg") !== plain, "a crop makes a new thumbnail");
    WallpaperCrops.crops = cropsBefore;
    Wallpapers.resolutions = resolutionsBefore;
  }
}
