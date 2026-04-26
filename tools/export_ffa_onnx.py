import argparse
from pathlib import Path

import torch
import torch.nn as nn


class PALayer(nn.Module):
    def __init__(self, channel: int):
        super().__init__()
        self.pa = nn.Sequential(
            nn.Conv2d(channel, channel // 8, kernel_size=1, bias=True),
            nn.ReLU(inplace=True),
            nn.Conv2d(channel // 8, 1, kernel_size=1, bias=True),
            nn.Sigmoid(),
        )

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        return x * self.pa(x)


class CALayer(nn.Module):
    def __init__(self, channel: int):
        super().__init__()
        self.avg_pool = nn.AdaptiveAvgPool2d(1)
        self.fc = nn.Sequential(
            nn.Linear(channel, channel // 16, bias=False),
            nn.ReLU(inplace=True),
            nn.Linear(channel // 16, channel, bias=False),
            nn.Sigmoid(),
        )

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        b, c, _, _ = x.shape
        y = self.avg_pool(x).view(b, c)
        y = self.fc(y).view(b, c, 1, 1)
        return x * y


class Block(nn.Module):
    def __init__(self, channel: int):
        super().__init__()
        self.conv1 = nn.Conv2d(channel, channel, kernel_size=3, padding=1, bias=True)
        self.conv2 = nn.Conv2d(channel, channel, kernel_size=3, padding=1, bias=True)
        self.ca = CALayer(channel)
        self.pa = PALayer(channel)
        self.act = nn.ReLU(inplace=True)

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        out = self.act(self.conv1(x))
        out = self.conv2(out)
        out = self.ca(out)
        out = self.pa(out)
        return out + x


class Group(nn.Module):
    def __init__(self, num_blocks: int, channel: int):
        super().__init__()
        self.blocks = nn.Sequential(*[Block(channel) for _ in range(num_blocks)])
        self.tail = nn.Conv2d(channel, channel, kernel_size=3, padding=1, bias=True)

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        out = self.blocks(x)
        out = self.tail(out)
        return out + x


class FFANetLite(nn.Module):
    """Checkpoint-compatible FFA variant inferred from state_dict keys."""

    def __init__(self, groups: int = 3, blocks_per_group: int = 20, channel: int = 64):
        super().__init__()
        self.head = nn.Conv2d(3, channel, kernel_size=3, padding=1, bias=True)
        self.groups = nn.ModuleList(
            [Group(blocks_per_group, channel) for _ in range(groups)]
        )
        self.fusion = nn.Sequential(
            nn.Conv2d(channel * groups, channel, kernel_size=1, bias=True),
            PALayer(channel),
            CALayer(channel),
        )
        self.tail = nn.Conv2d(channel, 3, kernel_size=3, padding=1, bias=True)

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        feat = self.head(x)
        g1 = self.groups[0](feat)
        g2 = self.groups[1](g1)
        g3 = self.groups[2](g2)
        fused = self.fusion(torch.cat([g1, g2, g3], dim=1))
        out = self.tail(fused)
        return torch.clamp(out + x, 0.0, 1.0)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--pth", required=True, help="Path to best.pth")
    parser.add_argument("--onnx", required=True, help="Output ONNX path")
    parser.add_argument("--size", type=int, default=256, help="Input size (H=W)")
    args = parser.parse_args()

    pth_path = Path(args.pth)
    onnx_path = Path(args.onnx)
    onnx_path.parent.mkdir(parents=True, exist_ok=True)

    state = torch.load(str(pth_path), map_location="cpu")
    if not isinstance(state, dict):
        raise RuntimeError("Expected state_dict-like checkpoint dictionary")

    model = FFANetLite(groups=3, blocks_per_group=20, channel=64)
    missing, unexpected = model.load_state_dict(state, strict=False)
    if missing or unexpected:
        raise RuntimeError(
            f"Checkpoint mismatch. Missing={len(missing)} Unexpected={len(unexpected)}"
        )

    model.eval()
    dummy = torch.randn(1, 3, args.size, args.size, dtype=torch.float32)

    with torch.no_grad():
        torch.onnx.export(
            model,
            dummy,
            str(onnx_path),
            export_params=True,
            opset_version=13,
            do_constant_folding=True,
            input_names=["input"],
            output_names=["output"],
            dynamic_axes=None,
        )

    print(f"ONNX exported: {onnx_path}")


if __name__ == "__main__":
    main()
