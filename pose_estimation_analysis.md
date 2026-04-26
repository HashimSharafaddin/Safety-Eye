# تحليل: اكتشاف وضعية الإنسان (سقوط / تلويح) باستخدام MediaPipe Pose

## الوضع الحالي

| العنصر | القيمة |
|---|---|
| **النموذج** | `yolo26_320.onnx` (~82 MB) |
| **المدخلات** | `[1, 3, 640, 640]` — NCHW |
| **المخرجات** | `[1, 300, 6]` — `[x1, y1, x2, y2, score, class_id]` |
| **الفئات** | `human` (0), `fire` (1), `smoke` (2) |

> [!IMPORTANT]
> نموذج YOLO الحالي يُخرج **Bounding Boxes فقط** — مستطيل إحاطة حول الشخص.
> لا يستطيع التمييز بين شخص واقف أو مستلقٍ أو يلوّح بيده لأنه **لم يُدرَّب على وضعيات الجسم**.

---

## هل يمكن لنموذج YOLO وحده معرفة الوضعية؟

### الإجابة المختصرة: **لا، ليس بشكل مباشر**

YOLO يعطيك فقط:
- إحداثيات المستطيل `(x1, y1, x2, y2)`
- درجة الثقة `score`
- رقم الفئة `class_id`

### تحليل بسيط ممكن من الـ Bounding Box:

يمكنك استنتاج **سقوط تقريبي** من نسبة العرض للطول:

```
width  = x2 - x1
height = y2 - y1
aspect_ratio = width / height

إذا كان aspect_ratio > 1.2  →  الشخص ربما مستلقٍ (عرض أكبر من الطول)
إذا كان aspect_ratio < 0.7  →  الشخص واقف
```

> [!WARNING]
> هذه الطريقة **غير موثوقة** — لا تستطيع:
> - التمييز بين شخص مستلقٍ وشخص جالس
> - اكتشاف التلويح باليد نهائياً
> - التعامل مع زوايا كاميرا مختلفة

---

## الحل: YOLO + MediaPipe Pose (النهج الهجين)

### كيف يعمل؟

```mermaid
graph LR
    A["📷 إطار الكاميرا"] --> B["YOLO Detection"]
    B --> C{"هل يوجد إنسان؟"}
    C -->|لا| D["استمرار المراقبة"]
    C -->|نعم| E["قص منطقة الإنسان Crop"]
    E --> F["MediaPipe Pose"]
    F --> G["33 نقطة مفصلية Landmarks"]
    G --> H["تحليل الوضعية"]
    H --> I["🟥 سقوط/إغماء"]
    H --> J["🟨 تلويح يد"]
    H --> K["🟩 وضع طبيعي"]
```

### MediaPipe Pose يُعطيك 33 نقطة مفصلية:

| المفصل | الاستخدام |
|---|---|
| `nose` (0) | ارتفاع الرأس |
| `left_shoulder` (11), `right_shoulder` (12) | زاوية الجسم |
| `left_hip` (23), `right_hip` (24) | تحديد السقوط |
| `left_ankle` (27), `right_ankle` (28) | موضع القدمين |
| `left_wrist` (15), `right_wrist` (16) | اكتشاف التلويح |

---

## خوارزمية اكتشاف الوضعيات

### 1. اكتشاف السقوط / الإغماء

```
الجسم العمودي الطبيعي:
  shoulder.y << hip.y << ankle.y   (الكتف أعلى من الورك أعلى من الكاحل)

الجسم الأفقي (مستلقٍ):
  |shoulder.y - hip.y| < threshold  (الكتف والورك على نفس الارتفاع تقريباً)
  AND
  |shoulder.y - ankle.y| < threshold

زاوية الجذع:
  angle = atan2(hip.y - shoulder.y, hip.x - shoulder.x)
  إذا |angle| < 30°  →  مستلقٍ (أفقي)
  إذا |angle| > 60°  →  واقف (عمودي)
```

### 2. اكتشاف التلويح باليد

