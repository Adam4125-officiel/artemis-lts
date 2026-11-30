# artemis-lts: security review of the AI 3D mode (DECISIONS 8)

Reviewed: `master` at `117d51b7` (v1.0.0-rc.1) and the published rc.1 release APKs. Read-only review: no code
changed and no Gradle build run. Line references are to that commit.

## Summary (plain English)

1. The 3D mode is **off by default**, and only the user can turn it on: in Settings or in a profile they made in the app. The host cannot switch it on.
2. Even when it is off, the app still **loads the OpenCV native library (23 MB) at the start of every stream**. The AI model and AI engine are not loaded.
3. A host only controls the pixels, and they are always shrunk to a fixed 256×256 image first. I found **no way for a host to get more than a wrong-looking 3D effect**. Some lifecycle bugs could crash the app or make it hang when 3D is on.
4. The cost is size: these libraries and the model make up **about 75% of each per-device APK** (30 of 40 MB on arm64) and **85% of the universal APK**. The libraries are one minor version behind their latest patch releases.
5. Recommendation: **keep it (it is already off by default)**, with small fixes: load OpenCV only when 3D is on, shut it down safely, and bump to the latest patch releases. Drop it later only if size becomes a real problem.

---

## 1. What the feature does and how it is enabled

**What it does.** The "AI SBS 3D" mode turns the host's 2D video into side-by-side stereo 3D, for VR headsets and 3D
displays. Steps for each video frame:
- The decoded frame goes to a `SurfaceTexture`. It is drawn into a 256×256 offscreen buffer and read back to the CPU.
- A depth model estimates depth: MiDaS v2, int8, file `assets/midas-midas-v2-w8a8.tflite`. The model file says
  "Created by Qualcomm AI Hub". It was added in commit `bb472d64`; the feature itself in `08dd5406`.
- OpenCV smooths the depth map over time.
- A shader shifts each pixel by its depth to draw a left-eye view and a right-eye view.

There are two variants:
- "AI SBS 3D" (game mode): continuous rendering, using the latest depth map available.
- "AI SBS 3D Movie": the GL thread waits for a fresh depth map on every frame.

Main code:
- `app/src/main/java/com/limelight/utils/Stereo3DRenderer.java` (1148 lines)
- `utils/ShaderUtils.java` (GLSL strings)
- `utils/ReflectivePaddingInt8Minimal.java` (OpenCV pre-processing)
- `ui/StreamContainer.java` (picks 2D or 3D)

**How the user turns it on.**
- Settings → "Render Mode" (`render_mode_list`), a `ListPreference` with values 0/1/2 (`res/xml/preferences.xml:166-173`,
  `res/values/arrays.xml:165-174`).
- Three sliders tune the effect: `parallax_depth`, `convergence_ratio`, `balance_shift` (`preferences.xml:174-206`).

**Default: OFF.**
- The XML default is `"0"` (2D) (`preferences.xml:167`). The code falls back to `"0"` when the key is missing
  (`preferences/PreferenceConfiguration.java:893-895`).
- `StreamContainer.mapIntToStreamMode` maps any out-of-range value to 2D (`ui/StreamContainer.java:219-226`).

**Every path that can set it.**
- `PreferenceConfiguration.readPreferences` reads through `ProfilesManager.getOverlayingSharedPreferences`
  (`PreferenceConfiguration.java:582` ff.). An active **settings profile** can therefore override it
  (`profiles/ProfilesManager.java:200-207, 227-230`).
- Profiles are created only in the app:
  - `EditProfileActivity.java:74` snapshots the current prefs.
  - They are stored in the app-private `files/profiles/profiles.json` (`ProfilesManager.java:30-31, 68-86`).
  - There is no profile import or export, no `OPEN_DOCUMENT`, and no share intent (`ProfilesActivity`,
    `EditProfileActivity` and `profiles/*` grepped).
- No intent extra, shortcut (`ShortcutTrampoline.java:388-490` only reads host/app identifiers), server command or
  host message writes `render_mode_list`. The only writers are the settings UI and the profile editor.
- Android backup excludes shared prefs (`res/xml/backup_rules.xml`, `backup_rules_s.xml`). It does **not** exclude
  `files/profiles/profiles.json`. A profile that had 3D on could therefore come back from a backup restore. The user
  still created it.
