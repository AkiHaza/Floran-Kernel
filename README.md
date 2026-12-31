# Floran Kernel

基于 GitHub Actions 的 Android 6.1 GKI 内核自动构建工作流，面向 `sm8650` / `pineapple` 内核源码及其 Oplus GKI 配置。

工作流会拉取指定 ROM 的内核源码，按需集成 KernelSU、SUSFS、Droidspaces、网络功能等组件，最终通过 AnyKernel3 打包为可刷写的 ZIP；也可自动创建 GitHub Release。

> [!WARNING]
> 内核与模块源码、ROM、设备及固件版本必须相互匹配。刷写内核存在无法启动、数据丢失或其他不可预期风险，请自行确认兼容性并提前备份数据。

## 功能特性

- 支持多个 ROM 内核源码：
  - YAAP（Android 16 / 17）
  - LineageOS（Android 16 / 17）
  - crDroid（Android 16 / 17）
  - PixelOS
  - DerpFest（Android 17）
  - AOSPA（Android 17）
- 支持多种 Root 内核方案：
  - KernelSU Official
  - KernelSU-Next
  - BakaSU
  - 上述方案的 SUSFS 变体（部分组合）
  - 不集成 KernelSU
- 可选功能：
  - NoMount 内置配置（默认关闭，需内核源码已集成驱动）
  - BBR、ECN 与 FQ 队列调度
  - IPSet 与 IPv6 NAT
  - Droidspaces 容器支持
  - Droidspaces Extended：额外启用虚拟 HCI、systemd-coredump 相关配置及 Lindroid EVDI DRM
  - Docker 容器支持（单一开关，默认关闭；⚠️ 部分机型有 bootloop 风险，详见 `patch/docker.config` 头注释）
- 使用 AOSP Clang 编译：Android 17 源码使用 `clang-r596125`，Android 16 源码使用 `clang-r563880c`
- 通过 AnyKernel3 输出可刷写 ZIP
- 支持上传 Actions Artifact，并可自动创建 GitHub Release

## 使用方法

### 单独构建

1. Fork 本仓库。
2. 打开仓库的 **Actions** 页面。
3. Android 16 内核选择 **Build Android16 Kernel**；Android 17 内核选择 **Build Android17 Kernel**。
4. 点击 **Run workflow**，按需填写构建参数。
5. 等待工作流完成：
   - 可在对应工作流运行页面的 **Artifacts** 下载 ZIP；
   - 若启用了 `Create GitHub Release`，可在仓库的 **Releases** 页面下载 ZIP。

### 构建参数

