# 🧠 AI Integration & Developer Guide

Welcome to the technical documentation for **FireGuard AI (Safety Eye)**. This guide is designed for new developers joining the project to understand exactly how the application works under the hood, how the data flows, and how the Flutter layer communicates with the On-Device Machine Learning (ML) models.

---

## 🏗️ High-Level Architecture

The application operates entirely offline, using the device's CPU/NPU/GPU to run complex ML models in real-time. The architecture is split into three main layers:

1. **UI Layer (Flutter):** Handles the camera stream (`CameraScreen`), user interface, translations, and displaying overlays (bounding boxes, badges, dialogs).
2. **Service Layer (Dart):** Acts as the brain. It orchestrates image conversions, runs the ML pipelines, and analyzes postures.
3. **Native ML Layer (C++ / ONNX / ML Kit):** The core engines executing the heavy math operations (`onnxruntime_v2` and `google_mlkit_pose_detection`).

---

## 🔄 The Data Pipeline Flow

When the user opens the `CameraScreen`, the app starts receiving a continuous stream of frames (`CameraImage`) from the device's camera (typically at 30 FPS). The flow of a single frame is as follows:

```mermaid
graph TD
    A[CameraImage (YUV420)] --> B[Convert to RGB img.Image]
    B --> C{Smoke Detection <br> Interval?}
    C -->|Yes| D[FFA-Net Desmoking]
    C -->|No| E[Bypass Desmoking]
    D --> F[Clean img.Image]
    E --> F
    F --> G[YOLOv8 Detection]
    G --> H{Human Detected?}
    H -->|Yes| I[BBox Fallback Posture]
    H -->|Yes| J[MediaPipe Landmark Extraction]
    J --> K[PostureAnalyzer]
    I --> L[Update UI & Trigger Alerts]
    K --> L
    H -->|No| L
```

---

## 🤖 ONNX Models Communication

The app uses the `onnxruntime_v2` package to load and execute `.onnx` models natively. This is managed primarily by the `OnnxPipelineService`.

### 1. The Desmoking Model (`ffa_net.onnx`)
**Purpose:** Removes visual obstructions (smoke/fog) from the frame to give YOLO a clearer view.
- **Input:** `[1, 3, 256, 256]` Float32 Tensor.
- **Process:** 
  - The Dart `image` package resizes the frame to 256x256.
  - The RGB pixels are normalized (scaled between 0.0 and 1.0, sometimes with mean/std deviation adjustments) and flattened into a contiguous 1D array.
  - This array is wrapped in an `OrtValueTensor` and passed to the ONNX session.
- **Output:** `[1, 3, 256, 256]` Float32 Tensor representing the "clean" image.
- **Post-Process:** The output tensor is denormalized, clamped between 0-255, and reconstructed back into a Dart `img.Image`.

*Note: Because image-to-image AI is computationally heavy, FFA-Net is not run on every single frame. It is throttled (e.g., every 5th frame) to maintain a smooth UI frame rate.*

### 2. The Detection Model (`yolo26_320.onnx`)
**Purpose:** Detects objects and returns bounding boxes for `Human`, `Fire`, and `Smoke`.
- **Input:** `[1, 3, 320, 320]` Float32 Tensor.
- **Process:** 
  - The clean image (from FFA-Net or raw camera) is resized to 320x320.
  - Pixels are normalized `(pixel / 255.0)` and structured into a CHW (Channel, Height, Width) flat array.
- **Output:** An array of predictions `[1, num_classes + 4, num_anchors]`.
  - The first 4 values represent the bounding box `[x, y, w, h]`.
  - The remaining values represent the confidence scores for each class.
- **Post-Process (NMS):** 
  The raw ONNX output contains thousands of overlapping boxes. The `YoloPostprocess` class applies **Non-Maximum Suppression (NMS)** to filter out low-confidence boxes and merge overlapping ones, yielding a clean `List<YoloDetection>`.

---

## 🧍 Posture Detection (MediaPipe & Logic)

If YOLO successfully detects a `Human` (Class 0), the posture analysis kicks in.

### 1. YOLO BBox Aspect Ratio (The Fast Fallback)
Before doing heavy pose estimation, we instantly check the dimensions of the YOLO bounding box.
- If `Width > Height` (Aspect Ratio > 1.3), we immediately assume the person is **Fallen** and update the UI with zero delay.

### 2. Google ML Kit (MediaPipe)
While the fallback is displayed, the clean `img.Image` is sent to `PoseEstimationService`.
- **Why `img.Image`?** Android's raw `CameraImage` is in `YUV_420_888` planar format. Passing this directly to ML Kit often causes corrupted images due to byte stride overlapping. Encoding it to JPEG (`analyzeFromImage`) guarantees pristine data for the model.
- **Output:** 33 `PoseLandmark` coordinates.

### 3. `PostureAnalyzer` (The Logic)
This is a pure Dart class that interprets the 33 landmarks mathematically:
- **Fall Detection:** Finds the most visible shoulder and hip. It calculates the `dy` (vertical) and `dx` (horizontal) distances. Using `atan2(|dx|, |dy|)`, it finds the angle from the vertical axis. If the angle exceeds 45 degrees, the person is classified as **Fallen**.
- **SOS Waving:** Tracks the X-coordinates of the wrists (if they are above the nose) in a ring buffer over multiple frames. If it detects rapid direction reversals (sign changes in velocity), it classifies the state as **Waving for Help**.
- **Unknown State:** If landmarks are heavily occluded (likelihood < threshold), it returns `Unknown` so it does not accidentally overwrite the correct YOLO fallback guess.

---

## ⚠️ Important Developer Guidelines

1. **Avoid `BuildContext` across async gaps:** In `camera_screen.dart`, never use `context` directly after an `await` without checking `if (!mounted) return;`. 
2. **Translation Keys:** Always add new strings to **both** `ar.json` and `en.json`, and map them in `strings.dart`.
3. **Memory Management:** AI processing creates massive amounts of intermediate `Float32List` objects. Always ensure tensors and ONNX sessions are properly `released()` or `disposed()` when the screen is closed to prevent Memory Leaks and Out-Of-Memory (OOM) crashes.
4. **Testing Posture Logic:** Testing "Fallen" logic on an emulator with a static image is fine, but testing "Waving" **requires** a live camera feed (or a video) because the algorithm relies on temporal data (motion across frames).

---
Happy Coding! 🚀