- When 3D is on, `Game.java:403` and `Game.java:418-420` also force STRETCH scaling and keep the configured
  resolution on external displays.

**What still runs when it is OFF.**
- At **app startup: nothing.** `ArtemisApplication.onCreate` only loads profiles.
- At **every stream start, even in 2D**, `StreamContainer.init` runs
  `Stereo3DRenderer.isMovieMode = renderMode == StreamMode.MODE_AI_3D_MOVIE;` (`StreamContainer.java:74`). The
  field is a non-final static, and writing one triggers class initialization (JLS §12.4.1). That runs the static
  block at `Stereo3DRenderer.java:136-142`, which calls `OpenCVLoader.initLocal()`. That loads
  `libopencv_java4.so` and its dependency `libc++_shared.so` into the process. The perf overlay reads
  `Stereo3DRenderer.isActive` (`binding/video/MediaCodecDecoderRenderer.java:1819, 1832`), which would trigger the
  same thing.
  - Confidence: high, from the language rules. Not seen on a device.
  - Device check for the owner: on a **2D** stream, logcat should show "OpenCV library found inside package".
  - Effect: OpenCV's library constructors run and about 23 MB (arm64) is mapped. No image data reaches OpenCV in 2D.
- **Not run when off:** the LiteRT/TFLite native libraries, the GPU delegate, the model file, the readback and the
  worker threads. All of them start in `Stereo3DRenderer.onSurfaceCreated` (`:236-285`). That class is only
  constructed when `renderMode != MODE_2D` (`StreamContainer.java:86-94`).

## 2. Data path from host frames to the model and back

| Step | Where | Size / type |
|---|---|---|
| The MediaCodec decoder renders into the `Surface` of a `SurfaceTexture` bound to an OES texture | `Stereo3DRenderer.java:237-240`, handed to the decoder through `StreamContainer.java:261-266` → `Game.java:874-880` | Any stream resolution; stays on the GPU |
| The GL thread calls `updateTexImage`, then draws the OES texture into a **256×256** RGBA FBO | `:431`, `:647-658`, FBO at `:760-771` | The GPU does the scaling, so the host resolution never reaches CPU size math |
| Synchronous `glReadPixels(0,0,256,256,RGBA,UNSIGNED_BYTE)` into a pooled direct buffer | `:653`; pool of 10 × 262,144 B at `:264-269` | Fixed 262,144 B; the async PBO path (`:660-687`) is unused |
| Cheap scene-change score (sampled pixels) and a copy into `previousFrameForComparison` | `:449-452`, `:940-974` | Fixed size; loop bounded by `capacity()` |
| Queue to `AiTask` (capacity 1) | `:454-458`, `:991` | |
| RGBA→RGB with OpenCV `cvtColor` into `tfliteInputBuffer` | `:1002`, `:588-603`; buffer at `:400-401` | 256×256×3 = 196,608 B |
| "Reflective padding": OpenCV flip, Gaussian blur and a Java blend on the top and bottom 38 rows, then a vertical flip | `ReflectivePaddingInt8Minimal.java:14-52` | Hard-coded 256; all sub-matrices inside bounds |
| `tflite.run(input, output)` | `:1006` | Model: input `image [1,256,256,3] uint8`, output `depth_estimates [1,256,256,1] uint8` (parsed from the flatbuffer). Output pool 6 × 65,536 B (`:402-407`) |
| `AiResultHandling`: OpenCV `cvtColor`, `Sobel`, `calcHist`, `compareHist` (scene change), then `normalize`, `absdiff`, `minMaxLoc`, `threshold`, `addWeighted`, `copyTo` with mask, `bitwise_not` (temporal smoothing) | `:1067-1124`, `:862-937` | Fixed 256×256 `CV_8UC1`/`CV_8UC4` |
| Publish through `latestDepthMap`; the GL thread uploads it with `glTexSubImage2D(…256,256,LUMINANCE…)`, blurs it in 2 GL passes and draws two eyes with a GLSL shader | `:1121`, `:538-544`, `:304-346`, `:348-390` | Fixed 65,536 B |

**Buffer sizes vs frame dimensions.** Every CPU buffer and OpenCV `Mat` has a fixed 256×256 size. Each pool holds
buffers of one size only (inputs 262,144 B; outputs and smoothed maps 65,536 B), and buffers never move between
pools. Stream width and height never enter buffer math. I found no integer overflow: the largest product is
`256*256*4`.

