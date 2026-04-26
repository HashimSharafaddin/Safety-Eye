/// ONNX assets under [assets/models/]. Place your exported models here.
/// Defaults follow the safety_eye / FFA-Net + YOLO26 mobile pipeline.
class safety_eyeModelConfig {
  safety_eyeModelConfig._();

  static const List<String> ffaOnnxCandidates = <String>[
    'assets/models/ffa_net.onnx',
    'assets/models/best.onnx',
  ];

  static const String yoloOnnxAsset = 'assets/models/yolo26_320.onnx';
  static const String labelsAsset = 'assets/models/labels.txt';

  /// FFA desmoke input (see your export; TFLite-style NHWC is common for mobile FFA).
  static const bool ffaInputNhwc = false;

  /// YOLO ONNX exports are often NCHW; false means [1,3,H,W].
  static const bool yoloInputNhwc = false;

  static const int ffaSize = 256;
  static const int yoloSize = 640;

  static const double confSmoke = 0.15;
  static const double confDefault = 0.20;

  /// Run FFA every N frames; YOLO uses latest desmoked frame every frame.
  static const int ffaEveryNFrames = 2;
}
