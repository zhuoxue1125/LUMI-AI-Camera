#!/usr/bin/env python3
# xcam-ios branch: preflight for X相机 sources only.
from pathlib import Path
root = Path(__file__).resolve().parent.parent
required = [
    "hassle-kam/HassleKam/HassleKamApp.swift",
    "hassle-kam/HassleKam/ContentView.swift",
    "hassle-kam/HassleKam/CameraManager.swift",
    "hassle-kam/HassleKam/Models.swift",
    "hassle-kam/HassleKam/XCamData.swift",
    "hassle-kam/HassleKam/Info.plist",
    "LUMI.xcodeproj/project.pbxproj",
]
missing = [p for p in required if not (root / p).exists()]
if missing:
    print("missing:", missing)
    raise SystemExit(1)
print("XCam preflight OK")
