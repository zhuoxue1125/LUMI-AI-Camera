// 原版 zcam assets/kodak_luts 80 条 bin LUT 全内嵌（用户分享文件，作者公开可修改）。
// 原始 33 点 uint8 RGB 立方体，全精度 33 点 base64 内嵌（v1.3.1 起不重采样）（数据分 10 文件，构建通道限流）。
import Foundation

enum BinLUTs {
    struct Entry: Identifiable { let id: String; let name: String; let group: String }
    static let all: [Entry] = [
        Entry(id: "aero_ep", name: "Aero Ep", group: "柯达"),
        Entry(id: "aero_hi", name: "Aero Hi", group: "柯达"),
        Entry(id: "aero_iv", name: "Aero Iv", group: "柯达"),
        Entry(id: "aerochrome", name: "Aerochrome", group: "柯达"),
        Entry(id: "aerocolor", name: "Aerocolor", group: "柯达"),
        Entry(id: "afp_aged", name: "法新社-岁月残卷", group: "法新社"),
        Entry(id: "afp_blackpurple", name: "法新社-黑紫", group: "法新社"),
        Entry(id: "afp_crimson", name: "法新社-绯红残阳", group: "法新社"),
        Entry(id: "afp_gold", name: "法新社-金色闪光", group: "法新社"),
        Entry(id: "afp_gold_skin", name: "法新社-金肤", group: "法新社"),
        Entry(id: "afp_orange", name: "法新社-橙红年代", group: "法新社"),
        Entry(id: "afp_red", name: "法新社-强红", group: "法新社"),
        Entry(id: "afp_red_skin", name: "法新社-红肤", group: "法新社"),
        Entry(id: "afp_redgreen_skin", name: "法新社-强红墨绿", group: "法新社"),
        Entry(id: "afp_silicon", name: "法新社-硅基幻想", group: "法新社"),
        Entry(id: "blue_black", name: "法新社-蓝黑", group: "法新社"),
        Entry(id: "cinestill50d", name: "Cinestill50D", group: "柯达"),
        Entry(id: "doublex", name: "Doublex", group: "柯达"),
        Entry(id: "ektachrome100", name: "Ektachrome100", group: "柯达"),
        Entry(id: "ektachrome_gx", name: "Ektachrome Gx", group: "柯达"),
        Entry(id: "ektachrome_r3", name: "Ektachrome R3", group: "柯达"),
        Entry(id: "ektachrome_sr", name: "Ektachrome Sr", group: "柯达"),
        Entry(id: "ektar100", name: "Ektar100", group: "柯达"),
        Entry(id: "ektar25", name: "Ektar25", group: "柯达"),
        Entry(id: "ektar25_paper", name: "Ektar25 Paper", group: "柯达"),
        Entry(id: "ektar_ep", name: "Ektar Ep", group: "柯达"),
        Entry(id: "elite400", name: "Elite400", group: "柯达"),
        Entry(id: "gold200", name: "Gold200", group: "柯达"),
        Entry(id: "gold200_v1", name: "Gold200 V1", group: "柯达"),
        Entry(id: "gold_bright", name: "Gold Bright", group: "柯达"),
        Entry(id: "gold_edge", name: "Gold Edge", group: "柯达"),
        Entry(id: "gray_black", name: "法新社-灰黑", group: "法新社"),
        Entry(id: "hasselblad_classic", name: "哈苏经典", group: "哈苏"),
        Entry(id: "hasselblad_vivid", name: "哈苏鲜艳", group: "哈苏"),
        Entry(id: "kc38", name: "Kc38", group: "柯达"),
        Entry(id: "kc39", name: "Kc39", group: "柯达"),
        Entry(id: "kc55", name: "Kc55", group: "柯达"),
        Entry(id: "kc64_lut", name: "Kc64 Lut", group: "柯达"),
        Entry(id: "kc64_new", name: "Kc64 New", group: "柯达"),
        Entry(id: "kc64_r3", name: "Kc64 R3", group: "柯达"),
        Entry(id: "kodachrome64", name: "Kodachrome64", group: "柯达"),
        Entry(id: "kodak5213", name: "Kodak5213", group: "柯达"),
        Entry(id: "kodak5219g", name: "Kodak5219G", group: "柯达"),
        Entry(id: "kodak5219y", name: "Kodak5219Y", group: "柯达"),
        Entry(id: "kodakprint", name: "Kodakprint", group: "柯达"),
        Entry(id: "leica_bw_true", name: "徕卡-黑白真彩", group: "徕卡"),
        Entry(id: "leica_cine", name: "Leica Cine", group: "徕卡"),
        Entry(id: "leica_classic", name: "徕卡-经典", group: "徕卡"),
        Entry(id: "leica_cyan", name: "徕卡-青蓝", group: "徕卡"),
        Entry(id: "leica_m", name: "Leica M", group: "徕卡"),
        Entry(id: "leica_m10r", name: "Leica M10-R", group: "徕卡"),
        Entry(id: "leica_mika_flower", name: "徕卡-花", group: "徕卡"),
        Entry(id: "leica_modern", name: "徕卡-现代", group: "徕卡"),
        Entry(id: "leica_pure", name: "Leica Pure", group: "徕卡"),
        Entry(id: "leica_q2", name: "Leica Q2", group: "徕卡"),
        Entry(id: "leica_twosecond_algo", name: "徕卡-二瞬", group: "徕卡"),
        Entry(id: "leica_vivid", name: "徕卡-生动", group: "徕卡"),
        Entry(id: "oji_fairytale", name: "Oji Fairytale", group: "柯达"),
        Entry(id: "oji_light", name: "Oji Light", group: "柯达"),
        Entry(id: "plusx125", name: "Plusx125", group: "柯达"),
        Entry(id: "portra400", name: "Portra400", group: "柯达"),
        Entry(id: "portra400_k", name: "Portra400 K", group: "柯达"),
        Entry(id: "portra_ep", name: "Portra Ep", group: "柯达"),
        Entry(id: "portra_pe", name: "Portra Pe", group: "柯达"),
        Entry(id: "red_black", name: "法新社-红黑", group: "法新社"),
        Entry(id: "supra100", name: "Supra100", group: "柯达"),
        Entry(id: "supra100_paper", name: "Supra100 Paper", group: "柯达"),
        Entry(id: "tmax100", name: "Tmax100", group: "柯达"),
        Entry(id: "trix400", name: "Trix400", group: "柯达"),
        Entry(id: "trix_sr", name: "Trix Sr", group: "柯达"),
        Entry(id: "ultramax400", name: "Ultramax400", group: "柯达"),
        Entry(id: "ultramax_paper", name: "Ultramax Paper", group: "柯达"),
        Entry(id: "vision200t", name: "Vision200T", group: "柯达"),
        Entry(id: "vision200t_p", name: "Vision200T P", group: "柯达"),
        Entry(id: "vision200t_v1", name: "Vision200T V1", group: "柯达"),
        Entry(id: "vision250d", name: "Vision250D", group: "柯达"),
        Entry(id: "vision500t", name: "Vision500T", group: "柯达"),
        Entry(id: "vision50d", name: "Vision50D", group: "柯达"),
        Entry(id: "vision50d_p", name: "Vision50D P", group: "柯达"),
        Entry(id: "yellow_black", name: "法新社-黄黑", group: "法新社"),
    ]
    /// 柯达精简：80 条里柯达变体过多（Vision200T/P/V1、50D/P、Ektar25/Paper/Ep…），
    /// 列表与滑动循环只保留代表作；其余品牌全留。数据仍内嵌，旧选择不失效。
    static let kodakSlim: Set<String> = [
        "portra400", "gold200", "ektar100", "kodachrome64",
        "vision250d", "vision500t", "cinestill50d", "trix400",
        "ultramax400", "aerochrome", "ektachrome100", "tmax100",
    ]
    static var curated: [Entry] {
        all.filter { $0.group != "柯达" || kodakSlim.contains($0.id) }
    }
    private static var cache: [String: CubeLUT] = [:]
    private static let data: [String: String] = {
        var d: [String: String] = [:]
        for part in [BinLUTData0.data, BinLUTData1.data, BinLUTData2.data, BinLUTData3.data,
                     BinLUTData4.data, BinLUTData5.data, BinLUTData6.data, BinLUTData7.data,
                     BinLUTData8.data, BinLUTData9.data] {
            d.merge(part) { a, _ in a }
        }
        return d
    }()
    static func entry(_ id: String) -> Entry? { all.first { $0.id == id } }
    static func cube(_ id: String) -> CubeLUT? {
        if let c = cache[id] { return c }
        guard let b64 = data[id], let raw = Data(base64Encoded: b64),
              raw.count == 33 * 33 * 33 * 3 else { return nil }
        var floats = [Float](); floats.reserveCapacity(33 * 33 * 33 * 4)
        var i = 0
        while i < raw.count {
            floats.append(Float(raw[i]) / 255.0)
            floats.append(Float(raw[i + 1]) / 255.0)
            floats.append(Float(raw[i + 2]) / 255.0)
            floats.append(1.0); i += 3
        }
        let cube = CubeLUT(id: "bin:\(id)", name: entry(id)?.name ?? id, size: 33,
                           data: floats.withUnsafeBufferPointer { Data(buffer: $0) })
        cache[id] = cube
        return cube
    }
}
