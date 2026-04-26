import onnx
import numpy as np

model = onnx.load(r'c:\Users\pcu\StudioProjects\safety_eye\assets\models\yolo26_320.onnx')

# Print inputs
print("=== INPUTS ===")
for inp in model.graph.input:
    shape = [d.dim_value for d in inp.type.tensor_type.shape.dim]
    print(f"  {inp.name}: {shape}")

# Print outputs
print("=== OUTPUTS ===")
for out in model.graph.output:
    shape = [d.dim_value for d in out.type.tensor_type.shape.dim]
    print(f"  {out.name}: {shape}")

# Count nodes
print(f"\nTotal nodes: {len(model.graph.node)}")