```
اليد فوق الرأس:
  wrist.y < nose.y  →  اليد مرفوعة فوق الرأس

تلويح (حركة متكررة):
  تتبع wrist.x عبر عدة إطارات متتالية
  إذا تغير الاتجاه (يمين ↔ يسار) أكثر من 3 مرات في ثانية واحدة
  →  الشخص يلوّح بيده
```

---

## التنفيذ في Flutter

### الخيارات المتاحة:

| الخيار | المكتبة | المنصة | الأداء |
|---|---|---|---|
| **A** | `google_mlkit_pose_detection` | Android/iOS | ⭐⭐⭐⭐ ممتاز (GPU) |
| **B** | MediaPipe ONNX يدوي | الكل | ⭐⭐⭐ جيد |
| **C** | `tflite_flutter` + MoveNet | الكل | ⭐⭐⭐ جيد |

> [!TIP]
> **الخيار A هو الأفضل** — مكتبة `google_mlkit_pose_detection` تستخدم MediaPipe داخلياً وتعمل على GPU الجهاز مباشرة، مما يجعلها سريعة جداً ولا تحتاج تحميل نموذج ONNX إضافي.

### المعمارية المقترحة:

```
lib/
├── services/
│   ├── onnx_pipeline_service.dart      # ← موجود (YOLO + FFA)
│   ├── pose_estimation_service.dart    # ← جديد
│   └── posture_analyzer.dart           # ← جديد (خوارزمية التحليل)
```

### الكود المفاهيمي:

```dart
// pose_estimation_service.dart
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class PoseEstimationService {
  late final PoseDetector _poseDetector;
  
  // لتتبع حركة اليد عبر الإطارات
  final List<double> _wristXHistory = [];
  static const int _historySize = 15; // ~0.5 ثانية عند 30fps
  
  void init() {
    _poseDetector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,  // وضع البث المباشر
        model: PoseDetectionModel.base,  // نموذج خفيف
      ),
    );
  }

  Future<HumanPosture> analyzePosture(InputImage croppedHuman) async {
    final poses = await _poseDetector.processImage(croppedHuman);
    if (poses.isEmpty) return HumanPosture.unknown;
    
    final pose = poses.first;
    
    // === اكتشاف السقوط ===
    if (_isLyingDown(pose)) return HumanPosture.fallen;
    
    // === اكتشاف التلويح ===
    if (_isWaving(pose)) return HumanPosture.wavingForHelp;
    
    return HumanPosture.standing;
  }

  bool _isLyingDown(Pose pose) {
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final rightHip = pose.landmarks[PoseLandmarkType.rightHip];
    
    if (leftShoulder == null || rightShoulder == null || 
        leftHip == null || rightHip == null) return false;
    
    final shoulderY = (leftShoulder.y + rightShoulder.y) / 2;
    final hipY = (leftHip.y + rightHip.y) / 2;
    final shoulderX = (leftShoulder.x + rightShoulder.x) / 2;
    final hipX = (leftHip.x + rightHip.x) / 2;
    
    // حساب زاوية الجذع
    final angle = (hipY - shoulderY).abs() / 
                  ((hipX - shoulderX).abs() + 1e-6);
    
    // إذا كانت الزاوية أقل من 0.5 → الجسم أفقي تقريباً
    return angle < 0.5;
  }

  bool _isWaving(Pose pose) {
    final nose = pose.landmarks[PoseLandmarkType.nose];
    final leftWrist = pose.landmarks[PoseLandmarkType.leftWrist];
    final rightWrist = pose.landmarks[PoseLandmarkType.rightWrist];
    
    if (nose == null) return false;
    
    // التحقق من أن يد واحدة على الأقل فوق الرأس
    final leftAbove = leftWrist != null && leftWrist.y < nose.y;
    final rightAbove = rightWrist != null && rightWrist.y < nose.y;
    
    if (!leftAbove && !rightAbove) return false;
    
    // تتبع حركة المعصم الأعلى
    final wristX = leftAbove ? leftWrist!.x : rightWrist!.x;
    _wristXHistory.add(wristX);
    if (_wristXHistory.length > _historySize) {
      _wristXHistory.removeAt(0);
    }
    
    // حساب عدد تغييرات الاتجاه
    int directionChanges = 0;
    for (int i = 2; i < _wristXHistory.length; i++) {
      final prev = _wristXHistory[i-1] - _wristXHistory[i-2];
      final curr = _wristXHistory[i] - _wristXHistory[i-1];
      if (prev * curr < 0) directionChanges++;  // تغير الاتجاه
    }
    
    return directionChanges >= 3;  // 3 تغييرات = تلويح
  }
  
  Future<void> dispose() async {
    await _poseDetector.close();
  }
}

enum HumanPosture {
  standing,       // واقف
  fallen,         // ساقط/مستلقٍ
  wavingForHelp,  // يلوّح طالباً المساعدة
  unknown,        // غير محدد
}
```