**Resolution or orientation change mid-stream.** The decoder writes whatever it decodes into the `SurfaceTexture`,
and the GPU samples it into the fixed FBO. A view size change only changes the GL viewport
(`onSurfaceChanged` `:756-758`; `drawBothEyes` reads the view size on each frame, `:349-358`). There is no CPU
reallocation, so no size mismatch is possible. Cosmetic issue: `SurfaceTexture.getTransformMatrix` is never used,
so decoder crop or rotation metadata is ignored.

**Threads.** Three threads touch the data: the GL thread and two executor threads (`:271-283`). These bugs are
real but are **not** host-triggered:

- **Teardown can free the interpreter while it is in use (native use-after-free risk).**
  `onSurfaceDestroyed` (`:160-221`) calls `shutdownNow()`, waits only 500 ms (`:165`), then closes `tflite`, the GPU
  delegate and the NNAPI delegate (`:173-184`). `tflite.run()` is native code that ignores interrupts. If inference
  is still running (CPU fallback, slow device), the interpreter is closed under it. Expected result: a native crash
  when leaving a 3D stream. It is triggered by the lifecycle, not by the host.
- **Worker threads never exit (thread and Activity leak).**
  - `AiResultHandling` catches `Exception` (`:1125`), which swallows the `InterruptedException` from
    `shutdownNow`. It never re-sets the interrupt flag, so the loop goes on and then blocks forever in `take()`.
  - `AiTask` handles interrupts correctly, but `if (tflite == null) return;` (`:990`) skips `isAiRunning.set(false)`
    (`:1040`).
  - Each 3D session therefore leaks threads that keep the renderer, and through it the Activity `Context`, alive.
- **Buffers are shared while still in use (torn or garbage depth).**
  - `AiResultHandling` publishes `resultBuffer` (`:1121`), then also returns the same buffer to the free pool in
    `finally` (`:1134-1135`).
  - The GL thread returns `currentlyRenderingMap` to the pool on every frame (`:437-439`) but keeps uploading it
    (`:483-485`).
  - Two threads can therefore write and read one buffer at the same time. Java checks bounds on these accesses, so
    the normal result is a glitchy depth map.
  - One point I could not settle: if the upload happens just after the worker's bulk `put` and before its
    `rewind` (`:1117-1120`), the buffer position is non-zero. If Android's GL binding does not check the remaining
    bytes for `glTexSubImage2D`, the upload would read past the end of the buffer. The window is tiny and the data
    only reaches a texture on screen, but it is worth fixing together with the ownership bug.
- **Hangs.**
  - Movie mode waits on the GL thread until a depth map arrives (`:464-470`), and it ignores interrupts.
  - `AiTask` takes an output buffer (`:994`) but does not return it when inference throws (`:1027-1029`). After
    6 failures it blocks for good, so movie mode freezes the GL thread. That can cascade into an ANR.
  - `gpuDelegateFailed` is set (`:1029`) but never read.
- **Crash during teardown.** `prefConfig = null` (`:215`) runs on the UI thread while the GL thread may still call
  `getParallax()` → `prefConfig.parallax_depth` (`:301`, called from `:487`). Result: a `NullPointerException` on
  the GL thread. `drawWithShader` checks for null (`:393`), but `applyTwoPassGaussianBlur` does not.
- **The fallback when the GPU delegate is missing can itself crash** (`initializeTfLite`, `:689-723`):
  - If `new GpuDelegate(...)` throws, `gpuDelegate.close()` (`:704`) throws a `NullPointerException`. The same
    happens with `nnApiDelegate.close()` (`:713`). The exception escapes `onSurfaceCreated` and crashes the GL
    thread.
  - The fallbacks reuse an `options` object that still holds the closed delegates.
  - `catch (Exception)` does not catch `UnsatisfiedLinkError`.
  - The "CPU" fallback actually turns NNAPI on (`:737`). NNAPI is deprecated from Android 15.
  - All of this depends on the device, not on the host.
- To verify: the GPU delegate is created on the GL thread (`:250`) but run on an executor thread (`:1006`). Older
  TFLite docs required a GPU delegate to run on the thread that created it. Check the LiteRT 1.4 docs.
