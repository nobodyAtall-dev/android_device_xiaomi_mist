# Rebuild Mist on a fresh LineageOS checkout

Install the LineageOS Linux build prerequisites, including Google’s `repo` tool, and configure GitHub access for the Mist repositories.

## Build from the pinned source snapshot

Clone this repository next to an empty build directory. Keep this copy outside the build directory because the pinned snapshot checks out the Mist device tree at the build’s commit, which predates these instructions.

```bash
git clone -b lineage-23.2 https://github.com/nobodyAtall-dev/android_device_xiaomi_mist.git mist-rebuild
mkdir lineage
cd lineage
repo init --standalone-manifest -u "file://$(realpath ../mist-rebuild/rebuild/pinned-source.xml)"
repo sync
bash ../mist-rebuild/rebuild/apply.sh "$PWD"
source build/envsetup.sh
lunch lineage_mist-bp4a-userdebug
m bacon -j6
```

The ZIP and recovery images go into `out/target/product/mist/`. The manifest pins the project commits, and `apply.sh` restores the two audio UAPI changes on top of those commits. Build timestamps can change the generated ZIP’s checksum.

## Build from current branches

In a fresh source directory, run `repo init -u https://github.com/LineageOS/android.git -b lineage-23.2`. Copy [mist.xml](mist.xml) to `.repo/local_manifests/mist.xml` before running `repo sync`. Apply the patches and run the same build commands from the pinned workflow. The manifest checks out the prebuilt kernel at `kernel/xiaomi/mist-prebuilt`, the path expected by `BoardConfig.mk`.


## Build with the Mist source kernel

Use the [Mist source-kernel guide](https://github.com/nobodyAtall-dev/local_manifest_mist/tree/lineage-23.2/kernel)
to sync the kernel and Qualcomm module sources, install Clang, and run
`apply.sh "$PWD" --source-kernel`. Set `MIST_BUILD_FROM_SOURCE=true`
for the LineageOS build. Vanilla and GApps use the same kernel inputs.