| 参数 | 说明 |
|---|---|
| `Build Android16 Kernel` | 选择并构建 `YAAP`、`LineageOS`、`Crdroid` 或 `PixelOS` 内核；该工作流提供 Droidspaces 等通用选项。 |
| `Build Android17 Kernel` | 选择并构建 `YAAP`、`DerpFest`、`LineageOS`、`Crdroid` 或 `AOSPA` 内核；Android 17 工作流固定使用 `clang-r596125`。 |
| `ROM Kernel Source Code` / `Android 17 Kernel Source Code` | 在对应 Android 版本的工作流中选择内核源码；ROM 选项不带版本后缀，由工作流内部的 `android_version` 区分源码分支与工具链。 |
| `KernelSU Version` | 选择 KernelSU 集成方案，或选择 `None` 构建非 KernelSU 内核。 |
| `ksu_branch` | 单独构建时指定所选 KernelSU 方案的源码分支；留空使用默认值。例如 BakaSU 可填写 `sync-up`。 |
| `bakasu_branch` / `kernelsu_next_branch` | 矩阵构建中分别覆盖 BakaSU、KernelSU-Next 的源码分支，互不影响；留空使用各自默认值。 |
| `susfs_dev` | 布尔开关，默认关闭；开启使用 6.1 的 `gki-android14-6.1-dev` 分支，关闭使用 `gki-android14-6.1` 稳定分支。仅带 `susfs` 的方案使用此参数。 |
| `enable_lineage_selinux_hide` | 勾选 `enable lineage selinux hide` 后集成 [Yukari 的 Lineage SELinux 补丁](#lineage-selinux-hide)。默认关闭，需选择 KernelSU 方案。 |
| `nomount` | 勾选 `Enable NoMount Built-in Support` 后向 `gki_defconfig` 追加 `CONFIG_NOMOUNT=y`，默认关闭。 |
| `Enable IPSET & IPv6_NAT` | 启用 IPSet、IPv6 NAT 及相关 Netfilter 配置。 |
| `Enable BBR & ECN` | 启用 BBR、ECN 与 FQ。 |
| `Droidspaces Container Support` | 选择 `none`、`standard` 或 `extended` 容器支持。YAAP 不应用 Droidspaces 补丁。 |
| `Docker Container Support` | ⚠️ DANGER：追加 `patch/docker.config` 单一片段（namespaces/cgroup v2/USER_NS/overlay/btrfs），可能导致部分机型 bootloop。 |
| `Custom Kernel Name` | 设置内核附加版本名。脚本会自动补上 `-` 前缀。 |
| `创建 GitHub Release？` | 是否在构建成功后创建并上传 GitHub Release。 |

## Telegram 构建推送

在 GitHub 仓库的 **Settings → Secrets and variables → Actions → New repository secret** 中添加：

- `TELEGRAM_BOT_TOKEN`：由 @BotFather 创建的机器人 Token。
- `TELEGRAM_CHAT_ID`：目标群组的数字 Chat ID；先将机器人加入群组并允许其发言。私有超级群消息链接 `https://t.me/c/1234567890/42` 对应的 Chat ID 是 `-1001234567890`；请使用目标群的消息链接，不要使用邀请链接或机器人 ID。
- `TELEGRAM_MESSAGE_THREAD_ID`：可选，默认话题 ID 为 `8`。如需发送到其他话题，填写对应的消息线程 ID。

只有 [Matrix Build](.github/workflows/matrixbuild.yml) 会在构建和发布结束后推送一条消息。工作流内的 `Notify Telegram` 任务将各 ROM 与 KernelSU 组合的结果、特性支持分成两个可折叠的引用块。点击构建编号可查看日志，发布成功时可通过 `Download: GitHub Release` 打开下载页。未配置 Bot Token 或 Chat ID 时跳过推送；推送失败也不会改变内核构建结果。

`YAAP支持版本` 取自推送时 [YAAP 的 waffle OTA 清单](https://github.com/yaap/ota-info/blob/full-signed-1/waffle/waffle.json) 中最新 ZIP 文件名的日期（`YYYYMMDD`）。获取失败时显示「暂未获取」，其余内容照常推送。该日期仅供版本对照，不代表已通过兼容性测试。

## ROM 源码与分支

单独构建工作流使用以下上游与分支：

矩阵构建包含 `YAAP-17`、`Crdroid-17` 和 `LineageOS`。YAAP-17 与 Crdroid-17 使用 Android 17 的 `clang-r596125`，LineageOS 使用 Android 16 的 `clang-r563880c`。YAAP-17 跳过 Droidspaces 与通用性能优化。AOSPA（Android 17）和 crDroid（Android 16）仍可通过单独构建工作流选择。

Android 17 使用的 Clang 工具链产物：[`clang-r596125.tar.gz`](https://github.com/AkiHaza/Floran-Kernel/releases/download/toolchain-r596125/linux-x86-refs_heads_android17-release-clang-r596125.tar.gz)

| Android 版本 | ROM 源码 | Kernel 仓库 / 分支 | Modules 仓库 / 分支 |
|---|---|---|---|
| 16 | YAAP | [`AkiHaza/android_kernel_oneplus_sm8650`](https://github.com/AkiHaza/android_kernel_oneplus_sm8650) / `sixteen` | [`AkiHaza/android_kernel_oneplus_sm8650-modules`](https://github.com/AkiHaza/android_kernel_oneplus_sm8650-modules) / `sixteen` |
| 17 | YAAP | [`AkiHaza/android_kernel_oneplus_sm8650`](https://github.com/AkiHaza/android_kernel_oneplus_sm8650) / `seventeen` | [`AkiHaza/android_kernel_oneplus_sm8650-modules`](https://github.com/AkiHaza/android_kernel_oneplus_sm8650-modules) / `seventeen` |
| 16 | LineageOS | [`LineageOS/android_kernel_oneplus_sm8650`](https://github.com/LineageOS/android_kernel_oneplus_sm8650) / `lineage-23.2` | [`LineageOS/android_kernel_oneplus_sm8650-modules`](https://github.com/LineageOS/android_kernel_oneplus_sm8650-modules) / `lineage-23.2` |
| 17 | LineageOS | [`LineageOS/android_kernel_oneplus_sm8650`](https://github.com/LineageOS/android_kernel_oneplus_sm8650) / `lineage-24.0` | [`LineageOS/android_kernel_oneplus_sm8650-modules`](https://github.com/LineageOS/android_kernel_oneplus_sm8650-modules) / `lineage-24.0` |
| 16 | Crdroid | [`crdroidandroid/android_kernel_oneplus_sm8650`](https://github.com/crdroidandroid/android_kernel_oneplus_sm8650) / `16.0` | [`crdroidandroid/android_kernel_oneplus_sm8650-modules`](https://github.com/crdroidandroid/android_kernel_oneplus_sm8650-modules) / `16.0` |
| 17 | Crdroid | [`crdroidandroid/android_kernel_oneplus_sm8650`](https://github.com/crdroidandroid/android_kernel_oneplus_sm8650) / `17.0` | [`crdroidandroid/android_kernel_oneplus_sm8650-modules`](https://github.com/crdroidandroid/android_kernel_oneplus_sm8650-modules) / `17.0` |
| 16 | PixelOS | [`PixelOS-Devices/android_kernel_oneplus_sm8650`](https://github.com/PixelOS-Devices/android_kernel_oneplus_sm8650) / `sixteen-qpr2` | [`PixelOS-Devices/android_kernel_oneplus_sm8650-modules`](https://github.com/PixelOS-Devices/android_kernel_oneplus_sm8650-modules) / `sixteen-qpr2` |
| 17 | DerpFest | [`ppanzenboeck/android_kernel_oneplus_sm8650`](https://github.com/ppanzenboeck/android_kernel_oneplus_sm8650) / `lineage-23.2` | [`ppanzenboeck/android_kernel_oneplus_sm8650-modules`](https://github.com/ppanzenboeck/android_kernel_oneplus_sm8650-modules) / `derp16.2-arb` |
| 17 | AOSPA | [`aospa-op12/android_kernel_oneplus_sm8650`](https://github.com/aospa-op12/android_kernel_oneplus_sm8650) / `standalone` | [`aospa-op12/android_kernel_oneplus_sm8650-modules`](https://github.com/aospa-op12/android_kernel_oneplus_sm8650-modules) / `standalone` |

在 **Build Android17 Kernel** 中，DerpFest、LineageOS 与 AOSPA 可选择 `standard` 或 `extended` Droidspaces 支持。YAAP 会忽略此选项。

AOSPA 的模块源码放在内核目录内的 `sm8650/sm8650-modules`，与其独立构建版 Makefile 的目录约定一致。选择 `None` 时，工作流会移除源码预置的 KernelSU Kconfig/Makefile 引用，避免未初始化的 KernelSU 子模块阻断配置生成；已有 KernelSU 源码及子模块声明会保留。当前 ZIP 仅替换内核 `Image`，不会重新构建或替换设备现有模块，因此仍须匹配对应 ROM 的模块 ABI。

## KernelSU 与 SUSFS

可选择下列 KernelSU 方案：

| 选项 | 内容 |
|---|---|
| `KernelSU-Official` | 官方 KernelSU |
| `KernelSU-Official-susfs` | 官方 KernelSU + SUSFS |
| `KernelSU-Next` | KernelSU-Next |
| `KernelSU-Next-susfs` | KernelSU-Next + SUSFS |
| `BakaSU` | BakaSU |
| `BakaSU-susfs` | BakaSU + SUSFS |
| `None` | 不集成 KernelSU |

单独构建可通过 `ksu_branch` 覆盖所选方案的分支。例如选择 `BakaSU-susfs` 并填写 `ksu_branch=sync-up`，即可使用 BakaSU 的 `sync-up` 分支。矩阵构建通过 `bakasu_branch` 和 `kernelsu_next_branch` 分别设置两个方案，避免将 BakaSU 的分支名套用到 KernelSU-Next。留空时，KernelSU Official、BakaSU 使用 `main`；KernelSU-Next 使用现有 pershoot 仓库的 `dev-susfs`。选择 `None` 时忽略分支输入。

工作流使用 `git clone --branch` 拉取所选 KernelSU 分支；仓库或分支无法获取时由 Git 命令直接报错。Actions 日志与摘要记录克隆分支和提交，克隆保留完整提交历史，供 KernelSU 计算版本号。

选择带 `susfs` 的方案时，工作流固定使用 [simonpunk/susfs4ksu](https://gitlab.com/simonpunk/susfs4ksu) 的 `android14-6.1` 分支系列。`susfs_dev` 只控制是否使用 dev 分支，不支持填写自定义分支名；ROM 的 Android 16 / 17 版本不影响此选择。

| `susfs_dev` 开关 | SUSFS 分支 |
|---|---|
| 关闭 / `false`（默认） | `gki-android14-6.1` |
| 开启 / `true` | `gki-android14-6.1-dev` |

例如单独构建填写 `ksu_branch=sync-up` 并勾选 `susfs_dev`，或矩阵构建填写 `bakasu_branch=sync-up` 并勾选 `susfs_dev`。稳定版与 dev 版均使用补丁文件 `50_add_susfs_in_gki-android14-6.1.patch`，文件名不附加 `-dev`；官方 SUSFS 方案与其他方案使用同一开关。

单独构建与矩阵构建通过 `.github/actions/kernel-integrations/action.yml` 集成 KernelSU 和 SUSFS。`KernelSU-Official-susfs` 还会直接应用上游 `KernelSU/10_enable_susfs_for_ksu.patch`。除下述 Lineage SELinux hide 的配置检查外，工作流不额外核验最终配置、编译产物或符号表。

SUSFS 内核补丁适配代码内嵌在上述工作流 Action 中：它在临时目录里应用补丁，并保留对 `fs/exec.c`、`clone_mnt()` 和相关声明差异的适配。若有未解决的冲突，构建会保留 `.rej` 文件并终止，不会将临时目录中的未完成补丁写回内核源码。

工作流会尝试应用 SUSFS 可选辅助函数补丁，让辅助函数与调用方使用同一个 `CONFIG_KSU_SUSFS_PRIORITY_UID_FILTER` 开关。此补丁和 IPv6 NAT 兼容补丁应用失败时，工作流会继续执行，后续编译错误仍会终止构建。

刷入集成 KernelSU 的内核后，请安装与所选方案相对应的管理器：

- [KernelSU](https://github.com/tiann/KernelSU)
- [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next)
- [BakaSU](https://github.com/Baka-SU/BakaSU)

## Lineage SELinux hide

Android 16、Android 17 单独构建和矩阵构建均提供 `enable lineage selinux hide`。关闭时不会下载或应用 Yukari 补丁。开启时，矩阵中的所有组合都会使用该选项；单独构建若选择 `None`，工作流会在下载源码前报错。

工作流在 KernelSU 和可选的 SUSFS 集成完成后，应用 [Yukari `Kernel-SElinux` 分支的内核补丁](https://github.com/AkiHaza/Yukari/blob/3bda038cde003dfb26ad0e24afc8098ce49e13ad/patches/selinux/README.zh-CN.md)。带 `-susfs` 的方案还会检查并适配 SUSFS 的上下文查询路径。官方 SUSFS 补丁已替换驱动解析器时，只引入 Yukari 的配置项和 SUSFS 适配器。针对官方 KernelSU `3881342` 移动的代码块，工作流仅在开启此选项且 `rules.c` 与 SUSFS 补丁均匹配已验证版本时使用兼容处理，并验证处理后的文件。补丁不匹配或最终 `out/.config` 中缺少 `CONFIG_KSU_YUKARI_LINEAGE=y` 时，构建会停止。

此选项只控制编译。使用时仍需在对应的 KernelSU 管理器中开启 **SELinux Hide**。过滤仅影响应用查询特定 Lineage 类型时的结果，不修改已加载的 SELinux 策略，也不读取 Yukari WebUI 的目标应用列表。

## NoMount 内置支持

Android 16、Android 17 单独构建和矩阵构建均提供 `nomount` 开关，独立于 KernelSU 方案和 SUSFS。工作流只追加配置，不下载或集成 NoMount 驱动。所选内核源码需已支持 `CONFIG_NOMOUNT`，否则该配置不会生效。ZIP 文件名不变，Release 说明仅列出开关状态。

即使内核已内置驱动，如需使用 NoMount 管理模块，仍需通过兼容的管理器安装 [NoMount 元模块](https://github.com/maxsteeel/nomount/releases) 并重启。

## Droidspaces 容器支持

| 模式 | 内容 |
|---|---|
| `none` | 不添加 Droidspaces 相关功能。 |
| `standard` | 启用 PID、IPC、挂载命名空间、SysV IPC、POSIX 消息队列、NTSync 等基础容器支持。 |
| `extended` | 在标准支持基础上，额外启用虚拟 HCI、Lindroid EVDI DRM，以及相关扩展配置。 |

> [!NOTE]
> Droidspaces 基础和扩展补丁跳过 YAAP。其他 ROM（包括 DerpFest）和矩阵构建在这些补丁应用失败时仍会继续，相关功能可能不完整。

## 输出文件命名

单独构建的 ZIP 大致遵循：

```text
<ROM 源码>-A<Android 版本>-<KSU 方案>[-dss|-dss-ext][-docker]-<UTC 月日>.zip
```

其中：

- `A16` / `A17`：对应工作流的 Android 版本；Actions Artifact 与 Release 也会显示版本，便于区分同名 ROM。
- `dss`：Droidspaces Standard
- `dss-ext`：Droidspaces Extended
- `docker`：启用 Docker 容器支持

## 本地构建

工作流使用的主要依赖如下：

```bash
sudo apt update
sudo apt install -y \
  bc bison flex libssl-dev libelf-dev libdw-dev build-essential \
  lz4 git python3 curl dwarves cpio gcc-aarch64-linux-gnu
```

编译 Android 17 内核时使用 Release 中的 `clang-r596125` 工具链产物，Android 16 内核使用 `clang-r563880c`，并执行：

```bash
make O=out gki_defconfig vendor/pineapple_GKI.config vendor/oplus/pineapple_GKI.config
make -j"$(nproc)" O=out Image
```

完整的源码拉取、补丁应用、KernelSU/SUSFS 集成与打包步骤，请以 [`.github/workflows/build-android16.yml`](.github/workflows/build-android16.yml)（Android 16）和 [`.github/workflows/build-android17.yml`](.github/workflows/build-android17.yml)（Android 17）为准；两者共享 [`.github/workflows/build-kernel.yml`](.github/workflows/build-kernel.yml) 中的构建逻辑。

## 致谢

- [AnyKernel3](https://github.com/AkiHaza/AnyKernel3)
- [KernelSU](https://github.com/tiann/KernelSU)
- [KernelSU-Next](https://github.com/KernelSU-Next/KernelSU-Next)
- [BakaSU](https://github.com/Baka-SU/BakaSU)
- [SUSFS4KSU](https://gitlab.com/simonpunk/susfs4ksu)
- 各 ROM、内核源码及补丁项目的维护者
