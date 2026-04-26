import onnxruntime as ort
session = ort.InferenceSession(r'c:\Users\pcu\StudioProjects\safety_eye\assets\models\yolo26_320.onnx')
for input in session.get_inputs():
    print(f"Input: {input.name}, Shape: {input.shape}, Type: {input.type}")
