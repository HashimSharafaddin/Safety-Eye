import onnx
model = onnx.load(r'c:\Users\pcu\StudioProjects\safety_eye\assets\models\yolo26_320.onnx')
for input in model.graph.input:
    print(f"Input: {input.name}")
    print(input.type.tensor_type.shape)