- Small issue: `threeDFps` can be 0 at the start, which gives `0/0 = NaN` as the smoothing factor (`:1092-1094`).
  Effect: visual only.

## 3. Native code, versions, advisories, model loading, network

**Native libraries added by the feature** (rc.1 release APK, uncompressed size / size inside the APK):

| ABI | `libopencv_java4.so` | `libtensorflowlite_jni.so` | `libtensorflowlite_gpu_jni.so` | `libc++_shared.so` (needed only by OpenCV) |
|---|---|---|---|---|
| arm64-v8a | 23.5 MB / 9.3 MB | 4.3 / 1.7 | 2.5 / 1.0 | 1.3 / 0.4 |
| armeabi-v7a | 15.6 / 7.8 | 2.9 / 1.5 | 1.5 / 0.8 | 0.9 / 0.3 |
| x86 | 41.7 / 16.7 | 6.8 / 2.5 | 2.9 / 1.2 | 1.3 / 0.4 |
| x86_64 | 55.8 / 23.3 | 6.1 / 2.4 | 2.6 / 1.1 | 1.3 / 0.4 |

`libmoonlight-core.so` does not depend on `libc++_shared.so` (`readelf -d`). Only OpenCV needs it.

**Versions** (`app/build.gradle`):

| Library | Ships | Latest patch, same major | Latest overall |
|---|---|---|---|
| `com.google.ai.edge.litert:litert` and `litert-gpu` | 1.4.0 | 1.4.2 | 2.4.1 (new major, API changes likely) |
| `org.opencv:opencv` (Android AAR) | 4.12.0, built 2025-07-02 with NDK 27.2 | 4.14.0 (2026-07) | 5.1.0 (2026-11) |

Sources: Google Maven `https://dl.google.com/android/maven2/com/google/ai/edge/litert/litert/maven-metadata.xml`
and `.../litert-gpu/maven-metadata.xml`; Maven Central
`https://repo1.maven.org/maven2/org/opencv/opencv/maven-metadata.xml` (all queried 2026-11-30). I did not read the
release notes of 1.4.1/1.4.2 or 4.13/4.14.

**What the OpenCV build contains.** The embedded build info lists these modules: calib3d, core, dnn, features2d,
flann, gapi, highgui, imgcodecs, imgproc, ml, objdetect, photo, stitching, video and videoio. It also bundles third-party code:
- libjpeg-turbo 3.1.0, libpng 1.6.43, libtiff 4.6.0, libwebp, OpenJPEG 2.5.3, **OpenEXR 2.3.0**
- protobuf 3.19.1, TBB 2022.1, KleidiCV 0.5.0

Several of these old copies have public CVEs, and a dependency scanner will flag them. The app only calls `core`
and `imgproc` functions on fixed-size buffers. It never calls `Imgcodecs`, `imread`, `imdecode`, `VideoCapture` or
`Dnn` (grepped across `app/src/main/java`). So the decoders are present but unreachable from any input.

