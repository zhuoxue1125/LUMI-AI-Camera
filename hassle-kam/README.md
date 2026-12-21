# X相机 iOS v1.2 (clean-room)

四机身模式独立预设的 iOS 相机：柯达（Portra 400 LUT+暖调+颗粒+胶片齿孔边）、
徕卡（Leica M9 LUT+高对比+白框红点）、哈苏（XPan Chrome LUT+65:24 宽幅+宽幅框）、
法新社（AFP 强红 LUT+新闻白边）。每模式独立保存 LUT 强度、画幅、边框、曝光补偿、
颗粒与拍摄模式；内置四条 .cube LUT（33 点降采样 17 点）与三段模式快门声。
保留手动 ISO/快门/EV、点按对焦、RAW/ProRAW、HQ 多帧、Night 长曝光、Live 实况、
双曝光、峰值/斑马/直方图/水平仪/网格、连拍/间隔/定时器、导入 .cube、相册二次套滤镜。
显示名「X相机」，Bundle ID com.zhuoxue.xcam，与 HassleKam 并存。
构建：GitHub Actions macos runner 出未签名 IPA，自行签名安装。

v1.2.1：显影动画（负片→显影前沿→定影，四模式色调，可关/点跳过）；
原版 80 条 bin LUT 全内嵌（33→25 点重采样，滤镜条全库+系列预设映射真实 LUT）；
人像虚化（Vision 人物分割替代 onnx depth/matte）；UP 超分 Lanczos+反锐化增强
（ncnn sr 模型未转 CoreML）。IPA 约 3.9MB。

v1.3：UI 对照安卓实机重排（顶部胶囊栏/品牌刻字/模式胶囊+焦段刻度 15·23·70·131·25×/
胶片强度+细粗颗粒/参数条/品牌快门钮）；新增第五皮肤富士（经典红银、胶片模拟系列
经典负片/Velvia/Provia/Astia/PRO Neg/ETERNA/ACROS 等参数链、红银框、独立预设；
分享文件夹无富士 .cube，故非 cube LUT）；机身皮肤弹窗（五套）+ 滤镜选择弹窗
（行式列表、预览左右滑动切换）；显影动画五品牌专属并加速至约 1.4 秒
（柯达齿孔负片/徕卡红扫描/哈苏光圈叶片/法新社电讯 ticker/富士模拟），可点跳过；
新增 3:4 竖幅（新装默认，老用户保存设置不变）；数字变焦接焦段刻度。
