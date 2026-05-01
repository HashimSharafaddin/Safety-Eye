# 🌋 Deep-Dive: Fire & Smoke Detection Architecture

This document provides a comprehensive technical breakdown of the offline machine learning pipeline implemented in the application. It details the mathematical and structural logic behind smoke removal and hazard detection using `ffa_net.onnx` and `yolo26_320.onnx`.

---

## 🏗️ High-Level System Architecture

The system operates on an **Asynchronous Reactive Pipeline**. Frames are treated as a continuous stream of data, where each frame undergoes a transformation from raw hardware signal to a clean, analyzed visual output.

### 🔄 The Life of a Frame:
1.  **Ingestion:** The Android Camera2 API / iOS AVFoundation emits frames (`CameraImage`).
2.  **Conversion & Scaling:** Raw bytes are converted to RGB and resized to model-specific dimensions (256x256 or 320x320).
3.  **Tensorization:** RGB pixels are normalized and packed into a `Float32List` with a specific data layout (NCHW).
4.  **Sequential Inference:**
    *   **Phase A:** FFA-Net processes the tensor to produce a "clean" RGB output.
    *   **Phase B:** The clean output is fed into YOLOv8 for hazard detection.
5.  **Post-processing:** Non-Maximum Suppression (NMS) isolates the most accurate hazard detections.
6.  **Notification:** The UI layer renders overlays and triggers auditory/database alerts.

---

## 📸 1. The Pre-Processing Layer: YUV to RGB

Before any AI can process the data, we must convert the hardware-efficient `YUV_420_888` format into an RGB bitmap.

*   **Plane Analysis:**
    *   **Y-Plane:** Full-resolution brightness data.
    *   **U/V-Planes:** Half-resolution color data (Chroma Subsampling).
*   **The Math:** For every pixel $(x, y)$, we fetch the Y value and the corresponding U/V samples (shared across $2\times2$ blocks). We apply the standard ITU-R BT.601 conversion.

### 📽️ The Streaming Mechanism
The camera stream is handled via the `startImageStream` method. To prevent the UI from freezing, the app uses a **Semaphore-like Lock**:
*   If the AI is still processing the previous frame, the current frame is **immediately dropped**.
*   This ensures that the "Camera Preview" remains at 60 FPS, while the "AI Analysis" runs at its own maximum possible speed (e.g., 10-15 FPS).

---

## 🏗️ 2. The Tensorization Process: Image to Model Input

Once we have an RGB `img.Image`, we must convert it into a format the ONNX engine understands: an **NCHW Float32 Tensor**.

### 🧪 Normalization
Neural networks perform poorly on raw 0-255 byte values. We normalize the data:
$$Value_{normalized} = \frac{Value_{pixel}}{255.0}$$
This scales all inputs to a range of `[0.0, 1.0]`, which stabilizes the gradients inside the model.

### 📐 Data Layout (NCHW vs NHWC)
The models exported from PyTorch typically expect the **NCHW** layout:
*   **N (Batch):** 1
*   **C (Channel):** 3 (Red, Green, Blue)
*   **H (Height):** 320 (or 256)
*   **W (Width):** 320 (or 256)

In Dart, this means we don't just flatten the image. We must **transpose** the pixels:
1.  All **Red** values for the entire image are written first.
2.  Followed by all **Green** values.
3.  Followed by all **Blue** values.

*Code Example (Conceptual):*
```dart
for (var c = 0; c < 3; c++) {
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      buffer[index++] = getChannel(x, y, c) / 255.0;
    }
  }
}
```

---

## 🌫️ 3. The Desmoking Engine: FFA-Net

**Model:** `ffa_net.onnx` (Feature Fusion Attention Network)

FFA-Net is a state-of-the-art restoration model designed to solve the "Haze Removal" problem.

### Internal Mechanism:
1.  **Feature Fusion:** The model uses multiple skip connections to combine low-level structural data with high-level semantic data. This ensures that while smoke is removed, the background edges (like walls or furniture) remain sharp.
2.  **Pixel/Channel Attention:** Unlike standard convolutions, FFA-Net uses "Attention Mechanisms" to identify which parts of the image are "smoky" and which are "clear," focusing its processing power only on the obscured pixels.
3.  **Mathematical Subtraction:** It effectively estimates the "Transmission Map" (how much light gets through the smoke) and the "Atmospheric Light," then reconstructs the original radiance.

### Mobile Optimization:
*   **Throttling:** Running a pixel-to-pixel restoration model at 30 FPS would overheat a mobile device. The app implements a **Temporal Skip Logic**, where FFA-Net is only triggered when the previous frame detects a high "haze probability" or at a fixed interval (e.g., every 200ms).
*   **Buffer Recycling:** To prevent memory spikes, the output `img.Image` buffer is recycled across frames.

---

## 🔥 3. The Detection Engine: YOLOv8

**Model:** `yolo26_320.onnx` (You Only Look Once v8)

YOLOv8 is an "Anchor-Free" detection model, making it faster and more accurate for small objects like flickering flames or distant smoke plumes.

### Output Tensor Structure:
The model outputs a tensor of shape `[1, 8, 2100]`:
*   **1:** Batch size.
*   **8 Channels:**
    *   `[0, 1, 2, 3]`: Bounding Box coordinates $(center\_x, center\_y, width, height)$.
    *   `[4]`: Confidence score for `Human`.
    *   `[5]`: Confidence score for `Fire`.
    *   `[6]`: Confidence score for `Smoke`.
    *   `[7]`: Confidence score for `Other/Hazard`.
*   **2100:** The number of candidate locations (anchors) checked across the image.

### Non-Maximum Suppression (NMS) Logic:
YOLO often detects the same fire multiple times with slightly different boxes. The NMS algorithm resolves this:
1.  **Sort:** Detections are sorted by confidence score.
2.  **Compare:** We take the highest-confidence box and calculate its **Intersection over Union (IoU)** with all other boxes.
3.  **Eliminate:** If $IoU > 0.45$, the overlapping box is considered a duplicate and discarded.
4.  **Repeat:** This continues until only unique detections remain.

---

## ⚙️ 4. ONNX Runtime Handling (Dart/C++)

The application utilizes `onnxruntime_v2` to bridge the gap between Dart and the high-performance C++ ONNX engine.

### Memory & Stability Management:
*   **CPU Isolation:** We avoid NNAPI/GPU on Android because mobile drivers frequently crash when switching between the Camera API and the AI API. Running on the **CPU with 4-8 threads** provides the best balance of stability and performance.
*   **Tensor Management:** 
    ```dart
    // Crucial: Tensors are stored in native memory, NOT the Dart heap.
    final inputTensor = OrtValueTensor.createTensorWithDataList(data, [1, 3, 320, 320]);
    // After inference, we MUST release manually or face a leak.
    inputTensor.release(); 
    ```
*   **Dynamic Shape Adaptation:** The service reads the metadata of the `.onnx` files at runtime. If a user swaps the 320x320 model for a 640x640 model, the app detects the change and adjusts its preprocessing resizing logic automatically.

---

## 🛡️ Safety & Fail-Safes

1.  **Occlusion Detection:** If the confidence of all models drops significantly (e.g., camera is covered), the app triggers a "Check Camera" warning.
2.  **Persistence:** All detections are logged to a local **Sqflite** database, providing a "Black Box" record of the environment leading up to a fire event.

---
*Technical Documentation - Safety Eye / FireGuard AI*