---

## خط سير التنفيذ (Pipeline)

```mermaid
sequenceDiagram
    participant Camera as 📷 الكاميرا
    participant FFA as FFA-Net
    participant YOLO as YOLO26
    participant Pose as MediaPipe Pose
    participant UI as 🖥️ الشاشة
    
    Camera->>FFA: إطار خام
    FFA->>YOLO: إطار مزال الدخان
    YOLO->>YOLO: كشف الأجسام
    
    alt تم اكتشاف إنسان
        YOLO->>Pose: قص منطقة الإنسان
        Pose->>Pose: 33 نقطة مفصلية
        Pose->>UI: وضعية: ساقط ⚠️ / يلوّح 🖐️
    end
    
    YOLO->>UI: حريق 🔥 / دخان 💨
```

---

## اعتبارات الأداء

| المعيار | بدون Pose | مع Pose |
|---|---|---|
| **FPS المتوقع** | ~15-20 fps | ~10-15 fps |
| **استهلاك الذاكرة** | ~200 MB | ~280 MB |
| **حجم APK الإضافي** | — | +10 MB تقريباً |

### تحسينات مقترحة:
1. **تشغيل Pose كل N إطار** — مثل FFA، كل 3-5 إطارات بدل كل إطار
2. **تشغيل Pose فقط عند اكتشاف `human`** — لا حاجة لتحليل الوضعية إذا لم يُكتشف إنسان
3. **تشغيل Pose في isolate منفصل** — لتجنب حجب الـ UI thread

---

## البدائل المتاحة

| النهج | المميزات | العيوب |
|---|---|---|
| **YOLO + MediaPipe Pose** (مقترح) | دقة عالية، 33 نقطة مفصلية | يحتاج مكتبة إضافية |
| **Bounding Box Aspect Ratio** | بسيط جداً، بدون مكتبات | غير دقيق، لا يكتشف التلويح |
| **إعادة تدريب YOLO** بفئات جديدة | نموذج واحد فقط | يحتاج بيانات كثيرة وتدريب |
| **MoveNet + TFLite** | خفيف جداً | يحتاج TFLite runtime إضافي |

> [!NOTE]
> **التوصية النهائية:** استخدام `google_mlkit_pose_detection` مع النموذج الحالي YOLO.
> 
> - YOLO يكتشف **وجود** الإنسان ويحدد مكانه
> - MediaPipe Pose يحلل **وضعية** الإنسان داخل المنطقة المكتشفة
> - لا حاجة لتعديل نموذج YOLO الحالي
> - لا حاجة لتمرير أبعاد للمودل — MediaPipe يعمل مستقلاً على الـ Crop

---

## الخطوة التالية

هل تريد أن أبدأ بالتنفيذ؟ الخطوات ستكون:

1. ✅ إضافة `google_mlkit_pose_detection` إلى `pubspec.yaml`
2. ✅ إنشاء `pose_estimation_service.dart`
3. ✅ إنشاء `posture_analyzer.dart`
4. ✅ دمج التحليل في حلقة الكشف الموجودة
5. ✅ تحديث الواجهة لعرض حالة الوضعية
6. ✅ إضافة تنبيهات TTS للوضعيات الخطرة