**Public advisories.**
- OpenCV:
  - CVE-2025-53644 (crafted JPEG in imgcodecs; affects 4.10–4.11) is fixed in 4.12.0, the version we ship, and is
    unreachable anyway ([NVD](https://nvd.nist.gov/vuln/detail/cve-2025-53644)).
  - A 2026 database entry describes a buffer overflow in the imgcodecs PXM decoder
    ([PT-2026-59446](https://vulners.com/ptsecurity/PT-2026-59446)). It has no CVE, I could not verify its fix
    status, and it is unreachable here for the same reason.
  - I found no advisory for the `core`/`imgproc` functions used here
    ([stack.watch OpenCV list](https://stack.watch/product/opencv/opencv/)).
- LiteRT / TFLite:
  - I found no LiteRT-specific advisory
    ([LiteRT repo](https://github.com/google-ai-edge/LiteRT);
    [OSS Index](https://ossindex.sonatype.org/component/pkg:maven/io.github.google-ai-edge/litert-support-api)).
  - Historic TFLite kernel CVEs need a **crafted model**, or specific ops with index inputs. Examples:
    [GHSA-h6q3-vv32-2cq5 / CVE-2022-41894](https://osv.dev/vulnerability/GHSA-h6q3-vv32-2cq5) (CONV_3D_TRANSPOSE)
    and [GHSA-cvpc-8phh-8f45](https://github.com/tensorflow/tensorflow/security/advisories/GHSA-cvpc-8phh-8f45).
    They are fixed in the TF releases LiteRT 1.4 is built from, and they do not apply to the ops this model uses.
  - Search coverage was limited: absence of results is not proof of absence.

**Model loading.**
- The model comes only from APK assets: the `AI_MODEL` constant (`:55`) is opened with
  `context.getAssets().openFd()` and mapped read-only (`loadModelFile`, `:746-753`).
- It is stored uncompressed in the APK (17,749,000 B), which `openFd` requires.
- Nothing downloads it, nothing reads it from external storage, and no path is configurable. It is protected by the
  APK signature.
- SHA-256: `8ef53cc9b156b8553cadd62f83ac275b61982d6f858b7f6dd8d203f3a087e444`.
- Contents:
  - One subgraph with 140 operators.
  - Builtin ops only: QUANTIZE, SUB, MUL, CONV_2D, RESHAPE, DEPTHWISE_CONV_2D, ADD, RELU, RESIZE_BILINEAR, DEQUANTIZE.
  - No custom ops, no control flow, all shapes static.

**Network access.**
- The native libraries `libopencv_java4.so`, `libtensorflowlite_jni.so` and `libtensorflowlite_gpu_jni.so` import
  no socket or DNS functions. Their dynamic imports were checked; only `dlopen` is present, used for optional
  NNAPI, OpenCL and GPU drivers.
- The LiteRT 1.4.0 Java classes (`litert`, `litert-api`, `litert-gpu`, `litert-gpu-api`) contain no `java/net` or
  URL references. Their AAR manifests ask for no permissions.
- The app's dex contains no Play Store / OpenCV Manager link. The "Using OpenCV Manager" message at `:138` is only a
  log string; no code path uses OpenCV Manager.

## 4. Threat assessment: what a malicious or compromised host could do

**What the host controls:** the content of the video. After GPU scaling, that becomes the values of 196,608 bytes
(256×256 RGB) going into the model. The same pixels also feed the OpenCV scene-change and smoothing steps. The host
cannot control sizes, shapes, buffer lengths, the model, or which code runs.

- **Interpreter.** Every op in the model is a fixed-shape arithmetic op. Memory access patterns depend only on the
  static shapes, never on input values. Pixel values change only numbers (with saturation and quantization). Known
  TFLite memory-safety bugs need a malicious model or index-type inputs, and this model is fixed, signed and has
  neither. Expected host impact: **none beyond the depth values**.
- **OpenCV pre- and post-processing.** These are `core`/`imgproc` calls on fixed 256×256 8-bit buffers. The only
  step that indexes by value is `calcHist` with 256 bins over the range `[0,256)`, so an 8-bit pixel value cannot go
  out of range. `normalize` with MINMAX on a flat image is handled by OpenCV (no division by zero). Expected host
  impact: **none beyond the depth values**.
- **Java and GL code.** All sizes are constants. The races and hangs in §2 are driven by thread timing and the
  lifecycle, not by pixel content. A host can make inference slower or faster only within a narrow range (it
  decides whether inference is skipped, `:998`). It cannot cause buffer exhaustion that way.
- **What a host can realistically do through this path:** make the 3D effect look wrong (garbage depth) or
  uncomfortable, for example strong false parallax from crafted content. It can also show any image it likes,
  but it can already do that in 2D.
- **What I cannot rule out:**
  - Bugs in GPU drivers or the GPU/NNAPI delegate when they process hostile but well-formed values. Those are vendor
    code paths I cannot audit.
  - Unknown bugs in the OpenCV `imgproc` kernels (NEON/KleidiCV paths).

  Both need the host to control only pixel values in fixed-shape operations, which is a much narrower surface than
  the video decoder. **The real attack surface for host-controlled video is the hardware decoder, and it exists in
  2D as well.**
- **Self-harm by the user.** The 3D crash and hang bugs are a stability problem when 3D is on. They are not a
  remote risk.

## 5. Cost

**APK size** (rc.1 release assets; 3D share = OpenCV + LiteRT + GPU delegate + `libc++_shared` + model, sizes
inside the APK):

| APK | Total | 3D share | Share |
|---|---|---|---|
| arm64-v8a | 40.1 MB | 30.3 MB | 75% |
| armeabi-v7a | 37.3 MB | 28.2 MB | 76% |
| x86 | 47.9 MB | 38.6 MB | 81% |
| x86_64 | 54.4 MB | 44.9 MB | 83% |
| universal | 103.9 MB | 88.7 MB | 85% |

On a device:
- The `.so` files are stored compressed, so Android extracts them at install. On arm64 that adds about 31.6 MB on
  disk, on top of the 17.7 MB model kept inside the APK.
- `proguard-rules.pro:16-17` keeps every OpenCV and TFLite-GPU Java class (`-keep class org.opencv.** { *; }`),
  which also makes the dex larger. I did not measure by how much.
- Without the feature, the arm64 APK would be roughly 10 MB.

**Attack surface.** About 30 MB of extra native code per ABI. It includes old bundled image decoders (unreachable,
but scanners will flag them). OpenCV is loaded into **every** stream session, even 2D ones (§1).

**Startup and battery.**
- App startup: no impact.
- Stream start in 2D: OpenCV library load and its constructors (likely milliseconds, not measured).
- In 3D mode:
  - A synchronous `glReadPixels` on every frame.
  - Inference on the GPU or CPU on every changed frame.
  - Continuous rendering in game mode (`:420`).
  - In movie mode, the GL thread waits for inference on every frame, which adds latency.
- The 3D mode will clearly use much more battery and add latency compared with 2D. It is not on by default, so
  default users pay none of this beyond the OpenCV load.

## 6. Recommendation

| Option | Effort | Trade-offs |
|---|---|---|
| **A. Keep as-is** | 0 | It is already off by default. OpenCV still loads in every 2D stream. The crash and hang bugs stay. The size stays. |
| **B. Keep, off by default, plus small fixes** (recommended) | ~0.5–1 day plus one owner test pass with 3D on | Small `// artemis-lts:` diffs. The size stays. |
| C. Separate build flavor (with / without 3D) | ~1–2 days, then ongoing | The 3D code needs its own source set or a stub. It doubles the variant, CI, release-asset and Obtainium matrix, and adds a "which APK" support question. |
| C'. On-demand download of the model and libraries | Several days | Adds download and verification code, and loads native code at runtime, which is a worse security posture than bundling. Not recommended. |
| D. Drop | ~2–4 h (remove 3 classes, 3 dependencies, the model, the setting and the strings) | APK about 75–85% smaller and less native code. It removes an Artemis feature and reverses DECISIONS 8 ("keep for now"). It has no protocol impact: 3D is client-only, so Apollo/apollo-lts compatibility is unaffected. |

"Force OFF by default" is not a separate option: the feature is already off by default (§1).

**What I would do: option B.** It costs little, it respects the "keep Artemis features" goal and DECISIONS 8, and
none of the findings is host-exploitable. Concretely:

1. Load OpenCV only when 3D is on. Move the `OpenCVLoader.initLocal()` static block into the `Stereo3DRenderer`
   constructor or `onSurfaceCreated`, and stop `StreamContainer.java:74` touching the class in 2D: only set
   `isMovieMode` inside the `renderMode != MODE_2D` branch.
2. Make teardown safe:
   - Wait for both worker threads to really finish before calling `tflite.close()` and closing the delegates.
   - Re-set the interrupt flag and exit in `AiResultHandling`.
   - Let the movie-mode wait loop exit on teardown.
   - Null-check `prefConfig` in `getParallax()`.
3. Fix buffer ownership: never return a buffer to the free pool while it is published or being rendered.
4. Make delegate fallback null-safe: create fresh `Interpreter.Options` for each attempt, catch
   `UnsatisfiedLinkError`, and make the "CPU" fallback really use the CPU.
5. Bump LiteRT 1.4.0 → 1.4.2 and OpenCV 4.12.0 → 4.14.0 after reading their changelogs. Stay on the current majors:
   LiteRT 2.x and OpenCV 5.x are larger migrations that need the owner's OK.
6. Record the result in `SECURITY-BACKPORTS.md` (3D path reviewed; OpenCV's bundled image decoders are not
   applicable because the app never calls `imgcodecs`) and add a DECISIONS entry that closes DECISIONS 8.

Revisit option D, or replacing OpenCV's ~12 calls with plain Java/GLSL (a refactor that needs the owner's OK),
only if APK size becomes a real complaint.

DONE
