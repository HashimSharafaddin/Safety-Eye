# 🔥 Safety Eye AI (Safety Eye) 👁️

**Safety Eye AI** is a cutting-edge, real-time Flutter application designed to enhance life safety in hazardous environments. By leveraging powerful on-device Machine Learning models, the app actively monitors the camera feed to detect fires, thick smoke, and human presence. 

Beyond basic detection, Safety Eye AI integrates an advanced **Human Posture Analysis** system that determines if a detected person is standing normally, has fallen unconscious due to smoke inhalation, or is frantically waving for help. 

---

## 💡 Project Idea
In emergency fire situations, seconds can mean the difference between life and death. Traditional smoke detectors only emit sound, but **Safety Eye AI** acts as an intelligent visual guardian. It can "see" through smoke using AI-driven image desmoking, detect the exact location of the fire/smoke, and most importantly, analyze the physical state of trapped individuals. This allows the system to trigger specific, life-saving alerts (e.g., "Person fallen" vs "Person waving for help") accompanied by visual warnings, vibrations, and Text-to-Speech (TTS) voice alerts.

---

## ✨ Key Features
- **🔥 Real-time Hazard Detection:** Instantly identifies Fire, Smoke, and Humans using a lightweight YOLO model optimized for mobile devices.
- **💨 AI Image Desmoking (FFA-Net):** Dynamically processes smoky frames to remove visual obstruction before passing them to the object detector, ensuring high accuracy even in dense smoke.
- **🧍 Advanced Posture Analysis:**
- **Fallen / Unconscious:** Detects if a person is lying horizontally.
- **Waving for Help (SOS):** Tracks wrist movement over time to detect frantic waving gestures.
- **⚡ Dual-Layer Posture System:** Uses YOLO bounding-box aspect ratios for ultra-fast, zero-delay initial posture guessing, backed by highly accurate 33-point body landmark tracking via Google ML Kit.
- **🔊 Critical Alerts:** Employs device vibration and an English Text-to-Speech (TTS) engine to announce specific dangers loudly.
- **🌐 Localization:** Full UI support for both Arabic and English.
- **🗄️ Local History Log:** Saves detection logs and captured photos locally using SQLite (Drift) for post-incident review.
- **🎨 Premium UI/UX:** Dark-themed, glassmorphism-inspired interface with smooth micro-animations and distinct color-coded badges (Red for Danger, Orange for SOS, Green for Safe).

---

## ⚙️ How It Works (Work Flow & AI Integration)

### The Detection Pipeline
1. **Camera Feed Capture:** The app captures high-resolution frames via the device camera.
2. **Desmoking (FFA-Net):** Every *N* frames, the frame is passed through the **FFA-Net (Feature Fusion Attention Network)** ONNX model. If smoke is present, the model outputs a "clean", desmoked version of the frame.
3. **Object Detection (YOLO):** The clean frame is passed into a custom **YOLO** ONNX model (`yolo26_320.onnx`), which predicts bounding boxes and confidence scores for `Human`, `Fire`, and `Smoke`.
4. **Fast BBox Fallback:** If a human is detected, the app immediately calculates the bounding box aspect ratio. If the width > height, it instantly flags the person as **Fallen**.
5. **Precise Pose Estimation (MediaPipe):** In the background, the frame is converted to a pristine JPEG and passed to **Google ML Kit (MediaPipe)**. The algorithm extracts 33 body landmarks.
- It checks the angles between the most visible shoulder and hip to confirm a **Fall**.
- It tracks the trajectory of the wrists relative to the nose over multiple frames to confirm **Waving for Help**.
6. **Action & Alerts:** Based on the AI results, the UI updates dynamically. If a critical hazard or posture is found, the system halts scanning, vibrates, speaks the danger via TTS, and shows a premium warning dialog.

---

## 🛠️ Used Libraries & Tech Stack
- **Flutter & Dart:** Core cross-platform mobile framework.
- **[onnxruntime_v2](https://pub.dev/packages/onnxruntime_v2):** Executes the YOLO and FFA-Net ONNX models natively on-device.
- **[google_mlkit_pose_detection](https://pub.dev/packages/google_mlkit_pose_detection):** For 33-point human body landmark tracking.
- **[drift](https://pub.dev/packages/drift) & [sqlite3](https://pub.dev/packages/sqlite3_flutter_libs):** Reactive local database for storing detection history.
- **[easy_localization](https://pub.dev/packages/easy_localization):** Dynamic multi-language support (AR/EN).
- **[flutter_tts](https://pub.dev/packages/flutter_tts) & [vibration](https://pub.dev/packages/vibration):** For auditory and haptic emergency feedback.
- **[permission_handler](https://pub.dev/packages/permission_handler):** Robust handling of camera hardware permissions.
- **[image](https://pub.dev/packages/image):** Advanced image manipulation and format conversions.

---

## 📥 AI Models Setup Instructions

Because the AI models are large, they are not included in the source code repository. You **must** download and place them in the correct directory before running the application.

### Required Models:
1. `ffa_net.onnx` (Desmoking Model)
2. `yolo26_320.onnx` (Detection Model)

### Download Links:
- 🔗 **[Download ffa_net.onnx Here](https://drive.google.com/file/d/15Q1Meim62mlIXeZtuzes_QAoiiN_V6Mg/view?usp=drive_link)** 
- 🔗 **[Download yolo26_320.onnx Here](https://drive.google.com/file/d/1qV5sLYMJdiZakL3DbY-LFt5UK4n6KiaU/view?usp=sharing)** 

### Installation Steps:
1. Download both `.onnx` files from the links above.
2. In the root of your project, navigate to the `assets/models/` directory. (If it doesn't exist, create it).
3. Place both files exactly as follows:
   ```text
   fire_detector_app/
   ├── assets/
   │   ├── models/
   │   │   ├── ffa_net.onnx
   │   │   └── yolo26_320.onnx
   ```
4. Verify that the `pubspec.yaml` file includes the assets path:
   ```yaml
   flutter:
     assets:
       - assets/models/
   ```
5. Run `flutter pub get` and build the app!

---
*Developed with ❤️ to protect lives and enhance safety through Artificial Intelligence.*
