// SPDX-License-Identifier: Apache-2.0

#include <linux/input-event-codes.h>

#include "recovery_ui/device.h"
#include "recovery_ui/screen_ui.h"

namespace {

class MistRecoveryDevice final : public Device {
 public:
  MistRecoveryDevice() : Device(new ScreenRecoveryUI) {}

  int HandleMenuKey(int key, bool visible) override {
    // A swipe moves the highlight even when all menu items already fit on screen.
    switch (key) {
      case KEY_SCROLLUP:
        key = KEY_UP;
        break;
      case KEY_SCROLLDOWN:
        key = KEY_DOWN;
        break;
    }
    return Device::HandleMenuKey(key, visible);
  }
};

}  // namespace

Device* make_device() {
  return new MistRecoveryDevice;
}
