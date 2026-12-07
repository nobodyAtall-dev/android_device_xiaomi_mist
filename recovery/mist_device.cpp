// SPDX-License-Identifier: Apache-2.0

#include <errno.h>
#include <linux/input-event-codes.h>
#include <sys/stat.h>
#include <unistd.h>

#include <android-base/logging.h>
#include <fs_mgr/roots.h>
#include <fstab/fstab.h>
#include <private/android_filesystem_config.h>

#include "recovery_ui/device.h"
#include "recovery_ui/screen_ui.h"

namespace {

constexpr char kMetadataMount[] = "/metadata";
constexpr char kOtaMetadataDirectory[] = "/metadata/ota";

// Recovery formats /metadata during a reset. Android normally makes this
// directory on boot, but sideload also needs it before Android has run.
void PrepareOtaMetadata() {
  android::fs_mgr::Fstab mounted;
  android::fs_mgr::Fstab recovery_fstab;
  if (!android::fs_mgr::ReadFstabFromFile("/proc/mounts", &mounted) ||
      !android::fs_mgr::ReadDefaultFstab(&recovery_fstab)) {
    LOG(ERROR) << "Cannot read the mount table or recovery fstab for OTA metadata";
    return;
  }

  const bool mounted_here = !android::fs_mgr::GetEntryForMountPoint(&mounted, kMetadataMount);
  if (mounted_here && !android::fs_mgr::EnsurePathMounted(&recovery_fstab, kMetadataMount)) {
    LOG(ERROR) << "Cannot mount /metadata to prepare OTA snapshots";
    return;
  }

  if (mkdir(kOtaMetadataDirectory, 0750) == 0) {
    if (chown(kOtaMetadataDirectory, AID_ROOT, AID_SYSTEM) != 0) {
      PLOG(ERROR) << "Cannot set ownership on " << kOtaMetadataDirectory;
    }
  } else {
    struct stat existing {};
    if (errno != EEXIST || lstat(kOtaMetadataDirectory, &existing) != 0 ||
        !S_ISDIR(existing.st_mode)) {
      PLOG(ERROR) << "Cannot create " << kOtaMetadataDirectory;
    }
  }

  if (mounted_here && !android::fs_mgr::EnsurePathUnmounted(&recovery_fstab, kMetadataMount)) {
    LOG(ERROR) << "Cannot unmount /metadata after preparing OTA snapshots";
  }
}

class MistRecoveryDevice final : public Device {
 public:
  MistRecoveryDevice() : Device(new ScreenRecoveryUI) {}

  void StartRecovery() override { PrepareOtaMetadata(); }

  bool PostWipeData() override {
    PrepareOtaMetadata();
    return true;
  }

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
